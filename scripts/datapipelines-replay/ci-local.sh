#!/bin/bash
# What this repo's nightly data-pipelines replay job would do, run locally with no workflow file:
# fetch the private harness at one commit (here `git archive` stands in for the deploy-key checkout),
# build and replay against it (run.sh: one test process per scenario run, 5 reps each), run its gate,
# and leave the job's three outputs:
#   public.log   what the public Actions log would show: scenario names, outcomes, counts
#   report.txt   the private report: violations, notes, pinning gaps, why each known failure is known
#   slack.json   the messages the job would post (alerts for unexpected results, warnings for known
#                failures that pass now)
# Everything else the run printed goes to run.log, which stays private like the report.
#
# Usage: scripts/datapipelines-replay/ci-local.sh [--harness-repo <path>] [--harness-ref <ref>] [--out <dir>]
#   --harness-repo  default: the sibling checkout ../mobile-replay-harness
#   --harness-ref   default: the harness checkout's HEAD; pass a branch, tag or commit to pin one. The
#                   commit it resolves to goes into the run manifest. Only committed files are seen,
#                   so commit a known-failure list before running.
#   --out           default: a new directory under $TMPDIR
# Env: as run.sh (CIO_DATAPIPELINES_SIMULATORS, _DERIVED_DATA, _SKIP_PIN_CHECK, ...), except
#      CIO_DATAPIPELINES_REPS defaults to 5 here.
# Exit: the gate's (0 green, 1 unexpected, 2 nothing ran or missing), 1 when replay cases failed,
# 3 when the build failed or the tests could not be launched.
set -u

repo=$(cd "$(dirname "$0")/../.." && pwd)
harness_repo=$repo/../mobile-replay-harness
ref=HEAD
out=""
while [ $# -gt 0 ]; do
  case "$1" in
    --harness-repo) harness_repo="$2"; shift 2 ;;
    --harness-ref) ref="$2"; shift 2 ;;
    --out) out="$2"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 64 ;;
  esac
done
[ -n "$out" ] || out=$(mktemp -d "${TMPDIR:-/tmp}/datapipelines-replay-ios.XXXXXX")
mkdir -p "$out" && out=$(cd "$out" && pwd)

if ! sha=$(git -C "$harness_repo" rev-parse --verify --quiet "$ref^{commit}"); then
  echo "::error::Corpus setup failed: $ref is not a commit in $harness_repo." | tee "$out/public.log"
  exit 2
fi
corpus=$(mktemp -d "${TMPDIR:-/tmp}/datapipelines-corpus.XXXXXX")
trap 'rm -rf "$corpus"' EXIT
if ! git -C "$harness_repo" archive --format=tar "$sha" scenarios/datapipelines known-failures/datapipelines tools guards/segment-pins.json | tar -x -C "$corpus"; then
  echo "::error::Corpus setup failed: could not export mobile-replay-harness@$sha." | tee "$out/public.log"
  exit 2
fi
count=$(find "$corpus/scenarios/datapipelines" -maxdepth 1 -name '*.scenario.ndjson' | wc -l | tr -d ' ')
if [ "$count" -eq 0 ]; then
  echo "::error::Corpus setup failed: mobile-replay-harness@$sha has no scenarios/datapipelines/*.scenario.ndjson." | tee "$out/public.log"
  exit 2
fi

CIO_DATAPIPELINES_REPS=${CIO_DATAPIPELINES_REPS:-5} CIO_DATAPIPELINES_HARNESS_REF="$ref@$sha" "$repo/scripts/datapipelines-replay/run.sh" --harness "$corpus" --out "$out/run" \
  --flaky "$corpus/known-failures/datapipelines/flaky-ios.json" > "$out/run.log" 2>&1
code=$?

for file in public.log report.txt slack.json; do
  [ -f "$out/run/gate/$file" ] && cp "$out/run/gate/$file" "$out/$file"
done
{
  echo "Corpus @ $sha: $count scenario file(s)."
  [ -f "$out/public.log" ] && cat "$out/public.log"
  case "$code" in
    3) echo "::error::The SDK did not build, or its tests could not run." ;;
    # A stop other than the pin check (the gate's exit 2) adds no line here, and must not drop the log
    2) grep -q '^::error::Replay stopped' "$out/run.log" && grep -E '^::error::(Segment is pinned|no Segment pin found)' "$out/run.log" || true ;;
    1) grep -q 'replay or self-test cases failed' "$out/run.log" && echo "::error::Replay test cases failed: a harness problem, not a grade. Details stay out of this public log." ;;
  esac
} > "$out/public.log.tmp" && mv "$out/public.log.tmp" "$out/public.log"
if [ "$code" -ne 0 ] && grep -q 'replay or self-test cases failed' "$out/run.log"; then
  # A harness problem the gate can't see: the job alerts on it too
  python3 -I - "$out/slack.json" <<'EOF'
import json, pathlib, sys
path = pathlib.Path(sys.argv[1])
slack = json.loads(path.read_text()) if path.exists() else {"channel": "<slack-channel: supplied later>", "messages": []}
slack["messages"].insert(0, {"level": "alert", "text": "Data-pipelines replay (ios): replay test cases failed; see the run log."})
path.write_text(json.dumps(slack, indent=2) + "\n")
EOF
fi
cat "$out/public.log"
echo "outputs: $out (public.log, report.txt, slack.json, run.log)"
exit "$code"

#!/bin/bash
# Shows the harness's grader catches a defect in the SDK's outputs: replays every scenario once without a
# mutation, then once per mutation (drop, swap, wrong_user, duplicate, missing_field, wrong_delivery,
# applied to each run's captured outputs by `StreamMutation`), and lists, per mutation, the scenarios
# whose grade (violations and delivery-metric duplicates) differs from the unmutated run's. A
# mutation that changes no scenario's grade was not caught. A mutation run that couldn't be launched,
# whose replay cases failed, whose rows the gate can't grade, or that wrote no rows for a scenario
# the unmutated run graded is not graded, never counts as caught, and the next mutation still runs. The unmutated run is the reference, so
# the check still means something while scenarios fail without a known-failure entry.
# A mutation is a test variable, so one build serves every run; it is built first so the run never
# uses a binary older than the source, and the self-tests run once, with it. Each replay goes through
# run.sh, so every scenario run gets its own test process.
#
# Usage: scripts/datapipelines-replay/mutations.sh [--harness <mobile-replay-harness checkout>] [--out <dir>]
#   defaults as run.sh; the unmutated run goes to <out>/baseline, each mutation's to <out>/<mutation>,
#   and the per-mutation table to <out>/summary.txt
# Env: CIO_DATAPIPELINES_REPS (default 1), CIO_DATAPIPELINES_SIMULATORS, CIO_DATAPIPELINES_DERIVED_DATA.
# Exit: 0 when every mutation was caught, 1 when one wasn't or the self-tests failed, 2 when the
# unmutated run wrote no rows it could grade or a mutation's run was not graded, 3 when the build failed or the
# tests could not be launched.
set -u

repo=$(cd "$(dirname "$0")/../.." && pwd)
harness_args=()
# run.sh's default; the summary grades the dumps with this harness's grader
harness=${CIO_DATAPIPELINES_HARNESS:-$repo/../mobile-replay-harness}
out=$repo/build/datapipelines-mutations
while [ $# -gt 0 ]; do
  case "$1" in
    --harness) harness_args=(--harness "$2"); harness="$2"; shift 2 ;;
    --out) out="$2"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 64 ;;
  esac
done
harness=$(cd "$harness" 2>/dev/null && pwd) || { echo "no harness checkout at $harness" >&2; exit 2; }
mkdir -p "$out"
reps=${CIO_DATAPIPELINES_REPS:-1}
mutations="drop swap wrong_user duplicate missing_field wrong_delivery"

# Build once, run the self-tests once, then replay without a mutation
CIO_DATAPIPELINES_MUTATION="" CIO_DATAPIPELINES_REPS=$reps \
  "$repo/scripts/datapipelines-replay/run.sh" ${harness_args[@]+"${harness_args[@]}"} --out "$out/baseline" > "$out/baseline.log" 2>&1
code=$?
[ "$code" -eq 3 ] && { echo "BUILD FAILED or tests could not be launched (log: $out/baseline.log)"; exit 3; }
self_tests=0
if grep -q '^  self-tests$' "$out/baseline.log"; then
  echo "self-tests FAILED (log: $out/baseline/logs/self-tests.log)"
  self_tests=1
fi

for mutation in $mutations; do
  CIO_DATAPIPELINES_SKIP_BUILD=1 CIO_DATAPIPELINES_SKIP_SELF_TESTS=1 CIO_DATAPIPELINES_MUTATION=$mutation CIO_DATAPIPELINES_REPS=$reps \
    "$repo/scripts/datapipelines-replay/run.sh" ${harness_args[@]+"${harness_args[@]}"} --out "$out/$mutation" > "$out/$mutation.log" 2>&1
  # run.sh exits 1 when the gate sees the mutation, so only 2 (nothing ran) and 3 (no launch) mean the run failed
  echo $? > "$out/$mutation.exit"
done

# Each scenario's grade over its reps, against the unmutated run's
python3 -I - "$out" "$harness" $mutations <<'EOF' | tee "$out/summary.txt"
import json, pathlib, sys

out, harness = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
sys.path.insert(0, str(harness / "tools"))
import datapipelines_gate as gate

def grades(results):
    """Each scenario's grades over its reps, from the dumps as the gate grades them, and why the
    rows can't be graded (None when they can)."""
    rows = []
    for path in sorted(pathlib.Path(results).glob("results-*.ndjson")):
        rows += [dict(json.loads(line), _dir=str(path.parent)) for line in path.read_text().splitlines() if line.strip()]
    ungraded = gate.grade_runs(rows, "ios", harness / "scenarios/datapipelines")
    if ungraded:
        return {}, "%d run(s) can't be graded, e.g. %s" % (len(ungraded), ungraded[0])
    found = {}
    for row in rows:
        grade = sorted("%s: %s" % (v["invariant"], v["detail"]) for v in row["violations"])
        grade += sorted("duplicate: " + d for d in row["duplicates"])
        found.setdefault(row["scenario"], set()).add(json.dumps(grade))
    return found, None

baseline, unreadable = grades(out / "baseline" / "results")
if unreadable:
    print("the unmutated run: %s (log: %s)" % (unreadable, out / "baseline.log"))
    sys.exit(2)
if not baseline:
    print("the unmutated run wrote no rows (log: %s)" % (out / "baseline.log"))
    sys.exit(2)
missed = 0
for mutation in sys.argv[3:]:
    log = out / (mutation + ".log")
    code = int((out / (mutation + ".exit")).read_text().strip() or 3)
    failed = sorted((out / mutation / "logs").glob("failed-*.txt"))
    mutated, unreadable = grades(out / mutation / "results") if code not in (2, 3) else ({}, None)
    ungraded = sorted(set(baseline) - set(mutated))
    if code in (2, 3) or failed or unreadable or ungraded:
        why = ("run.sh exited %d" % code if code in (2, 3) else
               "replay cases failed (%s)" % " ".join(str(f) for f in failed) if failed else
               unreadable if unreadable else
               "no rows for %d scenario(s), e.g. %s" % (len(ungraded), " ".join(ungraded[:3])))
        print("%-15s not graded: %s (log: %s)" % (mutation, why, log))
        missed = 2
        continue
    changed = sorted(name for name in set(baseline) | set(mutated) if baseline.get(name) != mutated.get(name))
    if changed:
        print("%-15s caught in %2d scenario(s): %s" % (mutation, len(changed), " ".join(changed)))
    else:
        print("%-15s NOT caught: no scenario's grade changed (log: %s)" % (mutation, out / (mutation + ".log")))
        missed = max(missed, 1)
sys.exit(missed)
EOF
code=${PIPESTATUS[0]}
[ "$code" -ne 0 ] && exit "$code"
exit "$self_tests"

#!/bin/bash
# Replays the data-pipelines scenarios against this checkout, then runs the harness gate on the rows.
# Local development: reads the harness working tree as it is, uncommitted known-failure lists
# included. ci-local.sh is the nightly's stand-in and reads a harness commit instead.
#
# Builds once (xcodebuild build-for-testing), then gives the self-tests and every scenario run
# (scenario x rep) its own test process, launched straight into a booted simulator's xctest agent
# (`simctl spawn`, no xcodebuild per run): each run is a fresh install on a device, and nothing one run
# leaves running can reach the next. Runs are spread over the simulators, one at a time on each: the
# SDK's app-group container is shared per simulator. Before any run starts, the run writes
# results/manifest.json (platform, reps, scenarios in run order, and a `run` description the gate's
# report prints: SDK and harness commits, toolchain, settings), which the gate requires; every
# process writes its row into the same results directory.
#
# Usage: scripts/datapipelines-replay/run.sh [--harness <mobile-replay-harness checkout>] [--out <dir>]
#                                            [--flaky <file>] [--scenarios <dir>] [--known <file>]
#                                            [--module datapipelines|geofence]
#   --harness  default: $CIO_DATAPIPELINES_HARNESS, else the sibling checkout ../mobile-replay-harness
#   --out      default: build/datapipelines-replay (its results/, gate/ and logs/ are replaced on every run)
#   --flaky    the gate's flaky list; default: the harness's known-failures/datapipelines/flaky-ios.json
#   --scenarios  default: the harness's scenarios/datapipelines (scenarios/datapipelines-lane holds the
#                lane's new-contract versions, with known-failures/datapipelines-lane/ios.json as --known)
#   --known    default: the harness's known-failures/datapipelines/ios.json
#   --module   default datapipelines. geofence replays the harness's scenarios/geofence files
#              (module geofence, platform ios or any) through LocationGeofenceTests'
#              GeofenceReplayFileTests instead, and gates them with --module geofence and
#              known-failures/geofence/ios.json; its flaky list is optional. The other defaults and
#              settings are the same.
# Env: CIO_DATAPIPELINES_REPS (default 1; the nightly uses 5), CIO_DATAPIPELINES_ONLY (comma-separated
#      scenario names), CIO_DATAPIPELINES_MUTATION (a StreamMutation),
#      CIO_DATAPIPELINES_SIMULATORS (comma-separated UDIDs, at most 3; any not booted is booted, and
#      shut down again at the end; default: the iOS simulators already booted, up to 3). Each run
#      clears only what the SDK and Segment store on the simulator, nothing else on it,
#      CIO_DATAPIPELINES_DERIVED_DATA (default: a folder under Xcode's DerivedData named for this
#      checkout's path, so two checkouts never share a build; outside the tree, where `make format`
#      would walk its package checkouts),
#      CIO_DATAPIPELINES_SKIP_BUILD=1 (reuse the last build; it must match the source),
#      CIO_DATAPIPELINES_SKIP_SELF_TESTS=1 (for a caller that already ran them on this build),
#      CIO_DATAPIPELINES_HARNESS_REF (what the manifest names as the harness read; default: the
#      checkout's commit, marked when its working tree has changes),
#      CIO_DATAPIPELINES_SKIP_PIN_CHECK=1 (replay even when Package.swift pins a Segment version other
#      than the one the harness was checked against, for re-checking a bump before the pin moves).
# Exit: the gate's (0 green with warnings allowed, 1 unexpected, 2 nothing ran or a scenario is
# missing; also 2, before anything runs, when the Segment pin isn't the harness's), 1 when the replay or self-test cases themselves failed, 3 when the build failed or the
# tests could not be launched.
set -u

# A setup problem (an argument, a checkout or an input file) prints one `setup error: ` line that names the
# missing input and nothing from the harness: the geofence replay workflow lets exactly that prefix into its
# public log, so a run that stops before the gate still says what was missing.
setup_error() { echo "setup error: $1" >&2; exit "$2"; }

repo=$(cd "$(dirname "$0")/../.." && pwd)
harness=${CIO_DATAPIPELINES_HARNESS:-$repo/../mobile-replay-harness}
out=$repo/build/datapipelines-replay
flaky=""
module=datapipelines
while [ $# -gt 0 ]; do
  case "$1" in
    --harness) harness="$2"; shift 2 ;;
    --out) out="$2"; shift 2 ;;
    --flaky) flaky="$2"; shift 2 ;;
    --scenarios) scenarios="$2"; shift 2 ;;
    --known) known="$2"; shift 2 ;;
    --module) module="$2"; shift 2 ;;
    *) setup_error "unknown argument: $1" 64 ;;
  esac
done
case "$module" in
  datapipelines) test_bundle=ScenarioTests; replay_tests=ScenarioTests.ReplayFileTests ;;
  geofence) test_bundle=LocationGeofenceTests; replay_tests=LocationGeofenceTests.GeofenceReplayFileTests ;;
  *) setup_error "unknown module: $module (datapipelines or geofence)" 64 ;;
esac
given_harness=$harness
harness=$(cd "$harness" 2>/dev/null && pwd) || setup_error "no harness checkout at $given_harness" 2
# Absolute: the test processes run from another directory
scenarios=$(cd "${scenarios:-$harness/scenarios/$module}" 2>/dev/null && pwd) || setup_error "no scenarios directory (scenarios/$module in the harness checkout, or --scenarios)" 2
known=${known:-$harness/known-failures/$module/ios.json}
gate=$harness/tools/datapipelines_gate.py
flaky=${flaky:-$harness/known-failures/$module/flaky-ios.json}
# Geofence has no flaky list yet: the gate reads none when it's absent
[ "$module" = geofence ] && [ ! -e "$flaky" ] && flaky=""
for path in "$scenarios" "$known" "$gate" ${flaky:+"$flaky"}; do
  [ -e "$path" ] || setup_error "not found in the harness checkout: ${path#"$harness"/}" 2
done
# The runner and the grader rely on how Segment behaves at the version the harness was checked
# against (its guards/segment-pins.json); a bump can change that without a compile error
if [ "${CIO_DATAPIPELINES_SKIP_PIN_CHECK:-}" = 1 ]; then
  echo "Segment pin check skipped (CIO_DATAPIPELINES_SKIP_PIN_CHECK=1): results may reflect a Segment version the harness wasn't checked against."
elif ! python3 -I "$harness/tools/segment_pin_check.py" --platform ios --sdk "$repo"; then
  echo "::error::Replay stopped: re-check what guards/segment-pins.json lists in the harness, then update the pin there, or set CIO_DATAPIPELINES_SKIP_PIN_CHECK=1 to replay anyway." >&2
  exit 2
fi

simulator_list=${CIO_DATAPIPELINES_SIMULATORS:-}
if [ -z "$simulator_list" ]; then
  simulator_list=$(xcrun simctl list devices booted -j | python3 -I -c 'import json, sys
devices = json.load(sys.stdin)["devices"]
print(",".join([d["udid"] for runtime, booted in sorted(devices.items()) if ".SimRuntime.iOS-" in runtime for d in booted][:3]))')
  if [ -z "$simulator_list" ]; then
    setup_error "no booted iOS simulator: boot one, or name 1 to 3 in CIO_DATAPIPELINES_SIMULATORS" 64
  fi
fi
IFS=, read -r -a simulators <<< "$simulator_list"
if [ "${#simulators[@]}" -lt 1 ] || [ "${#simulators[@]}" -gt 3 ]; then
  setup_error "CIO_DATAPIPELINES_SIMULATORS names ${#simulators[@]} simulator(s); use 1 to 3" 64
fi
derived=${CIO_DATAPIPELINES_DERIVED_DATA:-$HOME/Library/Developer/Xcode/DerivedData/cio-datapipelines-replay-$(printf %s "$repo" | shasum | cut -c1-12)}
reps=${CIO_DATAPIPELINES_REPS:-1}
# Absolute: the simulator runs the tests in another working directory
mkdir -p "$out" && out=$(cd "$out" && pwd)
# This script's own output from the last run
rm -rf "$out/results" "$out/gate" "$out/logs"
mkdir -p "$out/results" "$out/logs"

cd "$repo"
build() {
  xcodebuild build-for-testing -scheme Customer.io-Package -destination "platform=iOS Simulator,id=${simulators[0]}" \
    -derivedDataPath "$derived" > "$out/build.log" 2>&1
}
if [ -z "${CIO_DATAPIPELINES_SKIP_BUILD:-}" ]; then
  # Xcode sometimes loses a resource bundle's Info.plist task context between builds; a second build
  # finds it again. Any other failure is real.
  if ! build && ! { grep -q 'failed to deserialize Info.plist task context' "$out/build.log" && build; }; then
    grep -E 'error:' "$out/build.log" | sort -u | head -10
    echo "BUILD FAILED (log: $out/build.log)"
    exit 3
  fi
fi

# The xctest agent the simulator runtime ships, and the bundle the build made
platform=$(xcrun --sdk iphonesimulator --show-sdk-platform-path 2>/dev/null)
agent=$platform/Developer/Library/Xcode/Agents/xctest
products=$derived/Build/Products/Debug-iphonesimulator
bundle=$products/$test_bundle.xctest
if [ -z "$platform" ] || [ ! -f "$agent" ]; then
  echo "CANNOT LAUNCH TESTS: no xctest agent at '$agent' (xcrun --sdk iphonesimulator --show-sdk-platform-path)" >&2
  exit 3
fi
[ -d "$bundle" ] || { echo "CANNOT LAUNCH TESTS: no test bundle at $bundle (build first)" >&2; exit 3; }

# Boot the simulators that aren't, never past 3 booted in all; shut down only those booted here
booted_here=()
shutdown_booted_here() {
  for simulator in ${booted_here[@]+"${booted_here[@]}"}; do
    xcrun simctl shutdown "$simulator" > /dev/null 2>&1
  done
}
trap shutdown_booted_here EXIT
for simulator in "${simulators[@]}"; do
  xcrun simctl list devices | grep -q "($simulator) (Booted)" && continue
  if [ "$(xcrun simctl list devices | grep -c '(Booted)')" -ge 3 ]; then
    echo "CANNOT LAUNCH TESTS: booting $simulator would make more than 3 booted simulators" >&2
    exit 3
  fi
  xcrun simctl boot "$simulator" > /dev/null 2>&1 || { echo "CANNOT LAUNCH TESTS: could not boot simulator $simulator" >&2; exit 3; }
  booted_here+=("$simulator")
done
for simulator in "${simulators[@]}"; do
  xcrun simctl bootstatus "$simulator" > /dev/null 2>&1
done

# One test process in the booted simulator: the test environment goes through SIMCTL_CHILD_
spawn_tests() {
  local simulator=$1 tests=$2
  shift 2
  env SIMCTL_CHILD_DYLD_FRAMEWORK_PATH="$platform/Developer/Library/Frameworks:$products/PackageFrameworks:$products" \
    SIMCTL_CHILD_DYLD_LIBRARY_PATH="$platform/Developer/usr/lib:$products" \
    SIMCTL_CHILD_CIO_DATAPIPELINES_SCENARIOS="$scenarios" \
    SIMCTL_CHILD_CIO_DATAPIPELINES_RESULTS="$out/results" \
    ${CIO_DATAPIPELINES_MUTATION:+SIMCTL_CHILD_CIO_DATAPIPELINES_MUTATION="$CIO_DATAPIPELINES_MUTATION"} \
    ${REPLAY_NETWORK:+SIMCTL_CHILD_REPLAY_NETWORK="$REPLAY_NETWORK"} \
    ${REPLAY_PARITY_WAIT:+SIMCTL_CHILD_REPLAY_PARITY_WAIT="$REPLAY_PARITY_WAIT"} \
    "$@" \
    xcrun simctl spawn "$simulator" "$agent" -XCTest "$tests" "$bundle"
}

failed=()
# The self-tests are the data-pipelines runner's own
if [ "$module" = datapipelines ] && [ -z "${CIO_DATAPIPELINES_SKIP_SELF_TESTS:-}" ]; then
  spawn_tests "${simulators[0]}" ScenarioTests.ReplayFileSelfTests > "$out/logs/self-tests.log" 2>&1 || failed+=("self-tests")
fi

# This suite's scenarios, as the tests discover them: module $module, platform ios or any, in
# file order; a file whose header can't be read is kept, so its run fails by name
names=$(python3 -I - "$scenarios" "${CIO_DATAPIPELINES_ONLY:-}" "$module" <<'PY'
import json, pathlib, sys
only = {name.strip() for name in sys.argv[2].split(",") if name.strip()}
module = sys.argv[3]
for path in sorted(pathlib.Path(sys.argv[1]).glob("*.scenario.ndjson")):
    name = path.name[: -len(".scenario.ndjson")]
    try:
        header = json.loads(path.read_text().splitlines()[0])
    except (OSError, ValueError, IndexError):
        header = None
    if isinstance(header, dict) and (header.get("module") != module or header.get("platform") not in ("ios", "any")):
        continue
    if not sys.argv[2] or name in only:
        print(name)
PY
)
# What this run will replay, written before any run starts: the gate checks one row per scenario x rep
# and prints `run` at the top of its report
harness_ref=${CIO_DATAPIPELINES_HARNESS_REF:-}
if [ -z "$harness_ref" ]; then
  if harness_ref=$(git -C "$harness" rev-parse HEAD 2>/dev/null); then
    [ -n "$(git -C "$harness" status --porcelain 2>/dev/null)" ] && harness_ref="$harness_ref (with uncommitted changes)"
  else
    harness_ref="unknown: $harness is not a git checkout"
  fi
fi
sdk_dirty=false
[ -n "$(git -C "$repo" status --porcelain 2>/dev/null)" ] && sdk_dirty=true
python3 -I - "$out/results/manifest.json" "$reps" "$(git -C "$repo" rev-parse HEAD)" "$sdk_dirty" "$harness_ref" \
  "$(xcodebuild -version 2>/dev/null | paste -sd ' ' -)" "$(xcrun swift --version 2>/dev/null | head -1)" \
  "${CIO_DATAPIPELINES_MUTATION:-}" "$(IFS=,; echo "${simulators[*]}")" $names <<'PY'
import json, subprocess, sys
path, reps, sdk_commit, sdk_dirty, harness, xcode, swift, mutation, simulators = sys.argv[1:10]
simulators = simulators.split(",")

def simctl(*args):
    return json.loads(subprocess.run(["xcrun", "simctl", "list", "-j", *args], capture_output=True, text=True, check=True).stdout)

# Each simulator's runtime by name and build, as the simulators report it
names = {r["identifier"]: "%s (%s)" % (r["name"], r.get("buildversion", "?")) for r in simctl("runtimes")["runtimes"]}
runtimes = sorted({names.get(runtime, runtime) for runtime, devices in simctl("devices")["devices"].items()
                   for device in devices if device["udid"] in simulators})
run = {
    "sdk_commit": sdk_commit,
    "sdk_dirty": sdk_dirty == "true",
    "harness": harness,
    "toolchain": {"xcode": xcode, "swift": swift, "simulator_runtime": ", ".join(runtimes)},
    "settings": {"reps": int(reps), "simulators": simulators, "mutation": mutation or None},
}
with open(path, "w") as f:
    json.dump({"platform": "ios", "reps": int(reps), "scenarios": sys.argv[10:], "run": run}, f, indent=1)
    f.write("\n")
PY

runs=()
for name in $names; do
  for rep in $(seq 1 "$reps"); do
    runs+=("$name $rep")
  done
done
started=$SECONDS
count=${#simulators[@]}
for ((worker = 0; worker < count; worker++)); do
  (
    for ((index = worker; index < ${#runs[@]}; index += count)); do
      set -- ${runs[$index]}
      spawn_tests "${simulators[$worker]}" "$replay_tests" \
        SIMCTL_CHILD_CIO_DATAPIPELINES_ONLY="$1" SIMCTL_CHILD_CIO_DATAPIPELINES_REP="$2" SIMCTL_CHILD_CIO_DATAPIPELINES_REPS="$reps" \
        > "$out/logs/$1-$2.log" 2>&1 || echo "$1 rep $2" >> "$out/logs/failed-$worker.txt"
    done
  ) &
done
wait
echo "replayed ${#runs[@]} run(s), each in its own test process, on $count simulator(s) in $((SECONDS - started))s"
for file in "$out"/logs/failed-*.txt; do
  [ -f "$file" ] || continue
  while IFS= read -r line; do failed+=("$line"); done < "$file"
done
tests=0
if [ "${#failed[@]}" -gt 0 ]; then
  tests=1
  echo "replay or self-test cases failed (harness problems, not grades); see $out/logs:"
  printf '  %s\n' "${failed[@]}"
fi

python3 -I "$gate" --module "$module" --platform ios --results "$out/results" --scenarios "$scenarios" --known "$known" \
  ${flaky:+--flaky "$flaky"} --out "$out/gate"
code=$?
echo "report: $out/gate/report.txt"
if [ "$code" -eq 0 ] && [ "$tests" -ne 0 ]; then
  exit 1
fi
exit "$code"

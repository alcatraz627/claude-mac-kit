#!/bin/bash
# tools/perf-check.py against two planted programs: one that burns a steady 12% of a core in a
# function with a known name, which it must fail and name, and one that sleeps, which it must pass.
set -u
here="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
cat > "$work/hog.swift" <<'SWIFT'
import Foundation
@inline(never) func redrawHiddenRows() {
    var x = 0.0
    let end = Date().addingTimeInterval(0.004)
    while Date() < end { x += sin(x + 1) }
    if x == 42 { print(x) }
}
let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { _ in redrawHiddenRows() }
RunLoop.main.add(timer, forMode: .common)
RunLoop.main.run(until: Date().addingTimeInterval(60))
SWIFT
swiftc -O "$work/hog.swift" -o "$work/perf-hog" || exit 2
"$work/perf-hog" & hog=$!
sleep 60 & idle=$!
trap 'kill $hog $idle 2>/dev/null' EXIT
fails=0
said="$(python3 "$here/tools/perf-check.py" --pid $hog --seconds 8)"; code=$?
if [[ $code == 1 && "$said" == *redrawHiddenRows* && "$said" == *"  steady"* ]]; then echo "PASS a steady cost is over the limit and its function is named"
else echo "FAIL a steady cost: exit $code"; echo "$said"; fails=1; fi
said="$(python3 "$here/tools/perf-check.py" --pid $idle --seconds 5)"; code=$?
if [[ $code == 0 && "$said" == *quiet* ]]; then echo "PASS an idle process is within the limit"
else echo "FAIL an idle process: exit $code"; echo "$said"; fails=1; fi
# A busy Mac: the first look comes 4.6 s in and holds all 60 ms of the work of 5 s, which is 1.2% of a core.
said="$(python3 - "$here/tools/perf-check.py" <<'PY'
import importlib.util, sys, types
spec = importlib.util.spec_from_file_location("check", sys.argv[1])
check = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check)
clock, looks, sleeps = [0.0], [], [4.6]
def sleep(s): clock[0] += (sleeps.pop() if sleeps else s) + 0.0001
def read(pid):
    looks.append(pid)
    done = 0.06 / check.tick_seconds() if len(looks) > 1 else 0
    return types.SimpleNamespace(user=int(done), system=0, wakeups=0, memory=0)
check.read, check.busiest = read, lambda *a: ([], None)
check.time = types.SimpleNamespace(monotonic=lambda: clock[0], sleep=sleep)
check.past_day = lambda path: None
sys.argv = ["perf-check.py", "--pid", "1", "--seconds", "5"]
print("exit", check.main())
PY
)"
if [[ "$said" == *"1.20% of one core"* && "$said" == *"exit 1"* ]]; then echo "PASS a late look counts for the time it covers"
else echo "FAIL a late look"; echo "$said"; fails=1; fi
exit $fails

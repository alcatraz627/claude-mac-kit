#!/usr/bin/env python3
"""What a running Mac app costs right now, whether that is normal for it, and which of its code is doing it.

    perf-check.py "Audio Doctor"                  30 s with nothing open: the idle check
    perf-check.py "Audio Doctor" --limit 2        its window open: say what is allowed, in percent of one core
    perf-check.py "Audio Doctor" --seconds 60     a longer look
    perf-check.py --pid 4242                      any process of yours

It only reads. Over the limit it also takes a stack sample and names the app's busiest functions.
Exit 0 within the limit, 1 over it, 2 when it could not measure.
Budgets and fixes: ~/.claude/features/mac-apps/perf.md
"""
import argparse
import ctypes
import json
import os
import re
import subprocess
import sys
import tempfile
import time

COST = os.path.expanduser("~/Library/Application Support/sys-monitor/shared/cost.json")
FIELDS = ("user", "system", "idle_wakeups", "wakeups", "pageins", "wired", "resident", "memory", "started", "exited")
SYSTEM = ctypes.CDLL("/usr/lib/libSystem.dylib", use_errno=True)


class Usage(ctypes.Structure):
    _fields_ = [("uuid", ctypes.c_uint8 * 16)] + [(f, ctypes.c_uint64) for f in FIELDS]


class Timebase(ctypes.Structure):
    _fields_ = [("numer", ctypes.c_uint32), ("denom", ctypes.c_uint32)]


def tick_seconds():
    """Process times come in the clock's own ticks, not nanoseconds: 125/3 ns each on Apple silicon."""
    base = Timebase()
    SYSTEM.mach_timebase_info(ctypes.byref(base))
    return base.numer / base.denom / 1e9


def read(pid):
    usage = Usage()
    if SYSTEM.proc_pid_rusage(pid, 0, ctypes.byref(usage)) != 0:
        return None
    return usage


def text(*command, timeout=60):
    return subprocess.run(command, capture_output=True, text=True, timeout=timeout).stdout


def running(name):
    """(pid, path) of each copy of the app, found by its bundle's name or its program's name."""
    found = []
    for line in text("ps", "-axww", "-o", "pid=,comm=").splitlines():
        pid, _, path = line.strip().partition(" ")
        path = path.strip()
        bundle = re.search(r"/([^/]+)\.app/Contents/MacOS/[^/]+$", path)
        if name.lower() in (os.path.basename(path).lower(), bundle.group(1).lower() if bundle else ""):
            found.append((int(pid), path))
    return found


def watch(pid, seconds):
    """CPU in each second and over the whole time as a percent of one core, wakeups a second, and memory at the end in MB."""
    tick, trace, first = tick_seconds(), [], read(pid)
    if first is None:
        return None
    last, then = first, time.monotonic()
    began = then
    for n in range(seconds):
        time.sleep(max(0, began + n + 1 - time.monotonic()))
        usage, now = read(pid), time.monotonic()
        if usage is None:
            return None
        trace.append((usage.user + usage.system - last.user - last.system) * tick / (now - then) * 100)
        last, then = usage, now
    # Not the mean of the seconds: on a busy Mac one look can cover several of them.
    whole = (last.user + last.system - first.user - first.system) * tick / (then - began) * 100
    return trace, whole, (last.wakeups - first.wakeups) / (then - began), last.memory / 1048576


def rhythm(trace):
    """How the cost is spread, the first clue to its cause: steady is drawing or polling, a tick is a timer."""
    usual = sorted(trace)[len(trace) // 2]
    busy = [i for i, v in enumerate(trace) if v > max(usual * 3, 0.1)]
    if len(busy) < 3:
        return "steady" if usual >= 0.1 else "quiet" if not busy else f"{len(busy)} short burst{'s' * (len(busy) > 1)}"
    gaps = [b - a for a, b in zip(busy, busy[1:])]
    if max(gaps) - min(gaps) <= 1:
        return f"every {sum(gaps) / len(gaps):.0f} s"
    return f"bursts in {len(busy)} of {len(trace)} seconds"


def bars(trace):
    top = max(max(trace), 0.01)
    return "".join("▁▂▃▄▅▆▇█"[min(7, int(v / top * 7.99))] for v in trace)


def past_day(path):
    """The app's own hours as sys-monitor recorded them: the usual hour and the dearest one, in percent of one core."""
    bundle = path.split(".app/")[0] + ".app/Contents/Info.plist"
    ident = text("plutil", "-extract", "CFBundleIdentifier", "raw", bundle).strip() if ".app/" in path else ""
    try:
        with open(COST) as f:
            apps = json.load(f)["apps"]
    except (OSError, ValueError, KeyError):
        return None
    for app in apps:
        if app["id"] == ident:
            hours = [(h["c"] / h["s"] * 100, h["h"]) for h in app["hours"] if h["s"] >= 1800]
            if hours:
                return sorted(v for v, _ in hours)[len(hours) // 2], *max(hours)
    return None


def busiest(pid, path):
    """The app's own functions that were running most often in a 5 s sample, dearest first."""
    out = os.path.join(tempfile.mkdtemp(prefix="perf-check-"), "sample.txt")
    text("sample", str(pid), "5", "-file", out)
    try:
        with open(out, errors="replace") as f:
            graph = f.read().split("Call graph:", 1)[1].split("Total number in stack", 1)[0]
    except (OSError, IndexError):
        return [], None
    image, seen = f"(in {os.path.basename(path)})", {}
    waiting = re.compile(r"mach_msg|__psynch|semaphore|kevent|__workq_kernreturn|__select|poll\b|read\b|__ulock|sigsuspend")
    stack = []     # (depth, function of the app's or None)
    rows = [m for m in (re.match(r"^([ +!:|]*)(\d+) (.*)$", l) for l in graph.splitlines()) if m]
    for n, m in enumerate(rows):
        depth, count, frame = len(m.group(1)), int(m.group(2)), m.group(3)
        while stack and stack[-1][0] >= depth:
            stack.pop()
        name = frame.split("  (in ")[0].strip() if image in frame else None
        stack.append((depth, name))
        leaf = n + 1 == len(rows) or len(rows[n + 1].group(1)) <= depth
        # A thread that is only waiting costs nothing, so it is not counted.
        if leaf and not waiting.search(frame):
            owner = next((f for _, f in reversed(stack) if f and f not in ("main", "start")), None)
            key = owner or "the system, not started by a function of the app"
            seen[key] = seen.get(key, 0) + count
    return sorted(seen.items(), key=lambda kv: -kv[1])[:5], out


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("app", nargs="?")
    ask.add_argument("--pid", type=int)
    ask.add_argument("--seconds", type=int, default=30)
    ask.add_argument("--limit", type=float, default=0.5, help="percent of one core allowed (default 0.5)")
    args = ask.parse_args()
    if not args.app and not args.pid:
        ask.error("name an app or a --pid")
    copies = running(args.app) if not args.pid else [(args.pid, text("ps", "-p", str(args.pid), "-o", "comm=").strip())]
    if not copies or not copies[0][1]:
        print(f"{args.app or args.pid}: not running")
        return 2
    if len(copies) > 1:
        print(f"{len(copies)} copies are running; pick one with --pid:")
        for pid, path in copies:
            print(f"  {pid}  {path}")
        return 2
    pid, path = copies[0]
    seen = watch(pid, max(5, args.seconds))
    if seen is None:
        print(f"{path}: it quit, or it belongs to another user")
        return 2
    trace, mean, wakeups, memory = seen
    print(f"copy      {path}  (pid {pid}, running {text('ps', '-p', str(pid), '-o', 'etime=').strip()})")
    print(f"cpu       {mean:.2f}% of one core over {len(trace)} s, busiest second {max(trace):.1f}%")
    print(f"          {bars(trace)}  {rhythm(trace)}")
    print(f"wakeups   {wakeups:.1f} a second")
    print(f"memory    {memory:.0f} MB")
    day = past_day(path)
    if day:
        print(f"past day  usually {day[0]:.2f}%, dearest hour {day[1]:.2f}% at {time.strftime('%a %H:00', time.localtime(day[2] * 3600))}")
    if mean <= args.limit:
        print(f"WITHIN    {args.limit}%")
        return 0
    print(f"OVER      {args.limit}%. Busiest functions of the app, by samples:")
    functions, out = busiest(pid, path)
    for name, count in functions:
        print(f"  {count:5}  {name[:110]}")
    print(f"  stacks: {out}" if out else "  no sample could be taken")
    return 1


if __name__ == "__main__":
    sys.exit(main())

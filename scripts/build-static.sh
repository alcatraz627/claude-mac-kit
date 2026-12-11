#!/bin/bash
# Build ClaudeMacKit as a static library for apps that compile with a plain
# swiftc file glob instead of SwiftPM.
#
# Prints the flags to add to that swiftc call, for example:
#   swiftc $(path/to/claude-mac-kit/scripts/build-static.sh --flags) Sources/*.swift -o App
#
# Usage:
#   scripts/build-static.sh           release build, then print the flags
#   scripts/build-static.sh --flags   print the flags only (build first)
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ "${1:-}" != "--flags" ]]; then
    swift build -c release --product ClaudeMacKit -q >&2
fi

BIN="$(swift build -c release --show-bin-path)"
# SwiftPM 6 puts module files under Modules/; older versions beside the library.
MODS="${BIN}/Modules"
[[ -d "${MODS}" ]] || MODS="${BIN}"
test -f "${BIN}/libClaudeMacKit.a" || { echo "build-static: ${BIN}/libClaudeMacKit.a missing" >&2; exit 1; }
echo "-I ${MODS} -L ${BIN} -lClaudeMacKit"

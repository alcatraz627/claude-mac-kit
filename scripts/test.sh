#!/bin/bash
# Run the kit's tests.
#
# The Command Line Tools ship Swift Testing but leave it off SwiftPM's search
# and runtime paths, so `swift test` alone fails with "no such module
# 'Testing'". This adds both. With full Xcode the extra flags are harmless.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/sdk.sh

CLT=/Library/Developer/CommandLineTools/Library/Developer
# With the older SDK the compiler also has to be told where the test macros are.
MACROS=/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib
EXTRA=()
[[ -e "$MACROS" ]] && EXTRA=(-Xswiftc -load-plugin-library -Xswiftc "$MACROS")
exec swift test ${EXTRA[@]+"${EXTRA[@]}"} \
    -Xswiftc -F -Xswiftc "${CLT}/Frameworks" \
    -Xlinker -F -Xlinker "${CLT}/Frameworks" \
    -Xlinker -rpath -Xlinker "${CLT}/Frameworks" \
    -Xlinker -rpath -Xlinker "${CLT}/usr/lib" \
    "$@"

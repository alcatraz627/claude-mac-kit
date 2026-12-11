#!/bin/bash
# Run the kit's tests.
#
# The Command Line Tools ship Swift Testing but leave it off SwiftPM's search
# and runtime paths, so `swift test` alone fails with "no such module
# 'Testing'". This adds both. With full Xcode the extra flags are harmless.
set -euo pipefail
cd "$(dirname "$0")/.."

CLT=/Library/Developer/CommandLineTools/Library/Developer
exec swift test \
    -Xswiftc -F -Xswiftc "${CLT}/Frameworks" \
    -Xlinker -F -Xlinker "${CLT}/Frameworks" \
    -Xlinker -rpath -Xlinker "${CLT}/Frameworks" \
    -Xlinker -rpath -Xlinker "${CLT}/usr/lib" \
    "$@"

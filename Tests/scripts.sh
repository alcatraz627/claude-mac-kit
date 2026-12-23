#!/bin/bash
# What the kit's scripts promise an app: a widget that fails to build leaves the app as it was, a
# widget shows nothing from an earlier run, a missing half of the kit is noticed, and the check with
# the real pointer never starts without a turn on the screen. It touches no app and no pointer.
set -u
here="$(cd "$(dirname "$0")/.." && pwd)"
source "$here/scripts/sdk.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fails=0
check() { if eval "$2" >/dev/null 2>&1; then echo "PASS $1"; else echo "FAIL $1"; fails=1; fi; }

# A widget that does not compile, then one that does.
source "$here/Widget/build.sh"
W_MODULE=TestWidget W_ID=test.kit.app.widget W_NAME=Test W_VERSION=1 W_WORK="$work/build" W_READS=("/none/") W_INTENTS=("Next|Next")
W_SOURCES=("$work/widget.swift")
app="$work/Test App.app" appex="$work/Test App.app/Contents/PlugIns/TestWidget.appex"
mkdir -p "$app/Contents/MacOS"
echo 'this is not Swift' > "$work/widget.swift"
check "a widget that fails to build is said to have failed" '! widget_build "$app"'
check "and leaves nothing in the app" '! test -e "$appex"'
cat > "$work/widget.swift" <<'SWIFT'
import SwiftUI
import WidgetKit
struct Now: TimelineEntry { let date = Date() }
struct Source: TimelineProvider {
    func placeholder(in c: Context) -> Now { Now() }
    func getSnapshot(in c: Context, completion: @escaping (Now) -> Void) { completion(Now()) }
    func getTimeline(in c: Context, completion: @escaping (Timeline<Now>) -> Void) { completion(Timeline(entries: [Now()], policy: .never)) }
}
@main struct TestWidget: Widget {
    var body: some WidgetConfiguration { StaticConfiguration(kind: "test", provider: Source()) { _ in Text("1") } }
}
SWIFT
check "one that builds is in the app, signed" 'widget_build "$app" && codesign --verify --strict "$appex"'
echo 'this is not Swift' > "$work/widget.swift"
W_VERSION=2
widget_build "$app" >/dev/null 2>&1
check "a later failure leaves that one whole" 'codesign --verify --strict "$appex"'

# The state a widget may show. Finder stands for an app that is running.
cat > "$work/state.swift" <<'SWIFT'
import Foundation
@main enum Read {
    static func main() {
        let a = CommandLine.arguments
        print(WidgetFiles.state(a[1], as: Int.self, while: a.count > 2 ? a[2] : nil)?.value ?? -1)
    }
}
SWIFT
swiftc -parse-as-library -target arm64-apple-macos14.0 "$here/Widget/WidgetParts.swift" "$here/Sources/ClaudeMacKit/AppCost.swift" "$work/state.swift" -o "$work/state" || exit 2
mkdir -p "$work/app/widget"
echo 7 > "$work/app/widget/state.json"
up="../../../../../../../../../../..$work/app"     # the reader starts from the real home folder
said() { [[ "$("$work/state" "$@")" == "$want" ]]; }
want=7;  check "what the running app wrote is shown" 'said "$up" com.apple.finder'
want=-1; check "without the app there is no state" 'said "$up" test.kit.nobody'
touch -t 200101010000 "$work/app/widget/state.json"
check "what an earlier run wrote is not shown" 'said "$up" com.apple.finder'
want=7;  check "a widget that needs no running app still shows it" 'said "$up"'

# An app that builds with the widget half, and one that does not.
mkdir -p "$work/with/Widget" "$work/without"
echo 'source "$ROOT/Vendor/ClaudeMacWidget/build.sh"' > "$work/with/Widget/build-widget.sh"
sync="$here/scripts/kit-sync.sh"
for a in with without; do mkdir -p "$work/$a/Vendor"; cp -R "$here/Sources/ClaudeMacKit" "$work/$a/Vendor/ClaudeMacKit"; done
check "a missing widget half is drift" '! "$sync" --check "$work/with"'
"$sync" "$work/with" "$work/without" >/dev/null
check "a sync brings it back" '"$sync" --check "$work/with" && test -f "$work/with/Vendor/ClaudeMacWidget/build.sh"'
check "an app that does not use it gets none" '"$sync" --check "$work/without" && ! test -e "$work/without/Vendor/ClaudeMacWidget"'

# A stand-in for s4s says yes to a turn that has only what $needs names. The app does not exist,
# so even a check that goes on presses nothing.
swiftc "$here/tools/live-check.swift" -o "$work/live-check" || exit 2
mkdir -p "$work/.claude/scripts/s4s"
cat > "$work/.claude/scripts/s4s/s4s" <<'SH'
#!/bin/bash
[[ "$1" == holds ]] && { echo "yes, 5m left"; exit 0; }
echo "{\"ok\": true, \"slots\": [{\"who\": \"other\", \"sid\": \"b\", \"needs\": [\"screen\"]}, {\"who\": \"me\", \"sid\": \"a\", \"needs\": [$needs]}]}"
SH
chmod +x "$work/.claude/scripts/s4s/s4s"
live() { CFFIXED_USER_HOME="$work" CLAUDE_CODE_SESSION_ID=a needs="$1" "$work/live-check" "No Such App" "$work" | grep -q "$2"; }
check "a turn without the screen is no turn to click" "live '\"heavy\"' 'no turn on the screen'"
check "a turn with the screen goes on" "live '\"screen\", \"apps\"' 'is not running'"
exit $fails

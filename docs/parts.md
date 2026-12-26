# Parts

Every part, what it gives an app and the call that starts it. The comments in each file hold the detail.

## Windows and panels

| Part | Gives the app | Start with |
|---|---|---|
| `AppMenu` | The app menu: About, Settings ⌘, , Hide ⌘H, Quit ⌘Q, the Edit keys, Close ⌘W, Minimize ⌘M | `AppMenu.install(appName:settings:)` at launch |
| `DockPresence` | A place in the Dock and ⌘Tab while a window is open, when the person wants it. Off by default | `windowOpened()`, `windowClosed()`, `decorate(_:)` |
| `SingleInstance` | A second launch shows the first copy and leaves. The lock is named for the bundle id, so a dev copy runs beside the real app | `claim(in:)` before anything is built, `whenAsked { show }` after |
| `HangingPanel` | The panel under the menu bar icon. It takes the keyboard without bringing the app forward, its top edge stays put, arrows reach it before its controls, the first press counts, and content taller than the screen scrolls | `HangingPanel()`, `contentViewController`, `hang(below: button)`; `.hangingSurface()` on its content |
| `OutsideClick` | A panel that closes on a click elsewhere, leaves a click on its own icon to the icon, and stays while a question asked from it is up | `start()` on opening, `stop()` on closing, `justClosed` before opening |
| `ResizeEdge` | The edge of a floating window with no title bar: 14 points wide, 26 at the corners, with a glow. A panel under the menu bar gets it at its foot alone | `ResizeEdge(contentView)`, `ResizeEdge(contentView, parts: .bottom)` |
| `VisualEffect` | The translucent backdrop | `.background(VisualEffect(material: .popover))` |

## The look of a window

For an app with a window of its own. Set `KitPaint.app` (its colour), `KitPaint.size` and `SettingsKit.paint` once at launch.

| Part | Gives the app | Start with |
|---|---|---|
| `KitPaint` | Surfaces, three levels of words, eight tints of equal weight, sizes that follow the text size | `KitPaint.font(13, .medium)`, `KitPaint.s(12)`, `KitPaint.ink2` |
| `KitButton`, `KitIconButton` | Quiet, soft and main buttons. Their words are never cut unless `gives:` says they may be | `.buttonStyle(KitButton(.main))` |
| `KitSegments`, `KitRadio`, `KitCheck`, `KitTick`, `KitStepper` | Choices, drawn alike | `KitSegments([("Page", nil, false)], chosen:) { }` |
| `KitField`, `KitWell`, `KitPop` | A field, the ground of anything that holds a value, and a menu button. `joined:` keeps a file ending right behind its name | `KitField("Name", text:, joined: true) { Text(".pdf") }` |
| `KitTile`, `KitChip`, `KitBar`, `KitKey` | What kind a row is, a state word, a share, a key | `KitTile("terminal", KitPaint.green)` |
| `KitSheet` | A page of settings: one centred column, in line with the page name | `KitSheet { KitSettings("Look") { } }` |
| `KitCard`, `KitHead`, `KitSettings`, `KitSetting`, `KitEmpty`, `KitCommandBox` | Cards, headings, settings rows, an empty place with its way on, a command to copy | `KitSettings("Look") { KitSetting("Theme") { } }` |

## Settings

| Part | Gives the app | Start with |
|---|---|---|
| `SettingsKit.TopBar` | One window: banner, tabs, and Settings pages along the top | `TopBar(facts, state:tabs:settings:place:…)` |
| `SettingsKit.Shell` | A Settings window of its own, with pages down the side | `Shell(facts, pages:chosen:look:size:…)` |
| `SettingsKit.About` | The About page: what changed, an update check, where files are, what the app costs | `About(facts, icon:…)` |
| `SettingsKit.Search` | A search box over every page's settings. The match is lit and scrolled to | `Search(settings, pages:)`, passed to `Shell` or `TopBar`; `.setting("id")` on each row |
| `SettingsKit.Foot` | Appearance and five sizes | `Foot(look:size:)`; `Size.text(drawnAt:)`, `icon`, `display`, `space` |
| `SettingsKit.BannerView` | The base for an app's own moving banner. It stops when its window is covered or closed | subclass it |
| `SettingsKit.FirstFocus` | A window that opens with no ring round its first button | put it first in the view |

## Running things

| Part | Gives the app | Start with |
|---|---|---|
| `KitCommand` | One command, run to its end or to a limit. It stops one that ignores being asked, and does not wait for a helper left behind | `KitCommand.run("/bin/ps", ["-ax"], limit: 5)` |
| `KitMotion`, `KitPressStyle` | How things move: `fast`, `slow`, `move`, `breathe`, all still with Reduce Motion on | `typealias Motion = KitMotion`, and an extension for what only this app has |
| `KitRehearsal` | The real window used by keys, clicks and drags where nobody sees it, with pictures | `KitRehearsal.stage(view, size)`, then `KitRehearsal(into:window:).run(steps)` behind a `--rehearse` flag |
| `AppCost` | What an app costs in processor and memory, as sys-monitor measured it. Absent without sys-monitor | `AppCost.Sheet.read()?[bundleID]` |

## Checking an app on the real screen

```bash
s4s ask --for 5m --needs screen,apps --why "live round"
swift tools/live-check.swift "Audio Doctor" /tmp/live    # hover, open, close, hidden; exit 0 when all pass
```

It asks s4s for a turn that has the screen before each press, types nothing and changes no setting.

## Finding out why an app is slow or hot

```bash
python3 tools/perf-check.py "Audio Doctor"             # 30 s with nothing open: exit 1 over 0.5% of a core
python3 tools/perf-check.py "Audio Doctor" --limit 2   # its window open
```

It only reads. What each reading points to: `~/.claude/features/mac-apps/perf.md`.

## Widgets

`Widget/build.sh` builds a WidgetKit extension with the command line tools. The top of the file lists the
variables an app's `Widget/build-widget.sh` sets.

| Part | Gives the app | Start with |
|---|---|---|
| `WidgetHost` | The app's side: writes what the widget shows, asks for a redraw within a budget, hears its buttons, ends a widget left from before an update | `WidgetHost(folder:)`, `start()`, `publish(_:headline:)`, `on(_:)` |
| `Widget/WidgetParts.swift` | What a widget reads and is drawn with | `.widget(of:)` and `WidgetBrand` (whose it is), `WidgetFiles.state(_:)`, `WidgetHead`, `WidgetRow`, `WidgetFoot`, `WidgetButton` |

The sync fills `Vendor/ClaudeMacWidget` in an app that has the folder, or whose build scripts name it.

## Signing

macOS ties an answer such as "may use the microphone" to an app's signature. An ad hoc signature is new
with every build, so it asks again after each one.

```bash
scripts/signing-cert.sh              # once per Mac: makes "Alcatraz627 Apps" in the login keychain
```

```bash
# in the app's build.sh
source Vendor/ClaudeMacWidget/sign.sh    # before the widget is built
app_sign "My App.app"                    # after
```

`codesign -d -r- "My App.app"` then names a `certificate leaf` and not a `cdhash`. Without the certificate
the app is signed ad hoc and still runs. The certificate is self-made: Gatekeeper on another Mac does
not know it.

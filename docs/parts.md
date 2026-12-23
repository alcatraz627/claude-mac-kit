# Parts

Every part, what it gives an app and the call that starts it. The comments in each file hold the detail.

## Windows and panels

| Part | Gives the app | Start with |
|---|---|---|
| `AppMenu` | The app menu: About, Settings ⌘, , Hide ⌘H, Quit ⌘Q, the Edit keys, Close ⌘W, Minimize ⌘M | `AppMenu.install(appName:settings:)` at launch |
| `DockPresence` | A place in the Dock and ⌘Tab while a window is open, when the person wants it. Off by default | `windowOpened()`, `windowClosed()`, `decorate(_:)` |
| `SingleInstance` | A second launch shows the first copy and leaves. The lock is named for the bundle id, so a dev copy runs beside the real app | `claim(in:)` before anything is built, `whenAsked { show }` after |
| `HangingPanel` | The panel under the menu bar icon. It takes the keyboard without bringing the app forward, its top edge stays put, arrows reach it before its controls, and the first press counts | `HangingPanel()`, `contentViewController`, `hang(below: button)`; `.hangingSurface()` on its content |
| `OutsideClick` | A panel that closes on a click elsewhere, and leaves a click on its own icon to the icon | `start()` on opening, `stop()` on closing, `justClosed` before opening |
| `ResizeEdge` | The edge of a floating window with no title bar: 14 points wide, 26 at the corners, with a glow. A panel under the menu bar gets it at its foot alone | `ResizeEdge(contentView)`, `ResizeEdge(contentView, parts: .bottom)` |
| `VisualEffect` | The translucent backdrop | `.background(VisualEffect(material: .popover))` |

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
| `AppCost` | What an app costs in processor and memory, as sys-monitor measured it. Absent without sys-monitor | `AppCost.Sheet.read()?[bundleID]` |

## Widgets

`Widget/build.sh` builds a WidgetKit extension with the command line tools. The top of the file lists the
variables an app's `Widget/build-widget.sh` sets.

| Part | Gives the app | Start with |
|---|---|---|
| `WidgetHost` | The app's side: writes what the widget shows, asks for a redraw within a budget, hears its buttons, ends a widget left from before an update | `WidgetHost(folder:)`, `start()`, `publish(_:headline:)`, `on(_:)` |
| `Widget/WidgetParts.swift` | What a widget reads and is drawn with | `WidgetFiles.state(_:)`, `WidgetHead`, `WidgetRow`, `WidgetFoot`, `WidgetButton` |

Make `Vendor/ClaudeMacWidget` once in the app; from then on the sync fills it.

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

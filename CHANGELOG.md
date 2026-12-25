# Changelog

Newest first. The version is in `VERSION`.

## Unreleased

- Settings: with large text the page names stay whole. Their pictures give way first.

### Added
- `tools/perf-check.py`: what a running app costs, whether that is usual for it, and which of its functions
  is doing it.
- The past day's cost on About can sit in an app's own card (`CostDay(cost:card:)`).
- `Tests/scripts.sh`: checks for the widget build, what a widget may show, the sync and the live check's turn.

### Changed
- `WidgetHost.placed` does not answer when macOS cannot say which widgets are placed. It used to say none.
- `kit-sync.sh` makes `Vendor/ClaudeMacWidget` for an app whose scripts use it, and `--check` calls a missing one drift.

### Fixed
- The cost chip leaves memory out for an app that was closed at the last reading. It said 0 MB.
- A panel taller than the screen scrolls, so its last rows and buttons can be reached.
- A panel stays open while a question asked from it waits for its answer.
- A click on the icon right after a click elsewhere opens the panel at once.
- Opening an app twice in quick succession shows its window, even while the first copy is still starting.
- A banner stops what moves in a layer's mask too, when its window is covered or with Reduce Motion on.
- What an app costs is read away from the main thread, and an app opened before sys-monitor shows it later.
- A widget shows nothing from an earlier run of its app.
- A widget started in the same second as an update is no longer ended as an old one. The search for old ones
  is off the main thread.
- A widget that fails to build leaves the app as it was.
- `KitCommand` hands over all its input to a command that has closed its output.
- An impossible figure in the cost file, or an extreme distance in a rehearsal, no longer crashes the app.
- `live-check.swift` needs a turn that has the screen, and presses a place in the menu bar that it has found empty.
- `perf-check.py` gives each reading the weight of the time it covers.

## 0.7.0 (2026-12-23)

### Added
- `KitMotion`: the two speeds, the curve and the spring, in place of four copies. `--slow 8` and `--still`
  work in every app that uses it.
- `KitRehearsal`: uses an app's real window by keys and clicks, out of sight.
- `tools/live-check.swift`: the round with the real pointer on the real screen.
- `ResizeEdge` hears a double click, and can be given a pointer by a rehearsal.
- Settings: ⌘K also searches, ⌘[ and ⌘] turn the page, and the search can land on parts of About.

### Changed
- Settings no longer moves at all with Reduce Motion on.
- An update link opens only on GitHub.

## 0.6.0 (2026-12-23)

### Added
- Search in Settings, in the sidebar and along the top: ⌘F, arrows, Return, Esc. The setting found is lit.
- Five text sizes in place of three, with ⌘+, ⌘− and ⌘0. Text grows most and spacing least.
- `ResizeEdge` can catch chosen sides only, for a panel dragged by its foot.

### Changed
- `SettingsKit.Size.allCases` starts with `smallest`. An app that stores a size by its place in the list
  must shift it by one.

## 0.5.0 (2026-12-23)

### Added
- `HangingPanel`: the panel under a menu bar icon, one in place of five copies. It keeps what each had
  fixed: it still answers after ⌘H, shows over full screen, and takes the first press.

## 0.4.0 (2026-12-23)

### Added
- One certificate signs every app and its widget, so macOS keeps an app's permissions after an update.
- `SingleInstance`: opening an app a second time shows the first copy.
- `KitCommand`: runs a command and gives up at a limit.
- A cover, a changelog, a version, an agent guide and the docs folder.

## 0.3.0 (2026-12-23)

### Added
- `OutsideClick`: a panel closes when you click elsewhere, the app's own window included.
- `TopBar`: one window for an app, with Settings as a tab.
- Desktop widgets with buttons, built without Xcode, that stay after an update.
- `AppCost`: each app can show what it costs, as measured by sys-monitor.

### Fixed
- Panels and windows open with no ring round the first button.

## 0.2.0 (2026-12-22)

### Added
- `SettingsKit`: the About page, live header, appearance and size of a Settings window.
- `BannerView`, the base each app draws its own moving banner on.
- `ResizeEdge`: a floating window's edge is wide enough to catch, and glows.

### Fixed
- ⌘H hides an app that is not in the Dock.

## 0.1.0 (2026-12-11)

### Added
- The app menu, Dock presence and the translucent backdrop, moved out of six apps.
- `kit-sync.sh` copies the kit into each app and names copies that are behind.

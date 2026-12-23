# Changelog

Newest first. The version is in `VERSION`.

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

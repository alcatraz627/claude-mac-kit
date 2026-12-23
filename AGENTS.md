# ClaudeMacKit agent guide

Reader: an agent about to change this repo.

The kit is the one source of code shared by the Mac apps in `apps.txt`. A mistake here reaches
all of them at their next sync.

## Layout

| Part | Job |
|---|---|
| `Sources/ClaudeMacKit/` | The parts. Reference: `docs/parts.md` |
| `Widget/` | `build.sh` and `sign.sh` (sourced by an app's scripts), `WidgetParts.swift` |
| `Tests/ClaudeMacKitTests/` | One file a subject |
| `Tests/*.sh` | The scripts and tools: `perf-check.sh`, and `scripts.sh` for the rest |
| `scripts/` | `kit-sync.sh`, `test.sh`, `signing-cert.sh`, `sdk.sh` |
| `tools/window-id.swift` | Lists an app's windows with their ids, for `screencapture -l` |
| `tools/live-check.swift` | The round with the real pointer: hover, open, close |
| `tools/perf-check.py` | What a running app costs, whether that is usual for it, and which function is doing it |
| `docs/` | `parts.md`, `decisions.md` |

## Build, sync, test

```bash
scripts/test.sh -q                    # a bare `swift test` fails under the command line tools
python3 ~/.claude/scripts/suites/suites.py changed   # core, and what your files call for; `breaks` tests the tests (Tests/suites.json)
scripts/kit-sync.sh APP_ROOT          # copy into one app; no argument means every app in apps.txt
scripts/kit-sync.sh --check           # DRIFT lines and exit 1 for copies that are behind
swift tools/window-id.swift Finder    # window ids, sizes and titles
python3 tools/perf-check.py "Audio Doctor"   # 30 s with nothing open; exit 1 over 0.5% of a core
```

## Before calling a change done

1. `scripts/test.sh -q` passes. A new promise has a test that fails without it.
2. Commit here first, so an app's `VENDORED.md` names a commit.
3. Sync one app, build it, and use the part there. A part no app uses is not done.
4. In the app, `git add Vendor`. A new file is missed by `git commit -a`, and only a fresh clone shows it.
5. `docs/parts.md` and `CHANGELOG.md` say what changed. The app rules that go with a part live in
   `~/.claude/features/mac-apps/`.

## Release

Set `VERSION`, add the `CHANGELOG.md` entry, commit, `git tag vX.Y.Z`, push both. There is nothing
to download: apps copy the files.

## Constraints

- Everything is `public` and documented by what a caller gets. Some apps compile the kit into their
  own module, so a top-level name must not be one an app would pick (`KitCommand`, not `Command`).
- AppKit, SwiftUI, Combine and Foundation only. It builds with the command line tools alone.
- macOS 13 is the oldest target; newer calls sit behind `#available`.
- One default for a setting, written once here. An app's `@AppStorage` reads the constant.
- Nothing animates in a closed or covered window. `BannerView` shows how.
- No part carries one app's look. Each app passes in its own icon, colours and banner, and no two
  apps share a banner.
- Other sessions work in `apps.txt` apps. Sync only the app you are working on.

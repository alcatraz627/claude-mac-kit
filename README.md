# ClaudeMacKit

The code every Claude-made Mac app shares, kept once: the app menu, Dock presence, the translucent backdrop and the resize edge of a floating window.

This folder is the one source. Apps do not depend on it. Each app keeps a copy under `Vendor/ClaudeMacKit/` and compiles it as source, so every app repo builds on its own.

## Working with it

| You want to | Run |
|---|---|
| Change shared code | Edit `Sources/ClaudeMacKit/`, then `scripts/test.sh -q` |
| Push the change into the apps | `scripts/kit-sync.sh` (uses the roots in `apps.txt`) |
| See which apps have drifted | `scripts/kit-sync.sh --check` (exit 1 and a `DRIFT <app>` line per stale copy) |
| Add an app | Add its absolute root to `apps.txt`, run `scripts/kit-sync.sh <root>`, add a local `ClaudeMacKit` target in its `Package.swift` with `path: "Vendor/ClaudeMacKit"` and `exclude: ["VENDORED.md"]` |
| Give an app a desktop widget | `mkdir -p <root>/Vendor/ClaudeMacWidget`, sync, then write `<root>/Widget/build-widget.sh`; `Widget/build.sh` says what it sets. In the app: `WidgetHost(folder:)`, `start()` at launch, `publish(_:headline:)` |
| Show what an app costs | `AppCost.Sheet.read()?[bundleID]`, measured by sys-monitor |

Never edit `Vendor/ClaudeMacKit/` inside an app. Its `VENDORED.md` names the kit commit the copy came from. Each app's `build.sh` runs the check when the kit sits at `../claude-mac-kit` and prints a one-line warning on drift.

## Decision: one source, vendored copies (2026-12-11)

**Chosen.** The kit stays the one source. A sync script copies its sources into each app, and a check names any copy that differs.

**Alternatives considered.**
- Plain copies with no kit: every app owns its own AppMenu and VisualEffect. This is how the code drifted before the kit existed.
- Apps depending on a GitHub-hosted kit: one source and a real dependency, but it adds a remote, versioning and a network step to every build.

**Why.** Same machine and same agents, and every repo must build alone after a fresh clone and be forkable. A path dependency on `../claude-mac-kit` broke both. Vendored source needs no remote and no sibling folder.

**Known cost.** Someone must run `scripts/kit-sync.sh` after a kit change. The `--check` run in each app's `build.sh` is what catches a forgotten sync.

**Revisit if the sync step hurts.**

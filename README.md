<div align="center">
  <img src="assets/cover.svg" alt="ClaudeMacKit" width="640">
</div>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13%2B-black?logo=apple" alt="macOS 13+">
  <img src="https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white" alt="Swift 5.9">
  <img src="https://img.shields.io/badge/Xcode-not%20needed-e2607a" alt="Xcode not needed">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="MIT license">
</p>

## What is this?

Seven small Mac apps had seven copies of the same code: the app menu, the Settings window, a panel that closes when you click elsewhere. A fix in one never reached the others. This is that code, kept once.

No app depends on this repo. Each keeps its own copy of these files and builds alone, from a fresh clone, with only Apple's command line tools. A script brings the copies up to date, and every app's build says so when its copy is behind.

## Architecture

```
  claude-mac-kit                      an app, for example sys-monitor
┌───────────────────────┐           ┌─────────────────────────────────────┐
│ Sources/ClaudeMacKit  │─kit-sync─►│ Vendor/ClaudeMacKit                 │
│   windows, settings,  │           │   compiled with the app             │
│   menus, commands     │           │                                     │
│ Widget/               │─kit-sync─►│ Vendor/ClaudeMacWidget              │
│   widgets, signing    │           │   builds the widget, signs both     │
└───────────────────────┘           │                                     │
  ▲ edit here only                  │ build.sh runs kit-sync --check      │
                                    │   and says when a copy is behind    │
                                    └─────────────────────────────────────┘
```

One source, many copies: an edit made inside an app's `Vendor/` is lost at the next sync.

## Quick start

```bash
git clone https://github.com/alcatraz627/claude-mac-kit.git
cd claude-mac-kit
scripts/test.sh -q                          # build the kit and run its tests
scripts/kit-sync.sh ~/Code/my-app           # copy the kit into an app
scripts/kit-sync.sh --check ~/Code/my-app   # is that copy up to date?
```

Then add a `ClaudeMacKit` target to the app's `Package.swift` with `path: "Vendor/ClaudeMacKit"` and `exclude: ["VENDORED.md"]`, or add the folder to its `swiftc` line.

## By what you came to do

| You want to | Go to |
|---|---|
| See what is in the kit and how to use a part | [docs/parts.md](docs/parts.md) |
| Give an app a desktop widget without Xcode | [docs/parts.md](docs/parts.md#widgets) |
| Stop macOS asking for the same permission after each build | [docs/parts.md](docs/parts.md#signing) |
| Know why the apps copy the kit and do not depend on it | [docs/decisions.md](docs/decisions.md) |
| Change the kit | [AGENTS.md](AGENTS.md) |
| Know what changed | [CHANGELOG.md](CHANGELOG.md) |

## The apps

| App | What it does |
|---|---|
| [sys-monitor](https://github.com/alcatraz627/sys-monitor) | An all-day look at the Mac that adds almost nothing to its load |
| [Audio Doctor](https://github.com/alcatraz627/audio-doctor) | Keeps sound on the devices you prefer |
| [NTFSUtil](https://github.com/alcatraz627/ntfsutil) | Mounts NTFS drives for writing, when it is safe |
| [Xenon Doctor](https://github.com/alcatraz627/xenon-doctor) | Gets two gamepads working with Steam |
| [Switchboard](https://github.com/alcatraz627/switchboard-mac) | A panel for the Mac's switches and its agents |
| [i-dream](https://github.com/alcatraz627/i-dream) | Shows what Claude's dreaming found |
| [Dictation](https://github.com/alcatraz627/local-models) | Hold a key, talk, and the words are typed |

## How work happens here

A part comes here once two apps need it, and leaves its old copies behind. It has a test when a mistake would be silent, and at least one app uses it before it counts as done. What is still to build is a list kept with the guide the apps follow, on the Mac they are made on.

## Repo structure

```
Sources/ClaudeMacKit/   the parts, compiled into each app
Widget/                 build.sh, sign.sh and what widgets are drawn with
Tests/                  swift-testing, run by scripts/test.sh
scripts/                sync, tests, the signing certificate, the SDK picker
tools/                  small programs for working on Mac apps
docs/                   parts and decisions
apps.txt                the apps a bare kit-sync.sh updates
VERSION                 the one place the version is written
```

## License

MIT.

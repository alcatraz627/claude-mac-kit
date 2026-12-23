# Decisions

## Apps copy the kit; they do not depend on it (2026-12-11)

A script copies the sources into each app, and a check names any copy that differs.

| Considered | Why not |
|---|---|
| Each app owns its own copy, with no kit | The copies drift. One default had to be changed by hand in six places, and three apps disagreed with themselves |
| Apps depend on this repo on GitHub | Every build needs the network and a version to follow, and a fork depends on this repo |
| Apps build from the folder beside them | A fresh clone does not have it |

The cost is that somebody has to run `kit-sync.sh`. Each app's build runs the check, so a forgotten
sync is seen. Look at this again if syncing starts to hurt.

## The kit has a repo of its own (2026-12-23)

The folder on the Mac is the original and GitHub is its backup.

| Considered | Why not |
|---|---|
| Inside `its-my-claude` | That repo is a person's Claude setup: rules, guides and scripts for agents. This is Swift that seven apps ship |
| One repo for all shared code | Mac, terminal and web parts share no language, build or readers. A change to one would run the others' checks and fill their history |

What goes where: code an app ships or a Mac developer runs is here. How the apps should look and
behave is guidance for agents and stays in `~/.claude/features/mac-apps/`. The guide names this
folder's path and there is no link between the two. The one Mac program inside `~/.claude`, the light of
`s4s`, keeps a copy of the kit like every other app.

## Any program on this Mac can sign as our apps (2026-12-23)

`scripts/signing-cert.sh` puts the signing key in the login keychain open to every program that runs as the
owner. The owner was told and accepted it.

| Considered | Why not |
|---|---|
| Open to `codesign` alone | macOS stops each build with a keychain window, and an agent cannot answer it |
| Signing ad hoc | macOS forgets an app's permissions at each update, which is what the certificate is for |

The cost: a program already running as the owner could replace an app with its own and keep that app's
permissions, such as the microphone. The certificate means nothing on another Mac.

## A widget's button is a word anyone can say (2026-12-23)

A button sends one word to its app, and macOS does not tell the app who sent it.

| Considered | Why not |
|---|---|
| A secret beside the widget's state file | Any program running as the owner can read that file, and those are the ones to keep out |
| A connection that checks the sender's signature (XPC) | A sandboxed widget may reach only a service registered with launchd, so each app needs a helper and a login item. The certificate above can be used by the same programs |

What is sent this way must be something any program could do without asking macOS: `WidgetHost.on` says so.
Audio Doctor's buttons change the sound device and the healing switch, and any program can already do
both through CoreAudio and the app's settings. Look at this again before a button does more than that.

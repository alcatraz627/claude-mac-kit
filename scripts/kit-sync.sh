#!/bin/bash
# Copy the kit's sources into each app, so every app repo builds on its own.
#
# The kit stays the one source. Each app keeps a copy under
# <app>/Vendor/ClaudeMacKit/ and compiles it as a local SwiftPM target.
#
# Usage:
#   scripts/kit-sync.sh [app-root...]           copy the kit into each app
#   scripts/kit-sync.sh --check [app-root...]   list apps whose copy differs; exit 1 if any
#
# With no app-root, the roots come from apps.txt in the kit (one absolute path
# per line; blank lines and lines starting with # are skipped).
set -euo pipefail

KIT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${KIT}/Sources/ClaudeMacKit"
DEST_REL="Vendor/ClaudeMacKit"
# The widget side. It is compiled into a widget only, so it sits apart.
WIDGET_REL="Vendor/ClaudeMacWidget"

CHECK=0
if [[ "${1:-}" == "--check" ]]; then
    CHECK=1
    shift
fi

APPS=()
if [[ $# -gt 0 ]]; then
    APPS=("$@")
else
    if [[ ! -f "${KIT}/apps.txt" ]]; then
        echo "kit-sync: no app roots given and ${KIT}/apps.txt is missing" >&2
        exit 2
    fi
    while IFS= read -r line; do
        [[ -z "${line// /}" || "${line}" == \#* ]] && continue
        APPS+=("${line}")
    done < "${KIT}/apps.txt"
fi

if [[ ${#APPS[@]} -eq 0 ]]; then
    echo "kit-sync: apps.txt lists no apps" >&2
    exit 2
fi

kit_commit() {
    local c
    # The last commit that changed the sources, so a kit commit that touches
    # only scripts or docs does not make every copy look out of date.
    c="$(git -C "${KIT}" log -1 --format=%h -- Sources 2>/dev/null || true)"
    [[ -n "${c}" ]] || c=unknown
    if [[ -n "$(git -C "${KIT}" status --porcelain -- Sources 2>/dev/null)" ]]; then
        c="${c} plus uncommitted changes"
    fi
    echo "${c}"
}

# An app has the widget half when it has the folder, or when a script that builds it uses it.
has_widget() {
    [[ -d "$1/${WIDGET_REL}" ]] || grep -qs "${WIDGET_REL}" "$1"/*.sh "$1"/scripts/*.sh "$1"/Widget/*.sh
}

drift=0
for app in "${APPS[@]}"; do
    dest="${app}/${DEST_REL}"
    name="$(basename "${app}")"
    if [[ ! -d "${app}" ]]; then
        echo "kit-sync: ${app} is not a directory" >&2
        exit 2
    fi

    if [[ "${CHECK}" -eq 1 ]]; then
        if [[ ! -d "${dest}" ]]; then
            echo "DRIFT ${name}: ${dest} is missing"
            drift=1
        elif ! diff -rq -x VENDORED.md "${SRC}" "${dest}" >/dev/null; then
            echo "DRIFT ${name}: ${dest} differs from the kit"
            diff -rq -x VENDORED.md "${SRC}" "${dest}" | sed 's/^/    /' || true
            drift=1
        elif has_widget "${app}" && [[ ! -d "${app}/${WIDGET_REL}" ]]; then
            echo "DRIFT ${name}: ${app}/${WIDGET_REL} is missing"
            drift=1
        elif has_widget "${app}" && ! diff -rq "${KIT}/Widget" "${app}/${WIDGET_REL}" >/dev/null; then
            echo "DRIFT ${name}: ${app}/${WIDGET_REL} differs from the kit"
            drift=1
        else
            echo "ok    ${name}"
        fi
        continue
    fi

    mkdir -p "${dest}"
    # Copy only .swift files; --delete drops a file the kit no longer has, and
    # the --exclude keeps VENDORED.md (and anything else) out of both.
    rsync -a --delete --include='*.swift' --exclude='*' "${SRC}/" "${dest}/"
    if has_widget "${app}"; then mkdir -p "${app}/${WIDGET_REL}"; rsync -a --delete "${KIT}/Widget/" "${app}/${WIDGET_REL}/"; fi
    cat > "${dest}/VENDORED.md" <<EOF
# Vendored copy of ClaudeMacKit

Kit commit: $(kit_commit)
Source: ${KIT}

Do not edit here. Edit the kit and run \`${KIT}/scripts/kit-sync.sh\`.
\`kit-sync.sh --check\` names any copy that has drifted.
EOF
    echo "synced ${name} -> ${dest} (kit $(kit_commit))"
done

exit "${drift}"

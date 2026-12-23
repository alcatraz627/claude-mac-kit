#!/bin/bash
# Make the certificate that signs our Mac apps, once, on the Mac that builds them.
#
# macOS ties an answer such as "may record system audio" to an app's signature.
# An ad hoc signature changes with every build, so each update asked again. A
# certificate of our own keeps the signature's name the same from build to build.
# Widget/sign.sh uses it when it is here, and signs ad hoc when it is not.
#
#   scripts/signing-cert.sh          make it, or say it is already there
#   scripts/signing-cert.sh --show   only say
#
# It is self-made, so it proves nothing to another Mac. Losing it costs one more
# round of questions. Any program running as you can sign with it: codesign would
# otherwise stop for a keychain dialog in every build.
set -euo pipefail
cd "$(dirname "$0")/.."
source Widget/sign.sh
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"

if [[ "${APP_IDENTITY}" != "-" ]]; then
    echo "'${APP_IDENTITY_NAME}' is in the keychain (${APP_IDENTITY})"
    exit 0
elif [[ "${1:-}" == "--show" ]]; then
    echo "no '${APP_IDENTITY_NAME}' certificate; run scripts/signing-cert.sh"
    exit 1
fi

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT
PASS="$(openssl rand -hex 16)"
openssl req -x509 -newkey rsa:2048 -sha256 -days 7300 -nodes \
    -keyout "${WORK}/key.pem" -out "${WORK}/cert.pem" -subj "/CN=${APP_IDENTITY_NAME}" \
    -addext "keyUsage=critical,digitalSignature" \
    -addext "extendedKeyUsage=critical,codeSigning" \
    -addext "basicConstraints=critical,CA:false" 2>"${WORK}/log" || { cat "${WORK}/log" >&2; exit 1; }
# The keychain cannot read the bundle format a current OpenSSL writes by default.
openssl pkcs12 -export -inkey "${WORK}/key.pem" -in "${WORK}/cert.pem" -out "${WORK}/id.p12" \
    -passout "pass:${PASS}" -macalg sha1 -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES
security import "${WORK}/id.p12" -k "${KEYCHAIN}" -P "${PASS}" -A >/dev/null
source Widget/sign.sh
[[ "${APP_IDENTITY}" != "-" ]] || { echo "the certificate was made but the keychain does not list it" >&2; exit 1; }
echo "'${APP_IDENTITY_NAME}' is ready (${APP_IDENTITY})"

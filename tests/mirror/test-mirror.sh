#!/usr/bin/env bash
# Checks the release mirror from a client container that resolves github.com
# to it. Needs docker and network access (the relay cases hit the real GitHub).
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

MIRROR=./mirror.sh
CURL_IMAGE="curlimages/curl:latest"
BASE="https://github.com/b0bbywan/odios/releases"

work=$(mktemp -d)
trap '"$MIRROR" stop >/dev/null 2>&1 || true; rm -rf "$work"' EXIT

fails=0
check() {
    local desc="$1" expected="$2" actual="$3"
    if [[ "$actual" == "$expected" ]]; then
        echo "ok   - ${desc}"
    else
        echo "FAIL - ${desc}: expected '${expected}', got '${actual}'"
        fails=$((fails + 1))
    fi
}

# curl from a container that sees the mirror as github.com
mcurl() {
    # The CA is added to the system bundle, as on a real client: relayed
    # downloads end on a genuine GitHub host.
    docker run --rm -i --entrypoint sh \
        --add-host "github.com:$("$MIRROR" ip)" \
        "$CURL_IMAGE" -c 'cat /etc/ssl/cert.pem - > /tmp/bundle.pem && exec curl -sS --cacert /tmp/bundle.pem "$@"' \
        sh "$@" < "$("$MIRROR" ca)"
}

mkdir "$work/a" "$work/b"
echo "mirror-fixture" > "$work/a/install.sh"
echo "second-fixture" > "$work/b/install.sh"

"$MIRROR" start "$work/a" pr-0

check "asset under the target tag is served locally" \
    "mirror-fixture" "$(mcurl "$BASE/download/pr-0/install.sh")"

check "missing asset under the target tag is a 404, not relayed" \
    "404" "$(mcurl -o /dev/null -w '%{http_code}' "$BASE/download/pr-0/SHA256SUMS")"

legacy=$(mcurl -L "$BASE/download/2026.7.0rc2/odio_upgrade.py")
check "another tag is relayed to GitHub" "#!" "${legacy:0:2}"

check "latest is relayed to GitHub" \
    "true" "$(mcurl -L "$BASE/latest/download/manifest.json" | jq 'has("odios")')"

"$MIRROR" start "$work/b" pr-0
check "a second start replaces the running mirror" \
    "second-fixture" "$(mcurl "$BASE/download/pr-0/install.sh")"

ln -s "$work/a" "$work/link"
"$MIRROR" start "$work/link" pr-0
check "a symlinked assets directory is followed" \
    "mirror-fixture" "$(mcurl "$BASE/download/pr-0/install.sh")"

"$MIRROR" stop
check "stop removes the container" \
    "" "$(docker ps -a --filter name='^odios-test-mirror$' --format '{{.Names}}')"

"$MIRROR" stop
check "stop is a no-op when nothing runs" "0" "$?"

if (( fails > 0 )); then
    echo "${fails} check(s) failed"
    exit 1
fi
echo "All mirror checks passed"

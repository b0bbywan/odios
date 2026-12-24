#!/usr/bin/env bash
# Stand-in for github.com in test containers: serves a local directory as the
# assets of one release tag and relays every other request to the real GitHub.
#
# Usage: mirror.sh start <assets_dir> <tag>
#        mirror.sh ip      IP to point github.com at (--add-host)
#        mirror.sh ca      host path of the CA certificate clients must trust
#        mirror.sh stop
set -euo pipefail

NAME="odios-test-mirror"
IMAGE="caddy:2"
STATE="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/${NAME}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RELEASE_PATH="b0bbywan/odios/releases/download"

gen_certs() {
    mkdir -p "${STATE}/certs"
    openssl req -x509 -newkey rsa:2048 -nodes -days 2 \
        -subj "/CN=odios test mirror CA" \
        -keyout "${STATE}/ca.key" -out "${STATE}/ca.crt" 2>/dev/null
    openssl req -newkey rsa:2048 -nodes -subj "/CN=github.com" \
        -keyout "${STATE}/certs/github.com.key" -out "${STATE}/github.com.csr" 2>/dev/null
    openssl x509 -req -days 2 -in "${STATE}/github.com.csr" \
        -CA "${STATE}/ca.crt" -CAkey "${STATE}/ca.key" -CAcreateserial \
        -extfile <(echo "subjectAltName=DNS:github.com") \
        -out "${STATE}/certs/github.com.crt" 2>/dev/null
    # Caddy runs as root in its container, docker cp keeps host modes
    chmod 644 "${STATE}/certs/github.com.key"
}

stop() {
    docker rm -f "${NAME}" >/dev/null 2>&1 || true
    rm -rf "${STATE}"
}

start() {
    local assets="${1:?assets directory required}"
    local tag="${2:?tag required}"
    [[ -d "${assets}" ]] || { echo "mirror: ${assets} is not a directory" >&2; exit 1; }

    stop
    gen_certs
    mkdir -p "${STATE}/srv/${RELEASE_PATH}/${tag}"
    cp -R "${assets}/." "${STATE}/srv/${RELEASE_PATH}/${tag}/"

    # docker cp rather than bind mounts: no SELinux relabelling of host paths.
    # No --platform: the mirror always runs natively.
    docker create --name "${NAME}" -e MIRROR_TAG="${tag}" "${IMAGE}" >/dev/null
    docker cp -q "${HERE}/Caddyfile" "${NAME}:/etc/caddy/Caddyfile"
    docker cp -q "${STATE}/certs" "${NAME}:/certs"
    docker cp -q "${STATE}/srv/." "${NAME}:/srv/"
    docker start "${NAME}" >/dev/null

    for _ in $(seq 1 50); do
        docker exec "${NAME}" nc -z 127.0.0.1 443 2>/dev/null && return 0
        sleep 0.2
    done
    echo "mirror: not listening on 443" >&2
    docker logs "${NAME}" >&2 || true
    exit 1
}

case "${1:-}" in
    start) shift; start "$@" ;;
    stop)  stop ;;
    ip)    docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "${NAME}" ;;
    ca)    echo "${STATE}/ca.crt" ;;
    *)     echo "Usage: $0 start <assets_dir> <tag> | ip | ca | stop" >&2; exit 2 ;;
esac

#!/bin/bash
set -e

# Run from the project root regardless of where the script is invoked from,
# so relative paths (build context, docker cp source) stay stable.
cd "$(dirname "${BASH_SOURCE[0]}")/.."

CONTAINER_NAME="odios-test"
GITHUB_REPO="b0bbywan/odios"
GITHUB_RELEASE_BASE_URL="https://github.com/${GITHUB_REPO}/releases"

_DEFAULT_TAG="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo latest)"
_DEFAULT_TAG="${_DEFAULT_TAG//\//-}"   # docker tags reject '/', branch names don't
REMOTE_IMAGE="${REMOTE_IMAGE:-ghcr.io/${GITHUB_REPO}/test:${_DEFAULT_TAG}}"
PLATFORM="${PLATFORM:-}"  # e.g. linux/arm64, linux/arm/v7, linux/arm/v6
AMD64_BASE="${AMD64_BASE:-}"  # amd64 base for local builds, e.g. ubuntu:26.04
BUILD_LOCAL=false

# ─── Helpers ──────────────────────────────────────────────────────────────────

# Bash snippet to prepend to any `docker exec -u <user> bash -c` body that
# needs to talk to `systemd --user@<user>`. `docker exec` doesn't open a PAM
# session, so XDG_RUNTIME_DIR/DBUS_SESSION_BUS_ADDRESS aren't set; and linger
# brings the user manager up async after PID1, so we may also race start_container.
USER_SYSTEMD_PRELUDE='
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    for _ in $(seq 1 30); do
        [[ -S "$XDG_RUNTIME_DIR/systemd/private" ]] && break
        sleep 0.5
    done
'

platform_flags() {
    [[ -n "${PLATFORM}" ]] && echo "--platform ${PLATFORM}" || true
}

build_flags() {
    platform_flags
    [[ -n "${AMD64_BASE}" ]] && echo "--build-arg AMD64_BASE=${AMD64_BASE}" || true
}

# BUILD_CACHE_FROM: registry cache holding the playbook-independent stage, so
# only the final COPY of this checkout's playbook is built.
build_image() {
    local bflags; bflags=$(build_flags)
    if [[ -n "${BUILD_CACHE_FROM:-}" ]]; then
        # shellcheck disable=SC2086
        docker buildx build --load --cache-from "type=registry,ref=${BUILD_CACHE_FROM}" \
          ${bflags} -t "${REMOTE_IMAGE}" -f tests/Dockerfile.test .
    else
        # shellcheck disable=SC2086
        docker build ${bflags} -t "${REMOTE_IMAGE}" -f tests/Dockerfile.test .
    fi
}

resolve_image() {
    local pflags; pflags=$(platform_flags)
    if [[ "${BUILD_LOCAL}" == "true" ]]; then
        echo "=== Building image locally ==="
        build_image
    else
        echo "=== Pulling image ==="
        # shellcheck disable=SC2086
        docker pull ${pflags} "${REMOTE_IMAGE}" || {
            echo "Pull failed, falling back to local build..."
            build_image
        }
    fi
}

MIRROR="tests/mirror/mirror.sh"
MIRROR_TAG=""

# With ODIOS_MIRROR_DIR set, that directory stands in for TAG's release on
# github.com; every other download still reaches the real GitHub.
mirror_start() {
    [[ -n "${ODIOS_MIRROR_DIR:-}" ]] || return 0
    local tag="$1" archive f
    [[ "$tag" != latest ]] || {
        echo "ERROR: ODIOS_MIRROR_DIR needs an explicit TAG, not latest" >&2
        exit 1
    }
    [[ "$tag" == pr-* ]] && archive="odio-dev.tar.gz" || archive="odio-${tag}.tar.gz"
    for f in "$archive" install.sh manifest.json SHA256SUMS; do
        [[ -f "${ODIOS_MIRROR_DIR}/${f}" ]] || {
            echo "ERROR: ODIOS_MIRROR_DIR=${ODIOS_MIRROR_DIR}: missing ${f}" >&2
            exit 1
        }
    done
    echo "=== Starting release mirror for ${tag} (${ODIOS_MIRROR_DIR}) ==="
    "$MIRROR" start "${ODIOS_MIRROR_DIR}" "$tag"
    MIRROR_TAG="$tag"
}

start_container() {
    resolve_image

    local pflags; pflags=$(platform_flags)
    local mflags=()
    [[ -n "${MIRROR_TAG}" ]] && mflags=(--add-host "github.com:$("$MIRROR" ip)")
    echo "=== Starting container with systemd${PLATFORM:+ ($PLATFORM)} ==="
    docker rm -f "${CONTAINER_NAME}" 2>/dev/null || true
    # shellcheck disable=SC2086
    docker run -d \
      --name "${CONTAINER_NAME}" \
      --privileged \
      --cgroupns=host \
      --user root \
      -v /sys/fs/cgroup:/sys/fs/cgroup:rw \
      ${pflags} \
      "${mflags[@]}" \
      "${REMOTE_IMAGE}"

    echo "=== Waiting for container ==="
    sleep 3

    if [[ -n "${MIRROR_TAG}" ]]; then
        echo "=== Trusting the release mirror CA ==="
        docker cp -q "$("$MIRROR" ca)" \
            "${CONTAINER_NAME}:/usr/local/share/ca-certificates/odios-test-mirror.crt"
        docker exec "${CONTAINER_NAME}" update-ca-certificates
    fi
}

install_sh_url() {
    local tag="$1"
    if [[ -n "${INSTALL_SH_URL:-}" ]]; then
        echo "${INSTALL_SH_URL}"
    elif [[ "$tag" == "latest" ]]; then
        echo "${GITHUB_RELEASE_BASE_URL}/latest/download/install.sh"
    else
        echo "${GITHUB_RELEASE_BASE_URL}/download/${tag}/install.sh"
    fi
}

# odio_upgrade.py was a release asset up to 2026.7.0rc2; the odioctl package
# replaced it. Pinned there so the fetch path keeps exercising a pre-odioctl
# runtime against the target, whatever the target is.
LEGACY_ODIO_UPGRADE_TAG="2026.7.0rc2"

odio_upgrade_url() {
    echo "${GITHUB_RELEASE_BASE_URL}/download/${LEGACY_ODIO_UPGRADE_TAG}/odio_upgrade.py"
}

# Re-apply the same target through the odioctl the previous run installed:
# proves the migration handed control over to the package.
run_odioctl_upgrade() {
    local tag="$1"
    local install_mode="${2:-image}"
    local exec_user="${3:-odio}"

    echo "=== odioctl upgrade apply → run as ${exec_user} (target=${tag}, mode=${install_mode}) ==="
    docker exec -u "${exec_user}" -e INSTALL_MODE="${install_mode}" "${CONTAINER_NAME}" \
        /usr/bin/odioctl upgrade apply --version "${tag}" --force
}

run_odio_upgrade_fetch() {
    local tag="$1"
    local install_mode="${2:-image}"
    local url
    url=$(odio_upgrade_url)

    echo "=== curl odio-upgrade (${url}) → run as odio (target=${tag}, mode=${install_mode}) ==="
    docker exec -u odio -e INSTALL_MODE="${install_mode}" "${CONTAINER_NAME}" bash -c "
        curl -fsSL '${url}' -o /tmp/odio-upgrade &&
        chmod +x /tmp/odio-upgrade &&
        /tmp/odio-upgrade --version '${tag}' --force
    "
    run_odioctl_upgrade "${tag}" "${install_mode}"
}

run_odio_upgrade_embedded() {
    local tag="$1"
    local install_mode="${2:-image}"
    local extra=("${@:3}")            # args after tag + mode forwarded to odio-upgrade

    echo "=== embedded /usr/local/bin/odio-upgrade → run as odio (target=${tag}, mode=${install_mode}) ==="
    if [[ "${install_mode}" == "live" ]]; then
        # live touches `systemctl --user`, so it needs XDG_RUNTIME_DIR and the
        # lingered user manager (up from the baseline image boot) — same prelude
        # as the systemctl path.
        docker exec -u odio -e INSTALL_MODE="${install_mode}" "${CONTAINER_NAME}" \
            bash -c "${USER_SYSTEMD_PRELUDE}"'exec /usr/local/bin/odio-upgrade --version "$1" --force "${@:2}"' \
            _ "${tag}" "${extra[@]}"
    else
        docker exec -u odio -e INSTALL_MODE="${install_mode}" "${CONTAINER_NAME}" \
            /usr/local/bin/odio-upgrade --version "${tag}" --force "${extra[@]}"
    fi
}

# Create a non-target_user with NOPASSWD sudo. Shared by the install/
# upgrade variants that exercise the path where the invoker is not the
# target_user.
setup_other_user() {
    local user="$1"
    echo "=== Setting up ${user} (NOPASSWD sudo) ==="
    docker exec "${CONTAINER_NAME}" bash -c "
        useradd -m -s /bin/bash ${user} &&
        echo '${user} ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/${user}
    "
}

# Validates that a non-target_user member of the `users` + `odio` groups
# can trigger an upgrade by running odio-upgrade directly (no sudo prefix).
# The odio group grants read on /var/lib/odio/state.json, install.sh's
# internal sudo handles the privileged bits via /etc/sudoers.d. Pre-
# creates the `odio` group because baselines that predate this PR don't
# have it yet.
run_odio_upgrade_fetch_as_other_user() {
    local tag="$1"
    local install_mode="${2:-image}"
    local user="bob"
    local url
    url=$(odio_upgrade_url)

    setup_other_user "${user}"
    echo "=== Adding ${user} to users + odio groups ==="
    docker exec "${CONTAINER_NAME}" bash -c "
        groupadd -f odio &&
        usermod -aG users,odio ${user}
    "

    echo "=== curl odio-upgrade (${url}) → run as ${user} (target=${tag}, mode=${install_mode}) ==="
    docker exec -u "${user}" -e INSTALL_MODE="${install_mode}" "${CONTAINER_NAME}" bash -c "
        curl -fsSL '${url}' -o /tmp/odio-upgrade &&
        chmod +x /tmp/odio-upgrade &&
        /tmp/odio-upgrade --version '${tag}' --force
    "
    run_odioctl_upgrade "${tag}" "${install_mode}" "${user}"
}

# Validates that a non-target_user with NOPASSWD sudo can run install.sh
# for TARGET_USER=odio. install.sh's internal `sudo apt-get` and the
# playbook's `become` both rely on the invoker's sudo; the playbook
# creates the odio user/group itself.
run_install_as_other_user() {
    local tag="$1"
    local user="bob"
    setup_other_user "${user}"
    run_install "${tag}" "${user}" image "${@:2}"
}

# Real-release path: odio.love/manifest.json drives the target via
# `odio-upgrade check`, then `systemctl --user start odio-upgrade.service`
# runs the unit (no --version arg). Only valid when the published manifest
# already points at TAG (post-release tag pushes).
baseline_has_odioctl() {
    docker exec "${CONTAINER_NAME}" test -x /usr/bin/odioctl
}

run_odio_upgrade_systemctl() {
    local tag="$1"
    local install_mode="${2:-live}"

    # odioctl's check unit reads /etc/default/odioctl; apply then takes the tag from upgrades.json.
    if baseline_has_odioctl; then
        echo "=== Pinning ODIOCTL_ODIOS_VERSION=${tag} in /etc/default/odioctl ==="
        docker exec "${CONTAINER_NAME}" bash -c "echo 'ODIOCTL_ODIOS_VERSION=${tag}' > /etc/default/odioctl"
    fi

    echo "=== odio-upgrade check + systemctl --user start odio-upgrade.service (mode=${install_mode}) ==="
    docker exec -u odio -e INSTALL_MODE="${install_mode}" "${CONTAINER_NAME}" bash -c "${USER_SYSTEMD_PRELUDE}"'
        systemctl --user start --wait odio-check-upgrade.service || systemctl --user start --wait odio-upgrade.service
    '
}

# Enable qbzd once every role is at the target: the apply that installs it must
# also run odio_api (no RUN_ODIO_API=N), whose config.yaml lists the services.
run_enable_qbzd() {
    local tag="$1"
    local config=/home/odio/.config/odio-api/config.yaml

    run_odioctl_upgrade "${tag}"
    if docker exec "${CONTAINER_NAME}" grep -q 'qbzd\.service' "${config}"; then
        echo "ERROR: qbzd.service already in ${config} before enabling it" >&2
        exit 1
    fi

    echo "=== odioctl components enable qbzd, then check + apply (target=${tag}) ==="
    # components offers what the cached release catalog lists: cache the
    # target's, through the odioctl the upgrade just installed.
    docker exec -u odio -e INSTALL_MODE=image "${CONTAINER_NAME}" bash -c '
        set -e
        /usr/bin/odioctl upgrade check --version "$1" || [[ $? == 1 ]]
        /usr/bin/odioctl components enable qbzd
        rc=0; /usr/bin/odioctl upgrade check --version "$1" || rc=$?
        [[ $rc == 1 ]] || { echo "ERROR: check exited $rc, expected 1 (qbzd pending)" >&2; exit 1; }
        /usr/bin/odioctl upgrade apply
    ' _ "${tag}"

    if ! docker exec "${CONTAINER_NAME}" grep -q 'qbzd\.service' "${config}"; then
        echo "ERROR: qbzd.service missing from ${config} after the upgrade" >&2
        exit 1
    fi
    echo "=== qbzd.service listed in ${config} ==="
}

# Upgrade a pipewire baseline: the config odios used to deploy must be gone.
run_upgrade_pipewire() {
    local tag="$1"
    local config=/home/odio/.config/pipewire/pipewire-pulse.conf

    run_odioctl_upgrade "${tag}"
    if docker exec "${CONTAINER_NAME}" test -e "${config}"; then
        echo "ERROR: ${config} still there after the upgrade" >&2
        exit 1
    fi
}

# Runs the odioctl the install/upgrade just put in place — a missing binary is
# itself a failure of the run under test.
assert_state_schema() {
    local target="$1"
    docker exec -u odio "${CONTAINER_NAME}" /usr/bin/odioctl upgrade verify --expected-version "$target"
}

# Leftovers every baseline carries or predates, including those without state.json.
assert_cleanup() {
    local path mympd=/home/odio/.config/mympd
    for path in /etc/apt/sources.list.d/upmpdcli.sources \
                /etc/apt/preferences.d/odio-testing \
                /usr/local/bin/pulse-tcp.sh /usr/lib/systemd/user/pulse-tcp.service \
                "${mympd}/pics/odio.html"; do
        if docker exec "${CONTAINER_NAME}" test -e "${path}"; then
            echo "ERROR: ${path} still there after the upgrade" >&2
            exit 1
        fi
    done
    if docker exec "${CONTAINER_NAME}" grep -qs 'browse/pics/odio\.html' "${mympd}/state/home_list"; then
        echo "ERROR: ${mympd}/state/home_list still links to odio.html after the upgrade" >&2
        exit 1
    fi
}

# EXPECT_VERSION: after an install, assert that version is the one that landed
# (smoke test of a published release, where the tag asked for may be `latest`).
assert_expected_version() {
    [[ -n "${EXPECT_VERSION:-}" ]] || return 0
    echo "=== Asserting the install landed on ${EXPECT_VERSION} ==="
    assert_state_schema "${EXPECT_VERSION}"
}

# Assert the odio_progress callback fired on the captured upgrade output:
# begin/progress/end events plus the synthetic setup/finalize bracket steps.
assert_progress() {
    local log="$1" ev step
    for ev in begin progress end; do
        grep -q "ODIO_PROGRESS=.*\"event\": \"${ev}\"" "$log" \
          || { echo "ERROR: odio_progress '${ev}' event missing" >&2; exit 1; }
    done
    for step in setup finalize; do
        grep -q "ODIO_PROGRESS=.*\"step\": \"${step}\"" "$log" \
          || { echo "ERROR: odio_progress '${step}' step missing" >&2; exit 1; }
    done
    echo "=== odio_progress OK (begin/setup/.../finalize/end) ==="
}

# Asserts an audioserver=pipewire run landed: pipewire's units enabled and
# pulseaudio's not (masked when it was there, absent on a fresh install), and
# every per-role backend resolved to the name pipewire answers to.
assert_pipewire() {
    echo "=== Asserting audioserver=pipewire ==="
    docker exec -u odio "${CONTAINER_NAME}" bash -c "${USER_SYSTEMD_PRELUDE}"'
        set -e
        fail() { echo "ERROR: $*" >&2; exit 1; }
        state() { systemctl --user is-enabled "$1" 2>/dev/null || true; }

        for unit in pipewire.socket pipewire.service pipewire-pulse.socket \
                    pipewire-pulse.service wireplumber.service; do
            st=$(state "$unit")
            [[ "$st" == enabled ]] || fail "$unit is [$st], want enabled"
        done
        for unit in pulseaudio.service pulse-tcp.service; do
            st=$(state "$unit")
            [[ "$st" != enabled ]] || fail "$unit is still enabled"
        done

        conf=$HOME/.config/mpd/mpd.conf
        grep -q "BLOCK - output audioserver" "$conf" \
            || fail "mpd.conf has no audioserver output block"
        if grep -q "BLOCK - output pulseaudio" "$conf"; then
            fail "mpd.conf still carries the legacy pulseaudio output block"
        fi
        grep -q pipewire "$conf" || fail "mpd.conf output is not pipewire"

        conf=$HOME/.config/shairport-sync/shairport-sync.conf
        grep -q "output_backend = \"pa\";" "$conf" \
            || fail "shairport-sync output_backend is not pa"

        conf=$HOME/.config/snapclient/snapclient.conf
        grep -q -- "--player pulse" "$conf" \
            || fail "snapclient no longer reaches pipewire through pulse"

        python3 <<\PYSTATE
import json, sys
roles = json.load(open("/var/lib/odio/state.json"))["roles"]
if "pipewire" not in roles:
    sys.exit("pipewire missing from state.json roles: %s" % sorted(roles))
if "pulseaudio" in roles:
    sys.exit("pulseaudio still in state.json roles: %s" % sorted(roles))
print("state.json roles OK, pipewire", roles["pipewire"])
PYSTATE
    '
    echo "=== audioserver=pipewire OK ==="
}

# customServices through a conf.d drop-in: mpd2mpris is added, upmpdcli turns
# internal (unlisted, not controllable), every other service stays listed.
assert_custom_services() {
    echo "=== Asserting odio-api customServices ==="
    docker exec -u odio "${CONTAINER_NAME}" bash -c "${USER_SYSTEMD_PRELUDE}"'
        set -e
        fail() { echo "ERROR: $*" >&2; exit 1; }
        api=http://localhost:8018
        dropin=$HOME/.config/odio-api/conf.d/99-test-custom.yml

        listed() {
            curl -fsS --retry 30 --retry-delay 1 --retry-all-errors "$api/services" \
              | python3 -c "import json, sys; print(*sorted(s[\"name\"] for s in json.load(sys.stdin) if s[\"running\"] or not sys.argv[1:]), sep=\"\n\")" "$@"
        }
        restart_url="$api/services/user/upmpdcli.service/restart"

        before=$(listed)
        ! grep -qx mpd2mpris.service <<<"$before" || fail "mpd2mpris.service already listed"
        grep -qx upmpdcli.service <<<"$before" || fail "upmpdcli.service not listed"

        trap "rm -f \"$dropin\"; systemctl --user restart odio-api.service" EXIT
        cat > "$dropin" <<EOF
systemd:
  customServices:
    user:
      - name: mpd2mpris.service
      - name: upmpdcli.service
        internal: true
EOF
        systemctl --user restart odio-api.service

        want=$( { grep -vx upmpdcli.service <<<"$before"; echo mpd2mpris.service; } | LC_ALL=C sort)
        got=$(listed | LC_ALL=C sort)
        [[ "$got" == "$want" ]] || fail "services are [$got], want [$want]"
        listed running | grep -qx mpd2mpris.service || fail "mpd2mpris.service is not running"

        code=$(curl -sS -o /dev/null -w "%{http_code}" -X POST "$restart_url")
        [[ "$code" == 404 ]] || fail "restart of internal upmpdcli.service returned $code, want 404"
    '
    echo "=== customServices OK ==="
}

# disable.yml as odioctl will run it: only the removals, what stays installed
# comes from the state. Three roles (a hook, a user unit, a system unit) and two
# features (one with a unit, one with a hook), on an odio installed without
# spotifyd: the odio_api replay must not bring it back from the defaults.
DISABLE_VARS='{
  "odios_disable_roles": ["shairport_sync", "branding", "bluetooth"],
  "odios_disable_features": {"mympd": "mpd", "tidal": "upmpdcli"}
}'

run_disable() {
    # shellcheck disable=SC2046
    docker exec $(ansible_exec_user) $(mitogen_exec_env) "${CONTAINER_NAME}" \
      ansible-playbook -i inventory/localhost.yml \
        /opt/odios/ansible/disable.yml \
        $(ansible_extra_flags) \
        -e "${DISABLE_VARS}" \
        "$@"
}

assert_disabled() {
    echo "=== Asserting the removals landed ==="
    docker exec -u odio "${CONTAINER_NAME}" bash -c "${USER_SYSTEMD_PRELUDE}"'
        set -e
        fail() { echo "ERROR: $*" >&2; exit 1; }

        for unit in shairport-sync.service mympd.service; do
            st=$(systemctl --user is-enabled "$unit" 2>/dev/null || true)
            [[ "$st" != enabled ]] || fail "$unit is still enabled"
            ! systemctl --user is-active --quiet "$unit" || fail "$unit is still active"
        done
        for unit in upmpdcli.service odio-api.service; do
            systemctl --user is-active --quiet "$unit" || fail "$unit is not active"
        done

        ! grep -q "BLOCK - odio-motd" ~/.profile || fail "~/.profile still hooks odio-motd"
        [[ ! -e ~/.hushlogin ]] || fail "~/.hushlogin is still there"

        conf=~/.config/upmpdcli/upmpdcli.conf
        grep -q "^#tidaluser" "$conf" || fail "tidaluser is not commented out"
        ! grep -q "^tidaluser" "$conf" || fail "tidaluser is still set"
        grep -q "^qobuzuser" "$conf" || fail "qobuzuser went with tidal"

        conf=~/.config/odio-api/config.yaml
        for unit in spotifyd.service shairport-sync.service mympd.service bluetooth.service; do
            ! grep -q "$unit" "$conf" || fail "odio-api still lists $unit"
        done
        ! grep -q "^bluetooth:" "$conf" || fail "odio-api still has a bluetooth section"
    '
    docker exec "${CONTAINER_NAME}" bash -c '
        set -e
        fail() { echo "ERROR: $*" >&2; exit 1; }

        st=$(systemctl is-enabled bluetooth.service 2>/dev/null || true)
        [[ "$st" != enabled ]] || fail "bluetooth.service is still enabled"
        ! systemctl is-active --quiet bluetooth.service || fail "bluetooth.service is still active"
    '
    echo "=== Removals OK ==="
}

# Live embedded upgrade with --progress, capturing stdout to assert the callback fired.
run_odio_upgrade_progress() {
    local tag="$1"
    local log=/tmp/odio-upgrade-progress.log
    run_odio_upgrade_embedded "${tag}" live --progress > "${log}" 2>&1 \
      || { cat "${log}"; echo "odio-upgrade failed" >&2; exit 1; }
    cat "${log}"
    assert_progress "${log}"
}

run_install() {
    local tag="$1"
    local exec_user="${2:-}"          # empty = root
    local install_mode="${3:-image}"  # image (default) | live
    local extra_env=()                # remaining args: KEY=VAL pairs forwarded to env(1)
    if (( $# > 3 )); then
        shift 3
        extra_env=("$@")
    fi
    local url
    url=$(install_sh_url "$tag")

    local user_flag=()
    [[ -n "$exec_user" ]] && user_flag=(-u "$exec_user")

    echo "=== curl | bash ${exec_user:+as $exec_user }(${url}) [mode=${install_mode}${extra_env:+ extra: ${extra_env[*]}}] ==="
    docker exec "${user_flag[@]}" "${CONTAINER_NAME}" \
      env \
        INSTALL_MODE="${install_mode}" \
        TARGET_USER=odio \
        ODIOS_VERSION="${tag}" \
        "${extra_env[@]}" \
      bash -c "curl -fsSL '${url}' | bash"
}

# ─── Actions ──────────────────────────────────────────────────────────────────

while [[ "${1:-}" == --* ]]; do
    case "$1" in
      --build) BUILD_LOCAL=true ;;
      --help|-h)
        echo "Usage: $0 [--build] [action] [args...]"
        echo ""
        echo "  --build            - Force local image build instead of pulling from GHCR"
        echo ""
        echo "  Env vars:"
        echo "    PLATFORM           - Docker platform (e.g. linux/arm64, linux/arm/v7, linux/arm/v6)"
        echo "    BUILD_CACHE_FROM   - Registry cache ref for local builds (e.g. ghcr.io/b0bbywan/odios/test:buildcache)"
        echo "    INSTALL_SH_URL     - install.sh URL for the install actions, instead of TAG's release asset"
        echo "    EXPECT_VERSION     - After an install action, assert this version is the one installed"
        echo "    ODIOS_MIRROR_DIR   - Directory with the target TAG's release assets (archive, install.sh,"
        echo "                         manifest.json, SHA256SUMS), served in place of its GitHub release"
        echo ""
        echo "  test               - Pull/build + start + run playbook directly (default)"
        echo "  shell              - Shell into running container"
        echo "  rerun              - Re-run playbook without restart, then assert odio-api customServices"
        echo "  clean              - Remove container"
        echo "  install [TAG]               - Test install.sh as user odio (sudo)"
        echo "  install-root [TAG]          - Test install.sh as root, TARGET_USER=odio"
        echo "  install-as-other-user [TAG] - Test install.sh as bob (NOPASSWD sudoer), TARGET_USER=odio"
        echo "  test-pipewire      - Start + run the playbook with audioserver=pipewire, then assert the result"
        echo "  test-disable       - Start + run the playbook, then disable.yml as odioctl will → assert the removals"
        echo "  rerun-disable      - Re-run disable.yml without restart (idempotence + same assertions)"
        echo "  rerun-pipewire     - Re-run it without restart (idempotence + same assertions)"
        echo "  test-as-other-user          - Run playbook directly as bob (live mode) → exercises become_for_target_user paths"
        echo "                                TAG examples: latest, pr-2, 2026.3.0"
        echo "  upgrade B T        - Upgrade from baseline tag B to target tag T (INSTALL_MODE=live)"
        echo "  upgrade-from-image-fetch T     - Upgrade to T on REMOTE_IMAGE via the last published odio-upgrade, then re-apply with odioctl"
        echo "  upgrade-from-image-embedded T  - Same, but uses the baseline's /usr/local/bin/odio-upgrade"
        echo "  upgrade-from-image-odioctl T   - Same, but uses the baseline's /usr/bin/odioctl"
        echo "  upgrade-from-image-systemctl T - Same, but via systemctl --user start odio-upgrade.service"
        echo "                                   (odioctl baselines: T pinned in /etc/default/odioctl;"
        echo "                                    older ones: skipped unless odio.love/manifest.json names T)"
        echo "  upgrade-from-image-progress T  - Same (embedded, live) but with --progress → assert odio_progress events"
        echo "  upgrade-from-image-enable-qbzd T - Upgrade to T with the baseline's odioctl, enable qbzd, check + apply"
        echo "                                     → assert qbzd.service lands in odio-api's config.yaml"
        echo "  upgrade-from-image-pipewire T  - Upgrade a pipewire baseline to T with its odioctl"
        echo "                                   → assert pipewire-pulse.conf is gone"
        exit 0
        ;;
    esac
    shift
done

case "${1:-}" in
  shell|rerun|rerun-as-other-user|clean|install|install-root|install-as-other-user|test|test-as-other-user|test-pipewire|rerun-pipewire|test-disable|rerun-disable|upgrade|upgrade-from-image-fetch|upgrade-from-image-embedded|upgrade-from-image-odioctl|upgrade-from-image-systemctl|upgrade-from-image-fetch-as-other-user|upgrade-from-image-progress|upgrade-from-image-enable-qbzd|upgrade-from-image-pipewire)
    ACTION="$1"
    shift
    ;;
  *)
    ACTION="test"
    ;;
esac

install_ansible() {
    local pins
    mapfile -t pins < <(./scripts/lock-pin.py ansible-core mitogen)
    echo "=== Installing ${pins[*]} ==="
    docker exec "${CONTAINER_NAME}" \
      pip3 install --break-system-packages --quiet "${pins[@]}"
}

# Enable Mitogen on the direct playbook path via env vars (CI speedup);
# resolves the strategy dir, emits nothing if mitogen is absent.
mitogen_exec_env() {
    local dir
    dir=$(docker exec "${CONTAINER_NAME}" python3 -c \
      'import os, ansible_mitogen; print(os.path.join(os.path.dirname(ansible_mitogen.__file__), "plugins", "strategy"))' \
      2>/dev/null) || return 0
    [[ -n "$dir" ]] && echo "-e ANSIBLE_STRATEGY=mitogen_linear -e ANSIBLE_STRATEGY_PLUGINS=${dir}"
}

# Under QEMU user-mode, sudo setuid is not honoured — run ansible as root.
# On native x86 we keep -u odio to also exercise the sudo escalation path.
# When running as root, target_user must be passed explicitly (defaults to
# ansible_user_id which would be root, blocked by the playbook guard).
ansible_exec_user() {
    [[ -z "${PLATFORM}" ]] && echo "-u odio" || true
}

ansible_extra_flags() {
    [[ -n "${PLATFORM}" ]] && echo "-e target_user=odio -e install_mode=image" || true
}

# Direct playbook runs skip install.sh, which reads odio_version from the
# build's VERSION file. Same git-describe as pull-request.yml: the -N-g suffix is
# what turns odio_testing_repo on, needed while odioctl is a pre-release.
odio_version_flag() {
    echo "-e odio_version=$(git describe --tags --long --always --match='[0-9][0-9][0-9][0-9].*')"
}

# The direct-playbook run shared by the test/rerun actions; extra args land
# on the ansible-playbook command line.
run_playbook() {
    # shellcheck disable=SC2046
    docker exec $(ansible_exec_user) $(mitogen_exec_env) "${CONTAINER_NAME}" \
      ansible-playbook -i inventory/localhost.yml \
        /opt/odios/ansible/playbook.yml \
        $(ansible_extra_flags) $(odio_version_flag) \
        -e "mpd_discplayer_gnu_email=test@example.com" \
        "$@"
}

case "${ACTION}" in
  test)
    start_container
    install_ansible

    echo "=== Running playbook ==="
    run_playbook -v "$@"

    echo "=== Done ==="
    ;;

  shell)
    # shellcheck disable=SC2046
    docker exec -it $(ansible_exec_user) "${CONTAINER_NAME}" bash
    ;;

  rerun)
    echo "=== Re-running playbook ==="
    run_playbook "$@"
    # PLATFORM runs are in image mode: no odio-api to query.
    [[ -n "${PLATFORM}" ]] || assert_custom_services
    ;;

  test-pipewire)
    start_container
    install_ansible

    echo "=== Running playbook (audioserver=pipewire) ==="
    run_playbook -v -e audioserver=pipewire "$@"
    assert_pipewire

    echo "=== Done ==="
    ;;

  rerun-pipewire)
    echo "=== Re-running playbook (audioserver=pipewire) ==="
    run_playbook -e audioserver=pipewire "$@"
    assert_pipewire
    ;;

  test-disable)
    start_container
    install_ansible

    echo "=== Running playbook (without spotifyd) ==="
    run_playbook -e install_spotifyd=false "$@"

    echo "=== Running disable.yml ==="
    run_disable -v
    assert_disabled

    echo "=== Done ==="
    ;;

  rerun-disable)
    echo "=== Re-running disable.yml ==="
    run_disable
    assert_disabled
    ;;

  rerun-as-other-user)
    echo "=== Re-running playbook as bob ==="
    # shellcheck disable=SC2046
    docker exec -u bob $(mitogen_exec_env) "${CONTAINER_NAME}" \
      ansible-playbook -i inventory/localhost.yml /opt/odios/ansible/playbook.yml \
        -e target_user=odio \
        -e install_mode=live \
        $(odio_version_flag) \
        -e "mpd_discplayer_gnu_email=test@example.com" \
        "$@"
    ;;

  clean)
    docker rm -f "${CONTAINER_NAME}" 2>/dev/null || true
    "$MIRROR" stop
    echo "Cleaned."
    ;;

  install)
    BASELINE="${1:-latest}"
    shift || true
    mirror_start "${BASELINE}"
    start_container
    # Remaining args are forwarded as KEY=VAL env to install.sh (e.g.
    # INSTALL_MPD=N), used by scripts/build-baseline-amd64.sh variants.
    run_install "${BASELINE}" odio image "$@"
    assert_expected_version
    echo "=== Done ==="
    ;;

  install-root)
    mirror_start "${1:-latest}"
    start_container
    run_install "${1:-latest}"
    assert_expected_version
    echo "=== Done ==="
    ;;


  install-as-other-user)
    BASELINE="${1:-latest}"
    shift || true
    mirror_start "${BASELINE}"
    start_container
    run_install_as_other_user "${BASELINE}" "$@"
    assert_expected_version
    echo "=== Done ==="
    ;;

  test-as-other-user)
    start_container
    install_ansible
    setup_other_user bob

    echo "=== Running playbook as bob (target_user=odio, install_mode=live) ==="
    # shellcheck disable=SC2046
    docker exec -u bob $(mitogen_exec_env) "${CONTAINER_NAME}" \
      ansible-playbook -v -i inventory/localhost.yml \
        /opt/odios/ansible/playbook.yml \
        -e target_user=odio \
        -e install_mode=live \
        $(odio_version_flag) \
        -e "mpd_discplayer_gnu_email=test@example.com" \
        "$@"

    echo "=== Done ==="
    ;;

  upgrade)
    BASELINE="${1:?baseline tag required (e.g. 2026.4.0rc3)}"
    TARGET="${2:?target tag required (e.g. pr-42 or 2026.4.1rc2)}"

    mirror_start "${TARGET}"
    start_container

    echo "=== [upgrade] Installing baseline ${BASELINE} (image mode) ==="
    run_install "${BASELINE}" odio

    echo "=== [upgrade] Upgrading to ${TARGET} via odio-upgrade then odioctl (image mode) ==="
    run_odio_upgrade_fetch "${TARGET}"

    echo "=== [upgrade] Asserting state.json reflects ${TARGET} ==="
    assert_state_schema "${TARGET}"
    echo "=== Done ==="
    ;;

  upgrade-from-image-fetch|upgrade-from-image-embedded|upgrade-from-image-odioctl|upgrade-from-image-systemctl|upgrade-from-image-fetch-as-other-user|upgrade-from-image-progress|upgrade-from-image-enable-qbzd|upgrade-from-image-pipewire)
    TARGET="${1:?target tag required (e.g. pr-42 or 2026.4.1rc2)}"

    # The whole point of upgrade-from-image-* is to test the upgrade code path on
    # a pre-provisioned baseline. Falling back to a fresh Dockerfile.test build
    # would silently test an install, not an upgrade — refuse up front.
    echo "=== [${ACTION}] Verifying baseline image ${REMOTE_IMAGE} ==="
    # shellcheck disable=SC2046
    if ! docker pull $(platform_flags) "${REMOTE_IMAGE}"; then
        cat >&2 <<EOF

ERROR: baseline image ${REMOTE_IMAGE} not available.

  • If it doesn't exist yet, build and push it:
      docker login ghcr.io
      ./scripts/img-to-docker.sh <BASELINE_TAG> <ARCH>

  • If it exists but is private, authenticate:
      docker login ghcr.io

Refusing to fall back to a Dockerfile.test rebuild — that would silently
test a fresh container, not an upgrade.
EOF
        exit 1
    fi

    mirror_start "${TARGET}"
    start_container

    # Pre-odioctl units can't be pinned to TARGET: they follow odio.love/manifest.json,
    # so skip until CI's publish-manifest has promoted TARGET rather than falsely fail.
    if [[ "${ACTION}" == "upgrade-from-image-systemctl" ]] && ! baseline_has_odioctl; then
        published_latest=$(curl -fsSL https://odio.love/manifest.json | jq -r '.odios' 2>/dev/null || echo "")
        if [[ "${published_latest}" != "${TARGET}" ]]; then
            echo "=== [${ACTION}] SKIPPED — odio.love reports latest=${published_latest:-?}, target=${TARGET} (re-run after CI publish-manifest) ==="
            exit 0
        fi
    fi

    echo "=== [${ACTION}] Upgrading to ${TARGET} ==="
    case "${ACTION}" in
      upgrade-from-image-fetch)              run_odio_upgrade_fetch              "${TARGET}" ;;
      upgrade-from-image-embedded)           run_odio_upgrade_embedded           "${TARGET}" ;;
      upgrade-from-image-odioctl)            run_odioctl_upgrade                 "${TARGET}" ;;
      upgrade-from-image-systemctl)          run_odio_upgrade_systemctl          "${TARGET}" ;;
      upgrade-from-image-fetch-as-other-user) run_odio_upgrade_fetch_as_other_user "${TARGET}" ;;
      upgrade-from-image-progress)            run_odio_upgrade_progress           "${TARGET}" ;;
      upgrade-from-image-enable-qbzd)         run_enable_qbzd                     "${TARGET}" ;;
      upgrade-from-image-pipewire)            run_upgrade_pipewire                "${TARGET}" ;;
    esac

    echo "=== [${ACTION}] Asserting state.json reflects ${TARGET} ==="
    assert_state_schema "${TARGET}"
    echo "=== [${ACTION}] Asserting leftovers are gone ==="
    assert_cleanup
    echo "=== Done ==="
    ;;
esac

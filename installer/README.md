# Audio Streaming System Installer

Ansible-based "curl | bash" installer to set up a complete audio/multimedia system on Debian/Ubuntu.

## Components

### Core
- **Audio server** - PulseAudio (default) or PipeWire, with network streaming (TCP + Zeroconf, wired only). Selected with `AUDIOSERVER`; each consumer role maps it to that software's own backend name.
- **Bluetooth Audio** - Authentication agent and automatic connection
- **MPD** - Music Player Daemon with USB, CD/DVD and network support
- **Odio API** - REST control interface

### Optional
- **Shairport Sync** - AirPlay receiver
- **Spotifyd** - Spotify Connect receiver
- **Snapcast** - Multi-room audio client
- **myMPD** - Web UI for MPD (default port 8080, override with `MPD_MYMPD_HTTP_PORT`) — also exposes web radio playback
- **UPnP/DLNA** - Renderer for UPnP application control, with optional Qobuz, Tidal, and web-radio plugins (Tidal signs in from the settings page at `/ui/admin/` on odio-api; Qobuz credentials are set manually in `~/.config/upmpdcli/upmpdcli.conf`).
- **qbzd** - Qobuz Connect endpoint (experimental, off by default; signs in from the settings page or `qbzd setup`)
- **Display** - Kiosk browser on an attached screen (`odio-kiosk`, `odio-kiosk@odio.service`; experimental, off by default, amd64/arm64 only)
- **MPD DiscPlayer** - CD/USB support for MPD
- **Branding** - odio login banner (`odio-motd`, `.hushlogin`, `.profile` hook)

All components are enabled by default. Pass `INSTALL_<NAME>=N` to skip any of them — see the env-vars table below.

## Fresh install vs existing system

The installer is fully idempotent — it can be run on a fresh system or an existing one, and re-run safely at any time to update or repair the installation.

### Existing system — user recommendation

If you are installing on a system that already has a configured user, it is strongly recommended to target a **dedicated user** for odios. The playbook creates it automatically if it doesn't exist — the installer will confirm this at startup:

```
Target user [pi]: odio
✓ User 'odio' will be created.
```

If you install for an existing user, the installer warns you upfront:

```
Target user [pi]:
⚠ Installing for current user 'pi' — existing config files will be backed up before modification.
```

### Config file handling

When the installer modifies a configuration file that already exists, it **automatically creates a backup** before applying changes:

- If the file is modified: a backup is saved as `<config>.bak` (e.g. `/etc/shairport-sync.conf.bak`)
- If the file ends up identical: no backup is kept

This applies to: `/etc/bluetooth/main.conf`, `/etc/shairport-sync.conf`, `/etc/default/snapclient`, `~/.config/upmpdcli/upmpdcli.conf`, and `~/.config/mpd/mpd.conf` (modified by both the `mpd` and `mpd_discplayer` roles).

## Requirements

- OS: Debian 13, Ubuntu 26.04, or Raspberry Pi OS (Trixie)
- Architecture: ARM (armv6l, armv7l, aarch64) or x86_64
- Python 3.12+
- `python3-cryptography` (present by default on Debian/Ubuntu)
- `python3-jinja2`
- `curl`
- Sudo access (or root)
- Internet connection
- 50 MB free disk space in `/tmp`

## Installation

### Current user (with sudo)

```bash
curl -fsSL https://github.com/b0bbywan/odios/releases/latest/download/install.sh | bash
```

The installer interactively prompts for the target user and optional components.

### As root for a specific user

```bash
TARGET_USER=pi curl -fsSL https://github.com/b0bbywan/odios/releases/latest/download/install.sh | sudo bash
```

### Non-interactive (automation)

All configuration variables can be passed as environment variables — if set, prompts are skipped. Defaults are `Y` for every component, so opting *out* is the common case:

```bash
TARGET_USER=pi \
INSTALL_BLUETOOTH=N \
INSTALL_SPOTIFYD=N \
INSTALL_BRANDING=N \
curl -fsSL https://github.com/b0bbywan/odios/releases/latest/download/install.sh | bash
```

| Variable                 | Default       | Description                          |
|--------------------------|---------------|--------------------------------------|
| `TARGET_USER`            | `$USER`       | System user for the services         |
| `TARGET_HOSTNAME`        | *(unchanged)* | Hostname (optional)                  |
| `MPD_MUSIC_DIRECTORY`    | `/media/USB`  | MPD music library path               |
| `MPD_MYMPD_HTTP_PORT`    | `8080`        | myMPD HTTP listen port               |
| `MPD_CONF_PATH`          | *(detected)*  | Path to external mpd.conf (when `INSTALL_MPD=n` + `INSTALL_MPD_DISCPLAYER=y`) ⚠ experimental |
| `AUDIOSERVER`            | `pulseaudio`  | Audio server: `pulseaudio` or `pipewire` ⚠ pipewire experimental |
| `INSTALL_AUDIOSERVER`    | `Y`           | Audio server + network streaming (wired only) |
| `INSTALL_BLUETOOTH`      | `Y`           | Bluetooth A2DP sink                  |
| `INSTALL_MPD`            | `Y`           | Music Player Daemon                  |
| `INSTALL_ODIO_API`       | `Y`           | REST control API                     |
| `INSTALL_SHAIRPORT_SYNC` | `Y`           | AirPlay receiver                     |
| `INSTALL_SNAPCLIENT`     | `Y`           | Snapcast client                      |
| `INSTALL_UPMPDCLI`       | `Y`           | UPnP/DLNA renderer                   |
| `INSTALL_MYMPD`          | `Y`           | myMPD web UI (skipped if `INSTALL_MPD=N`) |
| `INSTALL_MPD_DISCPLAYER` | `Y`           | CD/DVD support                       |
| `INSTALL_SPOTIFYD`       | `Y`           | Spotify Connect                      |
| `INSTALL_QBZD`           | `N`           | qbzd Qobuz Connect endpoint (experimental; sign in from the settings page or `qbzd setup`) |
| `INSTALL_DISPLAY`        | `N`           | Kiosk browser on an attached screen (`odio-kiosk`, experimental, amd64/arm64 only) |
| `INSTALL_QOBUZ`          | `Y`           | upmpdcli Qobuz plugin (credentials: manual, see `upmpdcli.conf`) |
| `INSTALL_TIDAL`          | `Y`           | upmpdcli Tidal plugin (sign in from the settings page)       |
| `INSTALL_UPNPWEBRADIOS`  | `Y`           | upmpdcli web radio plugins (Radio Browser, Radio Paradise, …) |
| `INSTALL_BRANDING`       | `Y`           | odio login banner (`odio-motd`, `.hushlogin`) |
| `ODIOS_VERSION`          | `latest`      | Version to install (`2026.3.0`, `2026.3.0b1`, …) |

### Specific version or pre-release

Releases follow the `YYYY.M.patch` format (e.g. `2026.3.0`). Pre-releases use suffixes: `2026.3.0a1` (alpha), `2026.3.0b1` (beta), `2026.3.0rc1` (release candidate).

```bash
# Stable version
ODIOS_VERSION=2026.3.0 curl -fsSL https://github.com/b0bbywan/odios/releases/download/2026.3.0/install.sh | bash

# Beta
ODIOS_VERSION=2026.3.0b1 curl -fsSL https://github.com/b0bbywan/odios/releases/download/2026.3.0b1/install.sh | bash
```

## Upgrading

Each install ships the [odioctl](https://github.com/b0bbywan/odioctl) package (`/usr/bin/odioctl`), installed by the `upgrade` role. Upgrade-related subcommands:

- **`odioctl upgrade check`** — compares the local state against the published manifest and refreshes `/var/cache/odio/upgrades.json`. Wired to a systemd user timer (daily, random delay) so the login banner / PWA can surface the result.
- **`odioctl upgrade apply`** — re-invokes `install.sh` for the target version with the `INSTALL_*` flags derived from the saved state. No `--version` = upgrade to whatever `upgrades.json` reports as latest.
- **`odioctl upgrade verify`** — reads `state.json` and runs schema sanity checks (used in CI / for inspecting an install; exits 0 valid, 1 invalid, 2 missing).
- **`odioctl pwa-url`** — prints `https://pwa.odio.love/#/i/<ip>` using the source IP of the default route (falls back to `https://pwa.odio.love` if no IP is detectable; handy for the SSH login banner).

`odioctl` also carries `components` (opt roles and features in or out of the next upgrade; on `apply`, disabled ones first go through `disable.yml`, which stops and disables their units, runs the role's disable hook and replays `odio_api`, without uninstalling anything, and odioctl drops them from `state.json` only once it succeeds), `dac` (pick the Raspberry Pi overlay) and `web` (a plain-HTML page for all of the above, served on a local unix socket activated by `odioctl-web-proxy.socket`, and proxied by odio-api at `/ui/admin/`).

Its sudoers fragment grants passwordless root for exactly those argv to the `odioctl` group. That is deliberately not the `odio` group, which carries state.json access and also holds the installing user when it differs from `target_user`. Only `target_user` joins `odioctl`: `common` seeds it on a first install, before `loginctl enable-linger` starts the user manager, and the `upgrade` role backfills it on an existing one.

`sudo` reads the group list of the calling process, so a `systemd --user` manager that was already running when the membership was added keeps the old one. That covers every migration, and a live install targeting the user who is already logged in: `odio-upgrade.service` will fail at `sudo` until that user's next login. Image builds and installs for a freshly created `target_user` are unaffected.

```bash
odioctl upgrade apply                        # upgrade to the latest published version
odioctl upgrade apply --version 2026.5.0     # target a specific release
odioctl upgrade apply --dry-run --force      # print what would be invoked, do nothing
odioctl upgrade apply --reinstall            # re-run every role in full (repair a broken install)
odioctl upgrade apply --progress             # stream JSON progress events to odio-api
```

`apply` fetches the target release's `manifest.json` and skips roles whose installed version already matches — only the roles that actually bumped re-run. On top of that, each role that does run skips its first-install scaffolding (config-directory creation, service enablement) since the prior state already records it. What earlier releases left behind is removed by the role's `tasks/cleanup.yml`, one block per release, run only when the installed role version predates it. The amount of time saved scales with how few roles changed in the target release.

`--reinstall` bypasses both skip layers: every selected role runs, and `read_state.yml` blanks the prior-state facts so each role re-applies its full first-install scaffold; `cleanup.yml` still compares against the version really installed. Use it to repair an install whose config or services were removed out of band. It implies `--force`, so it also runs when no upgrade is reported.


`--progress` enables the `odio_progress` callback, which emits one event per step (a `begin` listing the planned roles, a `progress` event as each role starts, and an `end` with the changed count) two ways: an `ODIO_PROGRESS=<json>` line to stdout (captured by journald) and the same JSON, unprefixed, over the unix socket odio-api listens on (`$XDG_RUNTIME_DIR/odio-api/upgrade.sock`). The socket is the live channel odio-api relays to drive a progress bar; the normal Ansible output is left intact, and with no listener (a run outside odio-api) only stdout is written. Progress is auto-enabled when that socket exists (a real instance, even for a hand-run `odioctl upgrade apply`), so the systemd/sudoers paths keep `--progress` explicit only because under `sudo` the socket isn't resolvable; pass `--no-progress` to suppress it. In CI there's no odio-api, so it stays off.

`apply` refuses to target a release older than `state.odios`. If you really need to roll back, reflash from the SD image — the live install path doesn't carry the assets to step backwards safely.

### Bootstrapping from a release asset

Before odioctl, the upgrade helper was a script at `/usr/local/bin/odio-upgrade`, published as a standalone `odio_upgrade.py` asset up to 2026.7.0rc2. Installs with neither (≤ rc2) can still bootstrap from that last published copy:

```bash
curl -fsSL https://github.com/b0bbywan/odios/releases/download/2026.7.0rc2/odio_upgrade.py -o /tmp/odio-upgrade
chmod +x /tmp/odio-upgrade
/tmp/odio-upgrade                 # reconstructs state from disk, then upgrades to latest
```

The resulting upgrade installs the odioctl package and removes the old script, so this bootstrap is needed only once.

### How state is preserved

Upgrades honor the previous feature selection by reading `~/.cache/odio/state.json`:

| Field               | Meaning                                                             |
|---------------------|---------------------------------------------------------------------|
| `roles`             | Role → version of every role that was installed                     |
| `roles_excluded`    | Roles the user opted out of (kept off on upgrade)                   |
| `features`          | Opt-in sub-flags (e.g. `tidal`, `qobuz`, `upnpwebradios`)           |
| `features_excluded` | Sub-flags the user opted out of (kept off on upgrade)               |
| `release_history`   | Ordered list of every odios version installed (dedup-consecutive)   |

Only entries in `roles_excluded` / `features_excluded` map to `INSTALL_*=N`. Everything else — whether listed in `roles`/`features` or absent from both (new release, schema gap, malformed state.json) — maps to `INSTALL_*=Y`. Upgrades are pure opt-out: `install.sh`'s built-in defaults don't apply, only the explicit exclusions do.

`odioctl` transparently backfills the newer fields for installs that predate them (rc1/rc2 state, or pre-rc3 installs with no state at all), using filesystem / dpkg introspection. Run with `--dry-run` to inspect.

#### `release_history`

Ordered chronological list of every odios version that ran `write_state.yml`,
deduplicated against the immediately-previous entry. The current version is
always at `release_history[-1]` (and equals `state.odios`). The playbook
checks `/var/lib/odio/state.json` (canonical), then
`/var/cache/odio/state.json` (2026.4.2b1+), and the legacy
`~<target_user>/.cache/odio/state.json` before deciding what to do:

1. **Fresh install** (no state.json on either path) — seeded with `[<current>]`.
2. **Upgrade from a state.json predating `release_history`** — backfilled
   from the existing `odios` field, then the current version is appended:
   `[<previous>, <current>]`.
3. **Upgrade from a pre-state.json install** (very early rc's, no state.json
   anywhere) — no source to recover the prior version from, so the history
   starts at the upgrade target: `[<current>]`. The legacy version is
   irretrievably lost on this one upgrade — subsequent upgrades grow the
   history normally.

Re-running the same install (e.g. `odioctl upgrade apply --force` against the version
already installed) does *not* duplicate the entry: the dedup-consecutive rule
keeps the history a record of *version transitions*, not invocations.

### Enabling or disabling a component

Toggle a role or feature from the settings page, or from the shell:

```bash
odioctl components list                   # list the components and their state
odioctl components disable upnpwebradios  # or enable
odioctl upgrade apply                     # apply the pending change
```

A toggle only records the change in `/var/lib/odio/state.json`; `apply` performs it. Disabled components go first through `disable.yml` (units stopped and disabled, the role's disable hook, `odio_api` replayed so odio-api stops listing them); packages and config stay installed. Then `install.sh` runs for anything to install or upgrade. A re-enabled component is started again by the health-check even if its config did not change.

## Architecture

### How it works

1. `install.sh` is downloaded and executed (`curl | bash`)
2. It checks prerequisites (OS, arch, Python 3.12+, cryptography, curl, sudo, disk space, systemd)
3. It downloads the release archive from GitHub into `/tmp` and checks it against the release's `SHA256SUMS` (releases without one only get a warning)
4. It runs **vendored** ansible-core from the archive (no Ansible installation required)
5. The playbook configures the system and starts the services, then health-checks them (expected services found inactive are started; a failed start fails the run)
6. `state.json` is written only once the health-check passes, so a failed upgrade stays pending
7. Temporary files are cleaned up

### Release archive

The archive (`odio-{version}.tar.gz`) contains:

```
ansible/        — playbooks and roles
vendor/         — vendored ansible-core (pure Python, no native extensions)
licenses/       — licenses (GPLv3 ansible-core, BSD-2 odios)
VERSION
```

`python3-cryptography` is the only native dependency not included — it is provided by the system.

### Project structure

```
installer/
├── install.sh                   # curl|bash entry point (published as-is)
└── ansible/
    ├── playbook.yml             # Main playbook
    ├── disable.yml              # Stops disabled components, run by odioctl before install.sh
    ├── inventory/localhost.yml
    ├── group_vars/all.yml       # Default variables
    ├── tasks/
    │   ├── backup_conf_before.yml      # Shared: snapshot config before changes
    │   ├── backup_conf_after.yml       # Shared: promote/discard backup after changes
    │   ├── systemd_enable_user.yml     # Shared: enable a user service (live + image_build)
    │   ├── systemd_unmask_user.yml     # Shared: unmask a user service
    │   ├── audioserver_takeover.yml    # Shared: unmask the selected audioserver, mask the other
    │   ├── systemd_disable_system.yml  # Shared: disable + stop a system service
    │   └── systemd_enable_system.yml   # Shared: enable + start a system service
    └── roles/
        ├── common/              # System prerequisites + linger
        ├── upgrade/             # odioctl package + its systemd user timer / web socket
        ├── branding/            # odio-motd login banner (optional)
        ├── disable/             # Stops a disabled role/feature's units and runs its disable hook
        ├── pulseaudio/          # PulseAudio + network streaming (AUDIOSERVER=pulseaudio, default)
        ├── pipewire/            # PipeWire + pipewire-pulse (AUDIOSERVER=pipewire, experimental)
        ├── bluetooth/           # Bluetooth audio (A2DP)
        ├── mpd/                 # Music Player Daemon (incl. myMPD web UI sub-feature)
        ├── odio_api/            # REST control API
        ├── display/             # odio-kiosk on an attached screen (optional, experimental)
        ├── shairport_sync/      # AirPlay (optional)
        ├── snapclient/          # Snapcast (optional)
        ├── upmpdcli/            # UPnP/DLNA (optional)
        ├── mpd_discplayer/      # CD/DVD player (optional)
        │   └── tasks/
        │       └── validate_external_mpd.yml  # Fail-fast validation for external MPD
        └── spotifyd/            # Spotify Connect (optional)
```

## Using mpd_discplayer with an existing MPD ⚠ experimental

By default, `mpd_discplayer` is designed to work alongside MPD managed by odios. It is also possible to install it against a pre-existing MPD installation (`INSTALL_MPD=n` + `INSTALL_MPD_DISCPLAYER=y`), but this mode is **experimental**.

In this case the installer will:
1. Auto-detect your `mpd.conf` (`~/.config/mpd/mpd.conf` then `/etc/mpd.conf`), or use `MPD_CONF_PATH` if provided
2. Extract `music_directory` from it to configure `mpd-discplayer`
3. Append the required blocks (`cdio_paranoia`, `playlist_plugin`, `neighbors`) to your existing config — your original file is backed up as `mpd.conf.bak` beforehand

**Requirements for external MPD:**
- Must use the `database { plugin "simple" }` block format — legacy `db_file` directive is not supported and will cause a fail-fast error with a migration guide

This mode has not been extensively tested across MPD configurations. Feedback welcome.

## Testing

### Python checks (unit tests + lint)

Fast, no container needed. CI runs the same commands in `.github/workflows/checks.yml`.

```bash
python3 -m unittest discover tests   # unit tests for the odio_progress callback
ruff check                           # lint (config: pyproject.toml)
mypy                                 # type-check (config: pyproject.toml)
```

### Run the playbook directly

```bash
./tests/test.sh               # run playbook (ansible installed via pip) in the branch's GHCR image, built locally when there is none
./tests/test.sh rerun         # re-run playbook without restarting the container
./tests/test.sh test-disable  # run playbook, then disable.yml as odioctl does, assert they are stopped
./tests/test.sh rerun-disable # re-run disable.yml (idempotence)
./tests/test.sh shell         # shell into the container
./tests/test.sh clean         # remove the container
./tests/test.sh --build       # force local image build instead of pulling from GHCR
```

### Full curl|bash installer test

Tests `install.sh` from a GitHub release inside a systemd container:

```bash
# As user odio (sudo) — standard user case
./tests/test.sh install 2026.3.0

# As root with TARGET_USER=odio — system installation case
./tests/test.sh install-root 2026.3.0

# As bob (NOPASSWD sudoer) with TARGET_USER=odio — second-admin case
./tests/test.sh install-as-other-user 2026.3.0

# Against the latest stable release
./tests/test.sh install latest
```

The `--build` flag works with all actions:

```bash
./tests/test.sh --build install latest
```

To test this checkout instead of a published release, build its release assets and serve them through the local release mirror (`tests/mirror/`). With `ODIOS_MIRROR_DIR` set, the test container resolves `github.com` to the mirror, which answers for the given tag and relays everything else to GitHub. `install.sh` runs unchanged. A `pr-*` tag expects the archive to be named `odio-dev.tar.gz`:

```bash
./scripts/build-release-archive.sh --name odio-dev.tar.gz --output output
ODIOS_MIRROR_DIR=output ./tests/test.sh --build install pr-0
```

This is what CI does on pull requests: no release is published for a PR.

### Service verification

```bash
systemctl --user status pulseaudio mpd   # AUDIOSERVER=pipewire: pipewire pipewire-pulse wireplumber mpd

pactl list modules | grep -E "tcp|zeroconf"

mpc status
```

### Upgrade testing (local)

Install one version in a fresh container, then upgrade it to another. First arg = the version to start from (acts as the existing odios install), second arg = the version to upgrade to:

```bash
# install 2026.4.2b1, then upgrade it to this checkout (assets built as above)
ODIOS_MIRROR_DIR=output ./tests/test.sh upgrade 2026.4.2b1 pr-0
```

### Upgrade testing (CI)

The `test-upgrade` job in `integration-tests.yml` validates that an existing odios install can be upgraded to the PR's version, served by the release mirror. To match the real-world semantic (an odios system is already running on a Pi when the user upgrades), the test uses **pre-provisioned baseline Docker images** rather than a fresh install of the baseline.

The matrix exercises four paths against several baseline tags:

- **`upgrade-from-image-fetch`** — curls the last published `odio_upgrade.py` (2026.7.0rc2), applies the target with it, then re-applies through the odioctl that upgrade installed (the real migration off the `/usr/local/bin` script).
- **`upgrade-from-image-embedded`** — runs the baseline's own `/usr/local/bin/odio-upgrade` (validates the in-place helper on pre-odioctl baselines).
- **`upgrade-from-image-odioctl`**: runs the baseline's own `/usr/bin/odioctl upgrade apply` (odioctl baselines, 2026.9.0b1 onward).
- **`upgrade-from-image-systemctl`**: `systemctl --user start odio-upgrade.service` (real-release path). On odioctl baselines the target is pinned with `ODIOCTL_ODIOS_VERSION` in `/etc/default/odioctl`; older baselines follow `odio.love/manifest.json` and skip until it names the target.
- **`upgrade-from-image-enable-qbzd`**: upgrades to the target with the baseline's odioctl, then `odioctl components enable qbzd`, `upgrade check` and `upgrade apply`. Asserts that `qbzd.service` lands in odio-api's `config.yaml`: the apply that installs a component must also re-run `odio_api`, even when every role is already at the target.
- **`upgrade-from-image-pipewire`**: upgrades a PipeWire baseline with its own odioctl. Asserts that the `pipewire-pulse.conf` odios used to deploy is gone.
- **`upgrade-from-image-fetch-as-other-user`** — same as `fetch`, but invoked by a non-`target_user` sudoer (member of `users` + `odio`). Validates that the group permissions on `/var/lib/odio/state.json` actually let a second admin trigger the upgrade.

Baseline tags + runners are listed inline in that job's matrix (no repo variable). Each entry consumes `ghcr.io/b0bbywan/odios/test-baseline:<TAG>-<arch>`.

**arm64 baselines** (built from the published SD image):

```bash
# Requires: docker, sudo, xz-utils, util-linux, jq
docker login ghcr.io -u <your-github-user>     # needs a PAT with write:packages

./scripts/img-to-docker.sh 2026.4.2b1 arm64
```

The script downloads the SD image directly from the matching release, mounts its rootfs partition, tars it, and `docker import`s it with a systemd entrypoint matching `Dockerfile.test` — tagged as `ghcr.io/<repo>/test-baseline:<TAG>-<ARCH>`. Approach inspired by [vascoguita/raspios-docker](https://github.com/vascoguita/raspios-docker).

**amd64 baselines** (no SD image source — layered onto `Dockerfile.test`):

```bash
docker login ghcr.io -u <your-github-user>

./scripts/build-baseline-amd64.sh 2026.4.2b1

# variant without mpd / mpd-discplayer / upmpdcli — pushed as
# test-baseline:<TAG>-amd64-no-mpd-stack (used by the matrix to exercise
# smart-upgrade against a state.roles that legitimately omits those):
./scripts/build-baseline-amd64.sh --no-mpd-stack 2026.4.2b1

# variant with AUDIOSERVER=pipewire (pr-121, then 2026.12.0rc1 onward), pushed as
# test-baseline:<TAG>-amd64-pipewire:
./scripts/build-baseline-amd64.sh --pipewire pr-121
```

Runs `install.sh` in image mode inside a clean test container, then `docker commit` + push as `test-baseline:<TAG>-amd64[-<variant>]`. Used by the native amd64 entries in the matrix (the only path that needs a real systemd-logind quickly enough — qemu-arm64 emulation is too slow for that handshake).

Both arches are also available in Actions → "Build test-baseline image" → **Run workflow** (pick `arch` and, for amd64, `variant`).

## Troubleshooting

### `python3-cryptography` not found

```bash
sudo apt install python3-cryptography
```

### Services not starting

```bash
journalctl --user-unit pulseaudio --user-unit mpd -f

systemctl --user restart pulseaudio mpd
```

### "XDG_RUNTIME_DIR not set" error

```bash
loginctl show-user $USER | grep Linger
sudo loginctl enable-linger $USER
```

### MPD cannot find the music directory

When MPD is managed by odios (`INSTALL_MPD=y`), the music directory defaults to `/media/USB`. Override it with:

```bash
MPD_MUSIC_DIRECTORY=/mnt/music curl -fsSL ... | bash
```

When using an external MPD (`INSTALL_MPD=n` + `INSTALL_MPD_DISCPLAYER=y`), the path is auto-detected from your existing `mpd.conf` — no override needed.

To verify the directory exists with correct permissions:

```bash
ls -la /media/USB
# Should be: drwxrwxr-x user audio
```

## References

- [Ansible](https://docs.ansible.com/)
- [go-odio-api](https://github.com/b0bbywan/go-odio-api)
- [go-mpd-discplayer](https://github.com/b0bbywan/go-mpd-discplayer)
- [PulseAudio](https://www.freedesktop.org/wiki/Software/PulseAudio/)
- [PipeWire](https://pipewire.org/)
- [MPD — Music Player Daemon](https://www.musicpd.org/doc/)
- [Shairport Sync](https://github.com/mikebrady/shairport-sync)
- [Snapcast](https://github.com/badaix/snapcast)
- [upmpdcli](https://www.lesbonscomptes.com/upmpdcli/)
- [Spotifyd](https://github.com/Spotifyd/spotifyd)
- [Project Repository](https://github.com/b0bbywan/odios)

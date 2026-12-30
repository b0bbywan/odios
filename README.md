  <p align="center">
    <a href="https://odio.love">
      <img src="https://odio.love/logo.png" alt="odio" width="160" /> 
    </a>   
  </p>
  <h1 align="center">odios</h1>
  <p align="center"><em>Turns a Raspberry Pi, Debian 13 or Ubuntu 26.04 machine into a multi-source audio streamer.</em></p>
  <p align="center">
    <a href="https://github.com/b0bbywan/odios/releases"><img src="https://img.shields.io/github/v/release/b0bbywan/odios?include_prereleases" alt="Release" /></a>
    <a href="https://github.com/b0bbywan/odios/blob/main/LICENSE"><img src="https://img.shields.io/github/license/b0bbywan/odios" alt="License" /></a>   
    <a href="https://github.com/b0bbywan/odios/actions/workflows/checks.yml"><img src="https://github.com/b0bbywan/odios/actions/workflows/checks.yml/badge.svg" alt="Checks" /></a>
    <a href="https://github.com/sponsors/b0bbywan"><img src="https://img.shields.io/github/sponsors/b0bbywan?label=Sponsor&logo=GitHub" alt="GitHub Sponsors" /></a>
    <!-- ALL-CONTRIBUTORS-BADGE:START - Do not remove or modify this section -->
    <a href="#contributors-"><img src="https://img.shields.io/badge/all_contributors-33-orange.svg?style=flat-square" alt="All Contributors" /></a>
    <!-- ALL-CONTRIBUTORS-BADGE:END -->
  </p>
  <p align="center">
    <a href="https://docs.odio.love/guides/bluetooth/"><img src="https://img.shields.io/badge/Bluetooth-0082FC?logo=bluetooth&logoColor=white" alt="Bluetooth" /></a>
    <a href="https://docs.odio.love/guides/airplay/"><img src="https://img.shields.io/badge/AirPlay-000000?logo=apple&logoColor=white" alt="AirPlay" /></a>
    <a href="https://docs.odio.love/guides/spotify/"><img src="https://img.shields.io/badge/Spotify%20Connect-1DB954?logo=spotify&logoColor=white" alt="Spotify Connect" /></a>
    <a href="https://docs.odio.love/guides/dlna/"><img src="https://img.shields.io/badge/UPnP%20%2F%20DLNA-447799" alt="UPnP / DLNA" /></a>
    <a href="https://docs.odio.love/guides/mpd/"><img src="https://img.shields.io/badge/MPD-F18D00" alt="MPD" /></a>
    <a href="https://docs.odio.love/guides/snapcast/"><img src="https://img.shields.io/badge/Multi--room-5B21B6" alt="Multi-room" /></a>
    <a href="https://docs.odio.love/guides/tidal-qobuz/"><img src="https://img.shields.io/badge/Tidal%20%26%20Qobuz-000000" alt="Tidal &amp; Qobuz" /></a>
    <a href="https://docs.odio.love/guides/network-audio/"><img src="https://img.shields.io/badge/PulseAudio%20TCP-0055AA" alt="PulseAudio TCP" /></a>   
  </p>
  <p align="center">
    Part of the <a href="https://odio.love">odio</a> project — <a href="https://docs.odio.love/">Full documentation</a>.
  </p>
  <p align="center">                          
    <a href="https://www.debian.org/"><img src="https://img.shields.io/badge/Debian-A81D33?logo=debian&logoColor=white" alt="Debian" /></a>  
    <a href="https://go.dev/"><img src="https://img.shields.io/badge/Go-00ADD8?logo=go&logoColor=white" alt="Go" /></a>
    <a href="https://htmx.org/"><img src="https://img.shields.io/badge/htmx-3366CC?logo=htmx&logoColor=white" alt="htmx" /></a>
    <a href="https://tailwindcss.com/"><img src="https://img.shields.io/badge/Tailwind%20CSS-06B6D4?logo=tailwindcss&logoColor=white" alt="Tailwind CSS" /></a>
    <a href="https://www.python.org/"><img src="https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white" alt="Python" /></a>
    <a href="https://www.ansible.com/"><img src="https://img.shields.io/badge/Ansible-EE0000?logo=ansible&logoColor=white" alt="Ansible" /></a>
    <a href="https://www.gnu.org/software/bash/"><img src="https://img.shields.io/badge/Bash-4EAA25?logo=gnubash&logoColor=white" alt="Bash" /></a>
    <a href="https://github.com/features/actions"><img src="https://img.shields.io/badge/GitHub%20Actions-2088FF?logo=githubactions&logoColor=white" alt="GitHub Actions" /></a>
    <a href="https://svelte.dev/"><img src="https://img.shields.io/badge/Svelte-FF3E00?logo=svelte&logoColor=white" alt="Svelte" /></a>
    <a href="https://astro.build/"><img src="https://img.shields.io/badge/Astro-BC52EE?logo=astro&logoColor=white" alt="Astro" /></a>
    <a href="https://starlight.astro.build/"><img src="https://img.shields.io/badge/Starlight-7C3AED" alt="Starlight" /></a>
  </p> 

# Open-source audiophile distribution for Debian 13, Ubuntu 26.04 and Raspberry Pi with native Home Assistant integration.

odios turns a €35 Raspberry Pi into what commercial streamers sell for €300–500: Bluetooth A2DP (in & out), AirPlay, Spotify Connect, Qobuz Connect, Snapcast multi-room, UPnP/DLNA, CD playback with metadata — all in one box, controlled from a web app or a physical remote, and managed from a settings page, no SSH, account or subscription required. Other PCs running PulseAudio or PipeWire can also stream directly to it over the network, making it a true whole-home audio sink.

Built on modern foundations: everything runs as unprivileged systemd user services (no root daemons), orchestrated through a unified REST API written in Go. Battle-tested on a Raspberry Pi B+ (armv6l) for over 6 years without reinstall.

Full Home Assistant integration included — odios nodes appear as native media players in your HA dashboard.

[![Home Assistant integration](https://my.home-assistant.io/badges/hacs_repository.svg)](https://my.home-assistant.io/redirect/hacs_repository/?owner=b0bbywan&repository=odio-ha&category=integration)

## Architecture

```
┌─────────────────────────────────────────────────────┐
│                odio-pwa (remote)                    │  ← manage multiple nodes from any device
└────────────────────────┬────────────────────────────┘
                         │ HTTP
┌────────────────────────▼────────────────────────────┐
│                    go-odio-api                      │  ← unified REST API + embedded UI
│ systemd · PulseAudio · MPRIS · Bluetooth · remotes  │
│                                                     │
└──────┬──────────┬──────────┬──────────┬─────────────┘
       │          │          │          │
   PulseAudio  MPD       Shairport  Snapcast
   (network)             Sync       client
   Bluetooth   MPD       (AirPlay)  upmpdcli
   (A2DP)      Disc      Spotifyd   (UPnP/DLNA)
               Player    qbzd
                         (Qobuz Connect)

┌─────────────────────────────────────────────────────┐
│       odioctl (settings, via odio-api /ui/admin/)   │  ← upgrades, components, DAC, sign-ins
└─────────────────────────────────────────────────────┘
```

Most services run as **systemd user services** — no root daemons, full per-user isolation.

## Components

| Component | Role | Session |
|-----------|------|---------|
| [go-odio-api](https://github.com/b0bbywan/go-odio-api) | REST API + embedded UI, bridges systemd / PulseAudio / MPRIS (incl. TrackList queue) / D-Bus / Bluetooth Speaker, reads physical remotes (infrared, HDMI-CEC, GPIO buttons), serves the web apps of local services under `/apps/`, toggles mono output and the network sink | user |
| [odioctl](https://github.com/b0bbywan/odioctl) | Settings page (proxied by odio-api at `/ui/admin/`) and CLI: upgrades, optional components, DAC overlay, Tidal / Qobuz Connect sign-in, reboot | user |
| [odio-kiosk](https://github.com/b0bbywan/odio-framebuffer-ui) | Web dashboard on an attached screen (QtWebEngine 6), optional, off by default, experimental, amd64/arm64 only | user |
| [go-mpd-discplayer](https://github.com/b0bbywan/go-mpd-discplayer) | Automatic CD/USB playback with metadata via MPD, with a web UI (`:8018/apps/discplayer/`) to control playback, eject, play a stream URL, search web radios on Radio Browser and save them | user |
| [PulseAudio](https://www.freedesktop.org/wiki/Software/PulseAudio) *(or [PipeWire](https://pipewire.org/), `AUDIOSERVER=pipewire`, experimental)* | Central audio server, routes all sources to the DAC output — other PCs running PulseAudio or PipeWire can stream to it over the network via TCP/Zeroconf (wired connections only). The network sink is run by odio-api; with PulseAudio it only accepts loopback and private subnets | user |
| [MPD](https://www.musicpd.org/) | Music Player Daemon (network, CD/USB) | user |
| [mpd2mpris](https://github.com/b0bbywan/mpd2mpris) | MPRIS bridge for MPD with CUE and remote cover art support | user |
| [myMPD](https://github.com/jcorporation/myMPD) | Web UI for MPD, served by odio-api at `:8018/apps/mympd/` | user |
| Shairport Sync | AirPlay receiver | user |
| [Spotifyd](https://github.com/Spotifyd/spotifyd) | Spotify Connect receiver | user |
| [qbzd](https://github.com/vicrodh/qbz) | Qobuz Connect endpoint — optional, off by default, experimental | user |
| [Snapcast](https://github.com/snapcast/snapcast) | Multi-room audio client | user |
| [Snapclientmpris](https://github.com/b0bbywan/snapclientmpris) | MPRIS bridge for snapclient | user |
| [upmpdcli](https://www.lesbonscomptes.com/upmpdcli/) | UPnP/DLNA renderer, with Qobuz, Tidal and web-radio plugins | user |
| [Bluetooth](https://bluez.github.io/) | A2DP sink with automatic pairing, plus audio output to Bluetooth speakers/headphones, aptX and aptX HD with PulseAudio | system |

## Installation

### Raspberry Pi (pre-built image)

The fastest way to get started on a Raspberry Pi: flash a pre-built image with Raspberry Pi Imager.

1. Open [Raspberry Pi Imager](https://www.raspberrypi.com/software/)
2. Go to **Options app** > **Content Repository** > **Use custom URL**
3. Enter:
   ```
   https://github.com/b0bbywan/odios/releases/latest/download/odio.rpi-imager-manifest
   ```
4. Select your image, configure hostname/SSH/WiFi/user, and flash

See [image-builder/README.md](image-builder/README.md) for details and manual flashing options.

### Existing system (installer)

Requires Debian 13, Ubuntu 26.04 or Raspberry Pi OS (Trixie), with Python 3.12+. Older Debian and Ubuntu releases are not supported.

```bash
curl -fsSL https://github.com/b0bbywan/odios/releases/latest/download/install.sh | bash
```

The installer works on both fresh and existing systems (idempotent, safe to re-run). It prompts for a target user — if the user doesn't exist it is created automatically. Installing for an existing user is supported: config files are backed up before any modification. Optional components such as Qobuz Connect are offered as prompts, and can still be added or dropped later from the [settings page](#settings-page).

See [installer/README.md](installer/README.md) for full installation options, environment variables, and testing.

### Verifying downloads

Each release publishes a `SHA256SUMS` covering the installer archive, `install.sh` and `manifest.json`. `install.sh` checks the archive against it on its own. To check a file you downloaded yourself, from the same directory:

```bash
curl -fsSLO https://github.com/b0bbywan/odios/releases/download/<version>/SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS
```

Images are covered by `odio.rpi-imager-manifest`: Raspberry Pi Imager checks each image against its `image_download_sha256`. For an image downloaded by hand, compare `sha256sum odio-<version>-<arch>.img.xz` with that value.

These checksums come from the same GitHub release as the files: they catch a corrupt download, not a tampered release. For that, every asset (archive, `install.sh`, `manifest.json`, images and Imager manifests) carries a build provenance attestation, signed through Sigstore by the release workflow. Verifying it with the [GitHub CLI](https://cli.github.com/) proves the file was built by `release.yml` in this repository, from that tag:

```bash
gh attestation verify odio-<version>.tar.gz \
  --repo b0bbywan/odios \
  --signer-workflow b0bbywan/odios/.github/workflows/release.yml \
  --source-ref refs/tags/<version>
```

To check `install.sh` before running it, download it, verify it the same way, then run `bash install.sh`.

## Settings page

Every odio node serves a settings page at `http://<odio-host>:8018/ui/admin/`, also linked from the odio dashboard header. No SSH, no config file to edit:

- **Upgrades** — shows when a new release is available and applies it, then reports when it is done
- **Components** — add or drop services on a node already in use (e.g. Qobuz Connect); new optional services ship this way. Dropping one stops its services, its packages and config are kept
- **Tidal & Qobuz Connect sign-in** — the page hands you the sign-in link, you open it, and the service is connected
- **DAC** — pick the sound card overlay on a Raspberry Pi (Audio HAT section), **Reset** gives the Pi's own audio back
- **Reboot** the node

The page updates itself as things happen, no reload. It is served by `odioctl web` on a local unix socket, proxied by odio-api, and socket-activated so it only starts on the first connection.

## Remote control

On headless and image installs, odio reads infrared receivers, GPIO buttons and HDMI-CEC adapters (your TV remote) out of the box. Media keys drive play/pause, next/previous, volume and mute on the active player, with no client involved. Bluetooth and USB remotes are opt-in, named in `input.devices` in the odio-api config. Handled devices are grabbed, so their keys reach odio only. A key can also be bound to an `event` action, published by odio-api for your own automations. The dashboard footer shows the remotes being read. See [Remote controls](https://docs.odio.love/control/remote/).

## Upgrading

Each install ships [odioctl](https://github.com/b0bbywan/odioctl), the tool behind the settings page. Upgrades show up in the settings page, the odio web UI and Home Assistant, and apply from there. `odioctl upgrade check` runs daily via a systemd user timer and refreshes `/var/cache/odio/upgrades.json`; `odioctl upgrade apply` performs the upgrade.

```bash
odioctl upgrade apply                     # upgrade to the latest reported version
odioctl upgrade apply --version <version> # target a specific version
odioctl upgrade apply --reinstall         # re-run every role in full (repair a broken install)
odioctl upgrade apply --progress          # emit structured progress events for odio-api
```

`odioctl` reads `/var/lib/odio/state.json` (or rebuilds from dpkg as a last resort) to preserve the feature selection and role opt-outs across upgrades. Run `odioctl upgrade apply --dry-run --force` to see what would be invoked without running it. Use `--reinstall` to force every role through a full first-install pass (bypassing the smart-upgrade skips) when an install needs repairing. Use `--progress` to emit structured `ODIO_PROGRESS` JSON lines (one per role and phase) to stdout for odio-api to display, without altering the normal output.

`odioctl components` and `odioctl dac` do from the shell what the settings page does for components and the DAC overlay.

Upgrading from 2026.7.0rc2 or earlier: the command on those nodes is still `odio-upgrade apply`; once 2026.9.0b1 is applied it becomes `odioctl upgrade apply`.

## Recommended clients

| Client | Protocol | Platform |
|--------|----------|----------|
| [odio-pwa](https://odio-pwa.vercel.app/) | odio REST API | Any (browser) |
| [MALP](https://gitlab.com/gateship-one/malp) | MPD | Android |
| [BubbleUPnP](https://bubblesoft.org/bubbleupnp/) | UPnP/DLNA | Android / iOS |


## odio vs Volumio

|  | **odio** | **Volumio** |
|---|---|---|
| **License** | 100% open source | Partially closed source |
| **Price** | Free | Freemium — Premium at €60/year |
| **Account required** | No | Yes |
| **Cloud dependency** | None | Yes (account, Premium, plugins) |
| **Minimum hardware** | **Raspberry Pi B** (armv6l, 2012) | Raspberry Pi 3 |
| **Music library management** | ✅ Via myMPD (web UI) | ✅ Built-in library browser |
| **Bluetooth A2DP** | ✅ Included | 💰 Premium only |
| **Bluetooth output (speakers/headphones)** | ✅ Included | ⚠️ Community plugin only |
| **AirPlay** | ✅ Included | ✅ Free plugin |
| **Spotify Connect** | ✅ Included | ✅ Free plugin |
| **Qobuz** | ✅ Included (via upmpdcli), plus optional Qobuz Connect (qbzd, experimental) | 💰 Premium only |
| **Tidal / Tidal Connect** | ✅ Included (via upmpdcli) | 💰 Premium only |
| **UPnP/DLNA** | ✅ Included | ✅ Included |
| **Web radios** | ✅ Included: CD & USB player and upmpdcli (Radio Browser), myMPD (WebradioDB) | ✅ Included |
| **Multi-room** | ✅ Included (Snapcast) | 💰 Premium only |
| **CD playback** | ✅ Included with metadata | 💰 Premium only |
| **Network audio sink** | ✅ PulseAudio/PipeWire TCP (wired) | ❌ Not supported |
| **Physical remote** | ✅ Included (infrared, HDMI-CEC, GPIO buttons; Bluetooth/USB opt-in) | ⚠️ Plugins only (IR, GPIO buttons) |
| **Home Assistant** | Native integration | Unofficial community plugin |
| **Voice assistant / AI** | Via Home Assistant | 💰 CORRD (Premium) |
| **Embedded UI** | Lightweight HTMX/Tailwind | Node.js/React |
| **Multi-node remote** | Svelte PWA (install from browser, no store) | Native mobile app (iOS/Android) |
| **Architecture** | User session, PulseAudio/PipeWire, Golang | System session, ALSA, Node.js |
| **System philosophy** | Linux-native modular stack | Appliance-style distribution |
| **Debian base** | Trixie (stable) | Bookworm (oldstable) |
| **Installation** | Image flash (Pi) or `curl \| bash` (Debian 13, Ubuntu 26.04) | Image flash |
| **Upgrade** | One click from the settings page / HA, `odioctl upgrade`, or reflash | OTA updates / Reflash between major versions |

## Related projects

- [go-odio-api](https://github.com/b0bbywan/go-odio-api) — REST API and embedded UI
- [odioctl](https://github.com/b0bbywan/odioctl) — Settings page and CLI for upgrades, components, DAC and streaming sign-ins
- [odio-framebuffer-ui](https://github.com/b0bbywan/odio-framebuffer-ui) — `odio-kiosk`, QtWebEngine 6 kiosk showing the web dashboard on a screen attached to the node
- [odio-ha](https://github.com/b0bbywan/odio-ha) — Full Home Assistant integration: odios nodes appear as native HA media players and can be mapped to official integrations to inherit their full capabilities
- [odio-pwa](https://github.com/b0bbywan/odio-pwa) — Progressive Web App to control multiple odios nodes ([live](https://odio-pwa.vercel.app/))
- [go-mpd-discplayer](https://github.com/b0bbywan/go-mpd-discplayer) — CD/USB and web radio player daemon with a web UI
- [mpd2mpris](https://github.com/b0bbywan/mpd2mpris) — MPRIS bridge for MPD with CUE and remote cover art support
- [Snapclientmpris](https://github.com/b0bbywan/snapclientmpris) — MPRIS bridge for snapclient

## Building the installer archive

`install.sh` and the image builder download `odio-<version>.tar.gz` from the GitHub release: the playbooks, a vendored pure-Python ansible-core, the licenses, a `VERSION` stamp and the release's `manifest.json`. CI builds it with the same script you can run locally:

```bash
./scripts/build-release-archive.sh                    # output/odio-<git describe>.tar.gz + output/manifest.json
./scripts/build-release-archive.sh 2026.10.0b1        # stamp a given version
./scripts/build-release-archive.sh --name odio-dev.tar.gz --output dist
```

Needs [uv](https://docs.astral.sh/uv/) and network access to PyPI. The vendored ansible-core and its dependencies are the `vendor` group of `pyproject.toml`, pinned by hash in `uv.lock` (bump with `uv lock --upgrade-package ansible-core`). `GNU_EMAIL`, when set, goes into `group_vars/all/secrets.yml` for MPD DiscPlayer.

The build is reproducible: the same commit, version and secrets give the same archive, byte for byte.

## License

This project is licensed under the BSD 2-Clause License — see [LICENSE](LICENSE).

The installer distribution (`odio-*.tar.gz`) includes [ansible-core](https://github.com/ansible/ansible), which is licensed under the GNU General Public License v3.0. A copy of that license is included in the archive under `licenses/ANSIBLE-LICENSE-GPLv3`.

The odios playbooks and scripts are independent works that invoke ansible-core as an external tool and are not subject to the GPL.

## Contributors ✨

Thanks goes to these wonderful people ([emoji key](https://allcontributors.org/docs/en/emoji-key)):

<!-- ALL-CONTRIBUTORS-LIST:START - Do not remove or modify this section -->
<!-- prettier-ignore-start -->
<!-- markdownlint-disable -->
<table>
  <tbody>
    <tr>
      <td align="center" valign="top" width="14.28%"><a href="https://odio.love"><img src="https://avatars.githubusercontent.com/u/9570397?v=4?s=100" width="100px;" alt="b0bbywan"/><br /><sub><b>b0bbywan</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/issues?q=author%3Ab0bbywan" title="Bug reports">🐛</a> <a href="https://mathieu-requillart.medium.com/" title="Blogposts">📝</a> <a href="https://github.com/search?q=author%3Ab0bbywan+user%3Ab0bbywan&type=commits" title="Code">💻</a> <a href="https://mathieu-requillart.medium.com/" title="Content">🖋</a> <a href="https://github.com/search?q=repo%3Ab0bbywan%2Fgo-odio-api+test&type=commits" title="Data">🔣</a> <a href="https://docs.odio.love/" title="Documentation">📖</a> <a href="https://github.com/search?q=repo%3Ab0bbywan%2Fgo-odio-api+ui&type=commits" title="Design">🎨</a> <a href="https://docs.odio.love/operations/extensions/" title="Examples">💡</a> <a href="https://github.com/b0bbywan/odios/discussions" title="Ideas, Planning, & Feedback">🤔</a> <a href="https://docs.odio.love/community/ci-cd/" title="Infrastructure (Hosting, Build-Tools, etc)">🚇</a> <a href="https://github.com/b0bbywan/odios/releases" title="Maintenance">🚧</a> <a href="https://github.com/b0bbywan/odios/discussions" title="Mentoring">🧑‍🏫</a> <a href="https://apt.odio.love/" title="Packaging/porting to new platform">📦</a> <a href="https://github.com/b0bbywan/odios/releases" title="Project Management">📆</a> <a href="https://odio.love" title="Promotion">📣</a> <a href="https://github.com/b0bbywan/odios/discussions" title="Answering Questions">💬</a> <a href="https://mathieu-requillart.medium.com/" title="Research">🔬</a> <a href="https://github.com/b0bbywan/odios/pulls?q=is%3Apr+reviewed-by%3Ab0bbywan" title="Reviewed Pull Requests">👀</a> <a href="https://github.com/search?q=user%3Ab0bbywan+security&type=commits" title="Security">🛡️</a> <a href="https://github.com/b0bbywan/pyodio" title="Tools">🔧</a> <a href="https://github.com/b0bbywan/odios/tree/main/.github/workflows" title="Tests">⚠️</a> <a href="https://docs.odio.love/guides/use-cases/" title="Tutorials">✅</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/pbattino"><img src="https://avatars.githubusercontent.com/u/13657236?v=4?s=100" width="100px;" alt="Paolo Battino"/><br /><sub><b>Paolo Battino</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/issues?q=author%3Apbattino" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/odio-docs/commits?author=pbattino" title="Documentation">📖</a> <a href="https://github.com/b0bbywan/odios/discussions?discussions_q=author%3Apbattino" title="Examples">💡</a> <a href="https://github.com/b0bbywan/odios/discussions?discussions_q=author%3Apbattino" title="Ideas, Planning, & Feedback">🤔</a> <a href="https://docs.odio.love/guides/webradios/" title="Research">🔬</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/sm0kingm4n"><img src="https://avatars.githubusercontent.com/u/17809362?v=4?s=100" width="100px;" alt="Frankie Bigslave"/><br /><sub><b>Frankie Bigslave</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/issues/38" title="Ideas, Planning, & Feedback">🤔</a> <a href="https://github.com/b0bbywan/odios/issues/38" title="Research">🔬</a> <a href="https://docs.odio.love/operations/extensions/#example-squeezelite-with-lms" title="Tutorials">✅</a></td>
      <td align="center" valign="top" width="14.28%"><a href="http://kollnig.net"><img src="https://avatars.githubusercontent.com/u/5175206?v=4?s=100" width="100px;" alt="Konrad Kollnig"/><br /><sub><b>Konrad Kollnig</b></sub></a><br /><a href="https://github.com/search?q=author%3Akasnder+user%3Ab0bbywan+is%3Aissue&type=issues" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/go-odio-api/pull/136" title="Code">💻</a> <a href="https://github.com/sponsors/b0bbywan" title="Financial Support">💵</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/matsvitt"><img src="https://avatars.githubusercontent.com/u/872892?v=4?s=100" width="100px;" alt="Matthias Vitt"/><br /><sub><b>Matthias Vitt</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/issues?q=author%3Amatsvitt" title="Bug reports">🐛</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/andrum993"><img src="https://avatars.githubusercontent.com/u/137400510?v=4?s=100" width="100px;" alt="andrum993"/><br /><sub><b>andrum993</b></sub></a><br /><a href="https://github.com/b0bbywan/go-odio-api/issues/115" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/go-odio-api/issues/114" title="Ideas, Planning, & Feedback">🤔</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/Thomas-O"><img src="https://avatars.githubusercontent.com/u/6567035?v=4?s=100" width="100px;" alt="Thomas-O"/><br /><sub><b>Thomas-O</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/discussions/66" title="Ideas, Planning, & Feedback">🤔</a></td>
    </tr>
    <tr>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/voterpublic"><img src="https://avatars.githubusercontent.com/u/112673643?v=4?s=100" width="100px;" alt="voterpublic"/><br /><sub><b>voterpublic</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/discussions/71" title="Documentation">📖</a> <a href="https://github.com/b0bbywan/odios/discussions/85" title="Bug reports">🐛</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://www.reddit.com/user/Pleasant-Mind-7122/"><img src="https://www.redditstatic.com/avatars/defaults/v2/avatar_default_0.png?s=100" width="100px;" alt="Pleasant-Mind-7122"/><br /><sub><b>Pleasant-Mind-7122</b></sub></a><br /><a href="https://github.com/b0bbywan/odio.love/commit/3d7230bb6b7e780d85cc97aa2c632747d9171e39" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/odio.love/commit/3d7230bb6b7e780d85cc97aa2c632747d9171e39" title="Ideas, Planning, & Feedback">🤔</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://www.reddit.com/user/ThisLeedsGuy/"><img src="https://www.redditstatic.com/avatars/defaults/v2/avatar_default_0.png?s=100" width="100px;" alt="ThisLeedsGuy"/><br /><sub><b>ThisLeedsGuy</b></sub></a><br /><a href="https://docs.odio.love/guides/mpd/#using-a-nas-library" title="Ideas, Planning, & Feedback">🤔</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://www.reddit.com/user/Sterkenzz/"><img src="https://www.redditstatic.com/avatars/defaults/v2/avatar_default_6.png?s=100" width="100px;" alt="Sterkenzz"/><br /><sub><b>Sterkenzz</b></sub></a><br /><a href="https://docs.odio.love/guides/use-case-htpc/#plex" title="Research">🔬</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://www.reddit.com/user/2wistd/"><img src="https://i.redd.it/snoovatar/avatars/fad32052-a795-4c51-85e1-2d1f4a476e98.png?s=100" width="100px;" alt="2wistd"/><br /><sub><b>2wistd</b></sub></a><br /><a href="https://docs.odio.love/guides/music-assistant/" title="Ideas, Planning, & Feedback">🤔</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/vascoguita"><img src="https://avatars.githubusercontent.com/u/33404234?v=4?s=100" width="100px;" alt="vascoguita"/><br /><sub><b>vascoguita</b></sub></a><br /><a href="https://github.com/vascoguita/raspios-docker" title="Infrastructure (Hosting, Build-Tools, etc)">🚇</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://community.home-assistant.io/u/jarny"><img src="https://community.home-assistant.io/letter_avatar/jarny/288/5_ffec4c539455c0ce498261b5ece9442b.png?s=100" width="100px;" alt="Jarny"/><br /><sub><b>Jarny</b></sub></a><br /><a href="https://community.home-assistant.io/t/odio-free-audiophile-streamer-flash-images-full-documentation-and-looking-for-beta-testers/1003954/7" title="Ideas, Planning, & Feedback">🤔</a></td>
    </tr>
    <tr>
      <td align="center" valign="top" width="14.28%"><img src="https://lh3.googleusercontent.com/cm/AGPWSu9Y0Wth5Z6rAhHitSuVanAcZq7uAD9EyOzd_GWZV6rsaaChKw7AzaZpwHwiCYyDwrZmKA=s40-p" width="100px;" alt="Antoine L"/><br /><sub><b>Antoine L</b></sub><br /><a href="https://docs.odio.love/guides/tidal-qobuz/" title="Documentation">📖</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/studioalund"><img src="https://avatars.githubusercontent.com/u/175333477?v=4?s=100" width="100px;" alt="studioalund"/><br /><sub><b>studioalund</b></sub></a><br /><a href="https://github.com/b0bbywan/go-odio-api/issues/130" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/go-odio-api/issues/130" title="Research">🔬</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/FletcherD"><img src="https://avatars.githubusercontent.com/u/4236749?v=4?s=100" width="100px;" alt="Fletcher D"/><br /><sub><b>Fletcher D</b></sub></a><br /><a href="https://github.com/b0bbywan/odio-ha/pull/58" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/odio-ha/pull/58" title="Code">💻</a> <a href="https://github.com/b0bbywan/odio-ha/pull/58" title="Tests">⚠️</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/TomDakan"><img src="https://avatars.githubusercontent.com/u/26696359?v=4?s=100" width="100px;" alt="Tom"/><br /><sub><b>Tom</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/discussions/82" title="Ideas, Planning, & Feedback">🤔</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://petermaynard.co.uk"><img src="https://avatars.githubusercontent.com/u/1450006?v=4?s=100" width="100px;" alt="Pete"/><br /><sub><b>Pete</b></sub></a><br /><a href="https://github.com/b0bbywan/odio-docs/issues/100" title="Bug reports">🐛</a> <a href="https://github.com/sponsors/b0bbywan" title="Financial Support">💵</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/langmario"><img src="https://avatars.githubusercontent.com/u/38465801?v=4?s=100" width="100px;" alt="Mario Lang"/><br /><sub><b>Mario Lang</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/discussions/86" title="Ideas, Planning, & Feedback">🤔</a> <a href="https://docs.odio.love/operations/how-it-works/#mono-output" title="Documentation">📖</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/VeeM"><img src="https://avatars.githubusercontent.com/u/14110709?v=4?s=100" width="100px;" alt="Mykola"/><br /><sub><b>Mykola</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/pull/91" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/odios/pull/91" title="Code">💻</a></td>
    </tr>
    <tr>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/BzSpi"><img src="https://avatars.githubusercontent.com/u/1766776?v=4?s=100" width="100px;" alt="Spi"/><br /><sub><b>Spi</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/issues/96" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/odios/issues/95" title="Ideas, Planning, & Feedback">🤔</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/KlaHe14"><img src="https://avatars.githubusercontent.com/u/340970225?v=4?s=100" width="100px;" alt="KlaHe14"/><br /><sub><b>KlaHe14</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/issues/98" title="Ideas, Planning, & Feedback">🤔</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/rp1231"><img src="https://avatars.githubusercontent.com/u/47380919?v=4?s=100" width="100px;" alt="rp1231"/><br /><sub><b>rp1231</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/issues/94" title="Ideas, Planning, & Feedback">🤔</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/pottah"><img src="https://avatars.githubusercontent.com/u/45651700?v=4?s=100" width="100px;" alt="potter"/><br /><sub><b>potter</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/pull/111" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/odios/pull/111" title="Code">💻</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/afuessl"><img src="https://avatars.githubusercontent.com/u/182667799?v=4?s=100" width="100px;" alt="a.fuessl"/><br /><sub><b>a.fuessl</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/issues/105" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/odios/issues/105" title="User Testing">📓</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://opac.me"><img src="https://avatars.githubusercontent.com/u/1371207?v=4?s=100" width="100px;" alt="Pacien B"/><br /><sub><b>Pacien B</b></sub></a><br /><a href="https://github.com/b0bbywan/go-odio-api/pull/161" title="Bug reports">🐛</a> <a href="https://github.com/b0bbywan/go-odio-api/pull/161" title="Code">💻</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/inattendu"><img src="https://avatars.githubusercontent.com/u/1346143?v=4?s=100" width="100px;" alt="PiB"/><br /><sub><b>PiB</b></sub></a><br /><a href="https://github.com/inattendu/odios-arch" title="Packaging/porting to new platform">📦</a></td>
    </tr>
    <tr>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/n33miaz"><img src="https://avatars.githubusercontent.com/u/130704790?v=4?s=100" width="100px;" alt="Neemias Cormino Manso"/><br /><sub><b>Neemias Cormino Manso</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/discussions/122" title="Answering Questions">💬</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/ksrvpvl"><img src="https://avatars.githubusercontent.com/u/79405117?v=4?s=100" width="100px;" alt="ksrvpvl"/><br /><sub><b>ksrvpvl</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/discussions?discussions_q=author%3Aksrvpvl" title="Ideas, Planning, & Feedback">🤔</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/x74lz"><img src="https://avatars.githubusercontent.com/u/171424319?v=4?s=100" width="100px;" alt="Willy.D"/><br /><sub><b>Willy.D</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/discussions/122" title="Examples">💡</a></td>
      <td align="center" valign="top" width="14.28%"><a href="https://github.com/Meilenstein"><img src="https://avatars.githubusercontent.com/u/9613441?v=4?s=100" width="100px;" alt="Meilenstein"/><br /><sub><b>Meilenstein</b></sub></a><br /><a href="https://github.com/b0bbywan/odios/discussions/35" title="Examples">💡</a></td>
      <td align="center" valign="top" width="14.28%"><img src="https://avatars.githubusercontent.com/u/10137?v=4?s=100" width="100px;" alt="Srinath B"/><br /><sub><b>Srinath B</b></sub><br /><a href="#example-srinath" title="Examples">💡</a></td>
    </tr>
  </tbody>
</table>

<!-- markdownlint-restore -->
<!-- prettier-ignore-end -->

<!-- ALL-CONTRIBUTORS-LIST:END -->

This project follows the [all-contributors](https://github.com/all-contributors/all-contributors) specification. Contributions of any kind welcome!

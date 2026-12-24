#!/usr/bin/env bash
# Print the release channel of a tag: `alpha` for <version>aN (published as a
# prerelease, never latest), `latest` for anything else.
#
# Usage: release-channel.sh <tag>
set -euo pipefail

tag="${1:?tag required}"
if [[ "$tag" =~ ^[0-9]+[.][0-9]+[.][0-9]+a[0-9]+$ ]]; then
    echo alpha
else
    echo latest
fi

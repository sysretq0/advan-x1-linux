#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Create the patched Linux tree used by build-kernel.sh:
# shallow fetch of the upstream Linux repo at LINUX_REF + the series listed in
# patches/series.
#
#   build/prepare-kernel.sh
#
# Environment:
#   KSRC        destination tree   (default ~/mt6789-work/linux)
#   LINUX_REF   tag/branch/commit  (default: the commit recorded in BASE)
#   LINUX_URL   upstream remote    (default github.com/torvalds/linux)
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
KSRC=${KSRC:-$HOME/mt6789-work/linux}
LINUX_REF=${LINUX_REF:-}
if [ -z "$LINUX_REF" ] && [ -f "$REPO/BASE" ]; then
    LINUX_REF=$(tr -d '\r\n' < "$REPO/BASE")
fi
LINUX_REF=${LINUX_REF:-v7.4-rc6}
LINUX_URL=${LINUX_URL:-https://github.com/torvalds/linux.git}

[ -e "$KSRC" ] && { echo "$KSRC exists; remove it or set KSRC" >&2; exit 1; }
mkdir -p "$(dirname "$KSRC")"

echo "== fetching $LINUX_URL ($LINUX_REF, depth 1) =="
git init -q "$KSRC"
git -C "$KSRC" remote add origin "$LINUX_URL"
git -C "$KSRC" fetch --depth 1 origin "$LINUX_REF"
git -C "$KSRC" checkout -q FETCH_HEAD

echo "== applying patches from patches/series =="
cd "$KSRC"
while IFS= read -r p; do
    case "$p" in
    ''|'#'*) continue ;;
    esac
    echo "  -> $p"
    git apply --whitespace=nowarn "$REPO/patches/$p"
done < "$REPO/patches/series"
echo "kernel tree ready: $KSRC ($(git log -1 --format='%h %s'))"

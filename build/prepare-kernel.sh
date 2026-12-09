#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Create the patched Linux tree used by build-kernel.sh:
# shallow kernel.org clone at LINUX_REF + the LKML series in patches/mt6789-soc.
#
#   build/prepare-kernel.sh
#
# Environment:
#   KSRC        destination tree   (default ~/mt6789-work/linux)
#   LINUX_REF   tag/branch/commit  (default v7.4-rc6, the series base)
#   LINUX_URL   upstream remote    (default kernel.org)
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
KSRC=${KSRC:-$HOME/mt6789-work/linux}
LINUX_REF=${LINUX_REF:-v7.4-rc6}
LINUX_URL=${LINUX_URL:-https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git}

[ -e "$KSRC" ] && { echo "$KSRC exists; remove it or set KSRC" >&2; exit 1; }
mkdir -p "$(dirname "$KSRC")"

echo "== cloning $LINUX_URL ($LINUX_REF, depth 1) =="
git clone --depth 1 --single-branch --branch "$LINUX_REF" "$LINUX_URL" "$KSRC"

echo "== applying patches/mt6789-soc =="
cd "$KSRC"
for p in "$REPO"/patches/mt6789-soc/*.patch; do
    echo "  -> $(basename "$p")"
    git apply --whitespace=nowarn "$p"
done
echo "kernel tree ready: $KSRC ($(git log -1 --format='%h %s'))"

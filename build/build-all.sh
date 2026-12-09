#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Build everything needed to boot: kernel + DTB, initramfs, FIT bundle.
# The kernel tree is prepared first if KSRC does not exist yet.
#
#   build/build-all.sh
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
export KSRC=${KSRC:-$HOME/mt6789-work/linux}
export OUT=${OUT:-$REPO/out}

[ -d "$KSRC" ] || "$REPO/build/prepare-kernel.sh"
"$REPO/build/build-kernel.sh"
"$REPO/build/build-initramfs.sh"
"$REPO/build/build-boot.sh"
echo "next: build/flash.sh <mounted boot partition>"

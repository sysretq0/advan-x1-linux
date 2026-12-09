#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Deploy a built FIT bundle to the boot partition mounted on the host.
# Nothing is erased; the old payload is backed up first.
#
#   build/flash.sh /mnt/esp [ /mnt/space2 ]
#
# In single-space mode everything goes to the first partition. In split mode
# (payload > MAX_SIZE) boot.scr/uEnv.txt go to Space 1 and the FIT to Space 2.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
OUT=${OUT:-$REPO/out}
SRC=$OUT/uboot
ESP=${1:-}
SPACE2=${2:-}

[ -d "$ESP" ] || { echo "usage: $0 <mounted boot partition> [<mounted space2 partition>]" >&2; exit 1; }
[ -d "$SRC/space1" ] || { echo "missing $SRC/space1 (run build/build-boot.sh)" >&2; exit 1; }

if [ "${FLASH_CONFIRM:-}" != YES ]; then
    read -r -p "Deploy $SRC to $ESP${SPACE2:+ and $SPACE2}? Type YES: " ok
    [ "$ok" = YES ] || exit 1
fi

backup() {
    local dst=$1; shift
    local stamp
    stamp=$(date +%Y%m%d-%H%M%S)
    for f in "$@"; do
        [ -e "$dst/$f" ] || continue
        mkdir -p "$dst/backup-$stamp"
        cp -a "$dst/$f" "$dst/backup-$stamp/"
        echo "backed up $f -> backup-$stamp/"
    done
}

backup "$ESP" boot.scr uEnv.txt advan-x1.itb
cp -a "$SRC/space1/." "$ESP/"

if [ -d "$SRC/space2" ]; then
    [ -d "$SPACE2" ] || { echo "split payload: pass the Space 2 mountpoint too" >&2; exit 1; }
    backup "$SPACE2" advan-x1.itb
    cp -a "$SRC/space2/." "$SPACE2/"
fi
sync
echo "deployed. bootargs are in $ESP/uEnv.txt (extra_bootargs=root=...)."

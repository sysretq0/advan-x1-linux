#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Pack the built kernel, DTB and initramfs into the U-Boot FIT bundle
# (advan-x1.itb + boot.scr + uEnv.txt) used by Loki-U-Boot.
#
#   build/build-boot.sh
#
# Environment:
#   OUT          build output dir        (default <repo>/out)
#   COMPRESSION  gzip|lzma|lz4|none      (default gzip)
#   BOOT_MODE    auto|single|split       (default auto)
#   MAX_SIZE     Space 1 budget         (default 32M)
#   PAYLOAD_LABEL GPT label for Space 2  (default linux_boot)
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
OUT=${OUT:-$REPO/out}
COMPRESSION=${COMPRESSION:-gzip}
BOOT_MODE=${BOOT_MODE:-auto}
MAX_SIZE=${MAX_SIZE:-32M}
PAYLOAD_LABEL=${PAYLOAD_LABEL:-linux_boot}
PYTHON_BIN=${PYTHON_BIN:-python3}

for f in Image mt6789-advan-x1.dtb initramfs.cpio.gz; do
    [ -f "$OUT/$f" ] || { echo "missing $OUT/$f (run build-kernel.sh/build-initramfs.sh)" >&2; exit 1; }
done

"$PYTHON_BIN" "$REPO/tools/pack_uboot_boot.py" \
    --kernel "$OUT/Image" \
    --dtb "$OUT/mt6789-advan-x1.dtb" \
    --initramfs "$OUT/initramfs.cpio.gz" \
    --compression "$COMPRESSION" \
    --mode "$BOOT_MODE" \
    --max-size "$MAX_SIZE" \
    --payload-label "$PAYLOAD_LABEL" \
    --make-fat-image \
    --out-dir "$OUT/uboot"

cd "$OUT/uboot"
sha256sum advan-x1.itb boot.scr uEnv.txt > sha256sums.txt
cat sha256sums.txt
echo "bundle: $OUT/uboot"

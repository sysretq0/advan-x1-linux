#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# Configure and build the MT6789 / Advan X1 kernel: arm64 defconfig + the
# fragments in config/, then Image and the board DTB.
#
#   build/build-kernel.sh
#
# Environment:
#   KSRC    patched tree from prepare-kernel.sh (default ~/mt6789-work/linux)
#   OUT     output directory                    (default <repo>/out)
#   JOBS    parallel jobs                       (default nproc)
#   LLVM    1 = Google clang / LLVM=1 (default), 0 = aarch64-linux-gnu-gcc
#   CCACHE  1 = wrap clang with ccache           (default 0)
#   DEBUG   1 = also merge config/debug/*.configfrag (unrestricted /dev/mem
#            for MMIO register dumps - never ship such a kernel)
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
KSRC=${KSRC:-$HOME/mt6789-work/linux}
OUT=${OUT:-$REPO/out}
JOBS=${JOBS:-$(nproc)}
LLVM=${LLVM:-1}
CCACHE=${CCACHE:-0}
DEBUG=${DEBUG:-0}

log() { printf '\033[1;32m==> %s\033[0m\n' "$*"; }
[ -f "$KSRC/Makefile" ] || { echo "no kernel tree at $KSRC (run build/prepare-kernel.sh)" >&2; exit 1; }
mkdir -p "$OUT"

if [ "$LLVM" = "1" ]; then
    . "$REPO/scripts/toolchain-env.sh"
    MAKE_TC=(LLVM=1)
    CC_LAUNCHER=""
    [ "$CCACHE" = "1" ] && CC_LAUNCHER="ccache "
    MAKE_CC=(CC="${CC_LAUNCHER}clang" HOSTCC="${CC_LAUNCHER}clang")
else
    command -v aarch64-linux-gnu-gcc >/dev/null ||
        { echo "aarch64-linux-gnu-gcc not found" >&2; exit 1; }
    MAKE_TC=(CROSS_COMPILE=aarch64-linux-gnu-)
    MAKE_CC=()
fi
kmake() { make -C "$KSRC" ARCH=arm64 "${MAKE_TC[@]}" "${MAKE_CC[@]}" "$@"; }

log "configure ($KSRC)"
FRAGS=("$REPO"/config/*.configfrag)
if [ "$DEBUG" = "1" ]; then
    FRAGS+=("$REPO"/config/debug/*.configfrag)
    log "DEBUG build: merging config/debug/*.configfrag (unrestricted /dev/mem)"
fi
kmake defconfig >/dev/null
"$KSRC/scripts/kconfig/merge_config.sh" -m -O "$KSRC" "$KSRC/.config" "${FRAGS[@]}" >/dev/null
kmake olddefconfig >/dev/null

# Every =y/=m symbol the fragments ask for must survive olddefconfig. This is
# what catches a fragment going stale after a kernel version bump.
MISSING=0
while read -r line; do
    case "$line" in
        CONFIG_ARCH_*=y|CONFIG_ARCH_*=m) continue ;;
        CONFIG_*=y|CONFIG_*=m) ;;
        *) continue ;;
    esac
    sym=${line%%=*}
    want=${line#*=}
    have=$(sed -n "s/^$sym=//p" "$KSRC/.config" | head -1)
    [ "$have" = "$want" ] || { echo "FRAG MISS: $sym=$want (got ${have:-n})"; MISSING=1; }
done < <(grep -hE '^CONFIG_[A-Z0-9_]+=(y|m)' "${FRAGS[@]}")
[ "$MISSING" = 0 ] || { echo "FATAL: fragment symbols missing" >&2; exit 1; }

log "build Image + mt6789-advan-x1.dtb (-j$JOBS)"
kmake -j"$JOBS" Image mediatek/mt6789-advan-x1.dtb

install -m644 "$KSRC/arch/arm64/boot/Image" "$OUT/Image"
install -m644 "$KSRC/arch/arm64/boot/dts/mediatek/mt6789-advan-x1.dtb" "$OUT/mt6789-advan-x1.dtb"
install -m644 "$KSRC/.config" "$OUT/config"
printf 'kernel: %s\n' "$(kmake -s kernelrelease)"
echo "done: $OUT/Image $OUT/mt6789-advan-x1.dtb"

#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
#
# Capture display register state after a boot for intermittent display
# bring-up debugging on the Advan X1 (MT6789).
#
#   capture-display-regs.sh <good|bad> <cold|warm> [--commit HASH] [--out DIR]
#
# Saves:
#   - commit hash (from --commit/CAPTURE_COMMIT, the surrounding git tree, or
#     /proc/version), uname, /proc/version and /proc/cmdline
#   - dmesg (falls back to journalctl -k -b)
#   - genpd and clk summaries when debugfs is available
#   - two dumps of each block (MIPI-TX, DSI, DSC, mmsys, mutex), addresses
#     parsed from the device tree, once as raw bytes and once as address/value
#     text, plus stable/unstable comparisons between the two reads
#
# A block is skipped unless the DT node is enabled, the "disp" power domain
# is on, and every clock required by that block is enabled in clk_summary.
# That is deliberate: reading an unpowered/unclocked display block can hang
# the interconnect/bus.
#
# Requires root, /dev/mem (a DEBUG=1 build has CONFIG_STRICT_DEVMEM=n) and
# debugfs mounted at /sys/kernel/debug for the power/clock gate checks.

set -u

DT_ROOT=${DT_ROOT:-/sys/firmware/devicetree/base}
[ -d "$DT_ROOT" ] || DT_ROOT=/sys/firmware/devicetree/base
[ -d "$DT_ROOT" ] || DT_ROOT=/proc/device-tree
DEBUGFS=${DEBUGFS:-/sys/kernel/debug}
GENPD_SUMMARY="$DEBUGFS/pm_genpd/pm_genpd_summary"
CLK_SUMMARY="$DEBUGFS/clk/clk_summary"
OUT_BASE=${OUT_BASE:-/var/lib/display-capture}

usage() {
	cat >&2 <<'EOF'
Usage: capture-display-regs.sh <good|bad> <cold|warm> [--commit HASH] [--out DIR]

  good|bad     display result tag for this boot
  cold|warm    boot type tag (cold boot vs warm reboot/resume)
  --commit     commit hash to record (default: CAPTURE_COMMIT, local git, /proc/version)
  --out        output base directory (default: /var/lib/display-capture)
  CAPTURE_COMMIT, OUT_BASE, DT_ROOT, DEBUGFS can also be set in the environment.
EOF
	exit 2
}

[ $# -ge 2 ] || usage
RESULT=$1
BOOT=$2
shift 2
case "$RESULT" in good|bad) ;; *) usage ;; esac
case "$BOOT" in cold|warm) ;; *) usage ;; esac

COMMIT=${CAPTURE_COMMIT:-}
while [ $# -gt 0 ]; do
	case "$1" in
	--commit) [ $# -ge 2 ] || usage; COMMIT=$2; shift 2 ;;
	--out) [ $# -ge 2 ] || usage; OUT_BASE=$2; shift 2 ;;
	-h|--help) usage ;;
	*) echo "unknown argument: $1" >&2; usage ;;
	esac
done

if [ "$(id -u)" != 0 ]; then
	echo "capture-display-regs: must run as root" >&2
	exit 1
fi

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_ROOT=$(cd "$SCRIPT_DIR/.." && pwd)

if [ -z "$COMMIT" ] && command -v git >/dev/null 2>&1 && \
   [ -d "$REPO_ROOT/.git" ]; then
	COMMIT=$(git -C "$REPO_ROOT" rev-parse --verify HEAD 2>/dev/null || true)
fi
if [ -z "$COMMIT" ]; then
	COMMIT=$(grep -Eo '[0-9a-f]{40}' /proc/version 2>/dev/null | head -n1 || true)
fi
[ -n "$COMMIT" ] || COMMIT="unknown (pass --commit or CAPTURE_COMMIT)"

STAMP=$(date -u +%Y%m%dT%H%M%SZ 2>/dev/null || date +%Y%m%dT%H%M%S)
BOOT_ID=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || echo unknown)
RUN_DIR="$OUT_BASE/${STAMP}-${RESULT}-${BOOT}"
mkdir -p "$RUN_DIR" || { echo "cannot create $RUN_DIR" >&2; exit 1; }

echo "$COMMIT" > "$RUN_DIR/commit.txt"
{
	echo "result=$RESULT"
	echo "boot=$BOOT"
	echo "timestamp_utc=$STAMP"
	echo "commit=$COMMIT"
	echo "boot_id=$BOOT_ID"
	echo "uname=$(uname -a 2>/dev/null || true)"
	echo "kernel_release=$(uname -r 2>/dev/null || true)"
	echo "proc_version=$(tr '\n' ' ' < /proc/version 2>/dev/null || true)"
	echo "cmdline=$(tr '\n' ' ' < /proc/cmdline 2>/dev/null || true)"
} > "$RUN_DIR/metadata.txt"

# dmesg: plain dmesg first, journal fallback
if command -v dmesg >/dev/null 2>&1; then
	dmesg > "$RUN_DIR/dmesg.txt" 2>/dev/null || true
fi
if [ ! -s "$RUN_DIR/dmesg.txt" ] && command -v journalctl >/dev/null 2>&1; then
	journalctl -k -b --no-pager > "$RUN_DIR/dmesg.txt" 2>/dev/null || true
fi
[ -s "$RUN_DIR/dmesg.txt" ] || echo "dmesg unavailable" > "$RUN_DIR/dmesg.txt"

# Try to mount debugfs if needed for genpd/clk checks.
if [ ! -r "$GENPD_SUMMARY" ] || [ ! -r "$CLK_SUMMARY" ]; then
	mount -t debugfs none "$DEBUGFS" 2>/dev/null || true
fi
[ -r "$GENPD_SUMMARY" ] && cp "$GENPD_SUMMARY" "$RUN_DIR/pm_genpd_summary.txt"
[ -r "$CLK_SUMMARY" ] && cp "$CLK_SUMMARY" "$RUN_DIR/clk_summary.txt"
for s in /sys/kernel/debug/dri/*/state; do
	[ -r "$s" ] || continue
	cp "$s" "$RUN_DIR/dri-state-$(basename "$(dirname "$s")").txt" 2>/dev/null || true
done

BLOCKS_LOG="$RUN_DIR/blocks.txt"
: > "$BLOCKS_LOG"

dt_find_compatible() {
	local compat=$1 f dir
	for f in $(find -L "$DT_ROOT" -name compatible 2>/dev/null); do
		if tr '\0' '\n' < "$f" 2>/dev/null | grep -Fxq "$compat"; then
			dirname "$f"
			return 0
		fi
	done
	return 1
}

# Parse the first reg range. MT6789 uses #address-cells = 2, #size-cells = 2.
# Emits "base size" in shell globals BLOCK_BASE/BLOCK_SIZE.
parse_dt_reg() {
	local node=$1 b n base_hi base_lo size_hi size_lo
	local -a bytes
	[ -r "$node/reg" ] || return 1
	bytes=($(od -An -tx1 -v "$node/reg" 2>/dev/null))
	n=${#bytes[@]}
	if [ "$n" -ge 16 ]; then
		base_hi=$((16#${bytes[0]}${bytes[1]}${bytes[2]}${bytes[3]}))
		base_lo=$((16#${bytes[4]}${bytes[5]}${bytes[6]}${bytes[7]}))
		size_hi=$((16#${bytes[8]}${bytes[9]}${bytes[10]}${bytes[11]}))
		size_lo=$((16#${bytes[12]}${bytes[13]}${bytes[14]}${bytes[15]}))
		BLOCK_BASE=$(( (base_hi << 32) | base_lo ))
		BLOCK_SIZE=$(( (size_hi << 32) | size_lo ))
	elif [ "$n" -ge 8 ]; then
		BLOCK_BASE=$((16#${bytes[0]}${bytes[1]}${bytes[2]}${bytes[3]}))
		BLOCK_SIZE=$((16#${bytes[4]}${bytes[5]}${bytes[6]}${bytes[7]}))
	else
		return 1
	fi
	# We read whole pages via dd from /dev/mem.
	[ $((BLOCK_BASE % 4096)) -eq 0 ] || return 1
	[ $((BLOCK_SIZE % 4)) -eq 0 ] || return 1
	return 0
}

disp_domain_on() {
	[ -r "$GENPD_SUMMARY" ] || return 1
	awk '
		$1 == "disp" || $1 ~ /(^|\/)disp$/ {
			if ($2 == "on")
				ok = 1
		}
		END { exit ok ? 0 : 1 }
	' "$GENPD_SUMMARY"
}

clk_enabled() {
	local clk=$1
	[ -r "$CLK_SUMMARY" ] || return 1
	awk -v c="$clk" '
		$1 == c && (($2 + 0) > 0 || ($3 + 0) > 0) { ok = 1 }
		END { exit ok ? 0 : 1 }
	' "$CLK_SUMMARY"
}

# check_ready <node> <clk...>
check_ready() {
	local node=$1; shift
	local status clk
	[ -n "$node" ] || { echo "dt-node-missing"; return 1; }
	if [ -r "$node/status" ]; then
		status=$(tr -d '\0' < "$node/status" 2>/dev/null)
		[ "$status" = "okay" ] || { echo "dt-status=$status"; return 1; }
	fi
	[ -e /dev/mem ] || { echo "no-/dev/mem"; return 1; }
	disp_domain_on || { echo "disp-pd-not-on-or-unknown"; return 1; }
	for clk in "$@"; do
		clk_enabled "$clk" || { echo "clock-off:$clk"; return 1; }
	done
	return 0
}

dump_text() {
	local bin=$1 txt=$2 base=$3 off rest addr val
	{
		printf "# base=0x%08x size=0x%x\n" "$base" "$BLOCK_SIZE"
		od -Ax -tx4 -v "$bin" 2>/dev/null | while read -r off rest; do
			addr=$((base + 16#$off))
			for val in $rest; do
				printf "0x%08x 0x%s\n" "$addr" "$val"
				addr=$((addr + 4))
			done
		done
	} > "$txt"
}

dump_block() {
	local name=$1 compat=$2; shift 2
	local node out reason base size pages out1 out2 txt1 txt2 n
	node=$(dt_find_compatible "$compat" || true)
	if [ -z "$node" ]; then
		echo "$name SKIP reason=dt-node-missing compat=$compat" | tee -a "$BLOCKS_LOG"
		return 0
	fi
	base=0; size=0
	if ! parse_dt_reg "$node"; then
		echo "$name SKIP reason=bad-dt-reg node=$node" | tee -a "$BLOCKS_LOG"
		return 0
	fi
	base=$BLOCK_BASE
	size=$BLOCK_SIZE
	if ! out=$(check_ready "$node" "$@"); then
		reason=${out:-not-ready}
		echo "$name SKIP reason=\"$reason\" node=$node base=0x$(printf '%x' $base) size=0x$(printf '%x' $size)" | tee -a "$BLOCKS_LOG"
		return 0
	fi
	if [ ! -r /dev/mem ]; then
		echo "$name SKIP reason=devmem-not-accessible node=$node" | tee -a "$BLOCKS_LOG"
		return 0
	fi
	pages=$(( (size + 4095) / 4096 ))
	out1="$RUN_DIR/${name}.dump1.bin"
	out2="$RUN_DIR/${name}.dump2.bin"
	txt1="$RUN_DIR/${name}.dump1.txt"
	txt2="$RUN_DIR/${name}.dump2.txt"
	for n in 1 2; do
		local ofile bin
		if [ "$n" = 1 ]; then ofile=$out1; else ofile=$out2; fi
		if ! dd if=/dev/mem of="$ofile" bs=4096 skip=$((base / 4096)) count="$pages" 2>/dev/null; then
			rm -f "$ofile"
			echo "$name SKIP reason=devmem-read-failed node=$node base=0x$(printf '%x' $base)" | tee -a "$BLOCKS_LOG"
			return 0
		fi
		if [ "$(stat -c %s "$ofile" 2>/dev/null || echo 0)" -lt "$size" ]; then
			rm -f "$ofile"
			echo "$name SKIP reason=short-read node=$node" | tee -a "$BLOCKS_LOG"
			return 0
		fi
		if [ "$n" = 1 ]; then
			dump_text "$out1" "$txt1" "$base"
			sleep 1
		else
			dump_text "$out2" "$txt2" "$base"
		fi
	done
	# Registers whose two reads differ are likely self-changing; keep both
	# lists so stable values can be compared between good and bad boots.
	awk -v stable="$RUN_DIR/${name}.stable.txt" \
	    -v unstable="$RUN_DIR/${name}.unstable.txt" '
		NR == FNR { a[$1] = $2; next }
		($1 in a) && a[$1] == $2 { print $1, $2 >> stable; next }
		{ print $1, ($1 in a ? a[$1] : "-"), $2 >> unstable }
	' "$txt1" "$txt2"
	echo "$name OK node=$node base=0x$(printf '%x' $base) size=0x$(printf '%x' $size) clocks=${*:-none}" | tee -a "$BLOCKS_LOG"
}

if [ ! -r "$GENPD_SUMMARY" ] || [ ! -r "$CLK_SUMMARY" ]; then
	echo "WARNING: debugfs genpd/clk summaries unavailable; all blocks will be skipped safely" \
		| tee -a "$BLOCKS_LOG"
fi

# Addresses are resolved from the DT compatible strings, not hardcoded here.
# The clock arguments are the clk_summary names that must be enabled.
dump_block mipi_tx "mediatek,mt6789-mipi-tx" mipi_tx0_pll
dump_block dsi     "mediatek,mt6789-dsi"     mm_dsi0 mm_dsi0_dsi_domain mipi_tx0_pll
dump_block dsc     "mediatek,mt6789-disp-dsc" mm_disp_dsc_wrap0
dump_block mmsys   "mediatek,mt6789-mmsys"   mm_apb_bus mm_disp_mutex0
dump_block mutex   "mediatek,mt6789-disp-mutex" mm_disp_mutex0

echo "captured $RESULT/$BOOT to $RUN_DIR"
echo "metadata: $RUN_DIR/metadata.txt"
echo "blocks:   $BLOCKS_LOG"

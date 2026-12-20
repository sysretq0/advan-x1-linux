#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Post-boot verification for the DT/config-only MT6789/MT6366 peripherals:
#
#   - MT6789 AP AUXADC      (mt6577_auxadc, IIO device at 11001000)
#   - MT6366 PMIC AUXADC    (mt6359_auxadc, IIO device "MT6358")
#   - MT6366 PMIC keys      (mtk-pmic-keys: power + volume up)
#   - MT6789 keypad         (mt6779-keypad: volume down)
#   - MT6789 efuse          (nvmem_mtk-efuse)
#
# Run as root after booting the kernel:
#   ./bringup-check.sh [--no-keys] [--log FILE]
#
# Without --no-keys (or when not on a tty) the script asks you to press the
# keys while evtest grabs the input device, so key events are verified rather
# than only the input device presence.

set -u

TEST_KEYS=1
LOGFILE=
KEY_WAIT=60

usage() {
	cat <<EOF
Usage: $0 [--no-keys] [--log FILE] [--key-wait SECONDS]

  --no-keys          skip the interactive evtest key-press test
  --log FILE         also write the report to FILE
  --key-wait SECS    seconds to wait for key presses (default: $KEY_WAIT)
EOF
}

while [ $# -gt 0 ]; do
	case "$1" in
	--no-keys)
		TEST_KEYS=0
		;;
	--log)
		shift
		LOGFILE=${1:-}
		;;
	--log=*)
		LOGFILE=${1#--log=}
		;;
	--key-wait)
		shift
		KEY_WAIT=${1:-60}
		;;
	--key-wait=*)
		KEY_WAIT=${1#--key-wait=}
		;;
	-h|--help)
		usage
		exit 0
		;;
	*)
		echo "unknown option: $1" >&2
		usage >&2
		exit 2
		;;
	esac
	shift
done

[ -n "$LOGFILE" ] && : > "$LOGFILE"

report() {
	printf '%s\n' "$*"
	[ -n "$LOGFILE" ] && printf '%s\n' "$*" >> "$LOGFILE"
}

PASS=0
FAIL=0
SKIP=0

ok() {
	PASS=$((PASS + 1))
	report "PASS: $*"
}

bad() {
	FAIL=$((FAIL + 1))
	report "FAIL: $*"
}

skip() {
	SKIP=$((SKIP + 1))
	report "SKIP: $*"
}

info() {
	report "INFO: $*"
}

is_uint() {
	case "$1" in
	''|*[!0-9]*) return 1 ;;
	*) return 0 ;;
	esac
}

iio_of_path() {
	# readlink -f is available in BusyBox and util-linux; fall back to the
	# raw symlink target if the applet is missing.
	readlink -f "$1/of_node" 2>/dev/null || readlink "$1/of_node" 2>/dev/null
}

find_iio_of() {
	for d in /sys/bus/iio/devices/iio:device*; do
		[ -d "$d" ] || continue
		case "$(iio_of_path "$d")" in
		*"$1"*) echo "$d"; return 0 ;;
		esac
	done
	return 1
}

find_iio_name() {
	for d in /sys/bus/iio/devices/iio:device*; do
		[ -d "$d" ] || continue
		[ "$(cat "$d/name" 2>/dev/null)" = "$1" ] && { echo "$d"; return 0; }
	done
	return 1
}

find_iio_name_contains() {
	for d in /sys/bus/iio/devices/iio:device*; do
		[ -d "$d" ] || continue
		case "$(cat "$d/name" 2>/dev/null)" in
		*"$1"*) echo "$d"; return 0 ;;
		esac
	done
	return 1
}

find_event_dev() {
	for e in /sys/class/input/event*; do
		[ -e "$e/device/name" ] || continue
		[ "$(cat "$e/device/name" 2>/dev/null)" = "$1" ] || continue
		node=${e##*/}
		if [ -e "/dev/input/$node" ]; then
			echo "/dev/input/$node"
		else
			echo "/dev/$node"
		fi
		return 0
	done
	return 1
}

evtest_supports_grab() {
	command -v evtest >/dev/null 2>&1 || return 1
	evtest --help 2>&1 | grep -q -- '--grab'
}

test_keys_interactive() {
	dev=$1
	shift
	# Remaining args are "code:LABEL" pairs.
	if [ "$TEST_KEYS" -ne 1 ]; then
		skip "key press test on $dev ($*) skipped (--no-keys)"
		return 0
	fi
	if ! [ -t 0 ]; then
		skip "key press test on $dev skipped (not a tty); run manually with evtest $dev"
		return 0
	fi
	if ! command -v evtest >/dev/null 2>&1; then
		skip "key press test on $dev skipped (evtest not installed); use evtest $dev"
		return 0
	fi
	if [ ! -e "$dev" ]; then
		bad "cannot test keys: $dev does not exist"
		return 0
	fi

	tmp=$(mktemp /tmp/bringup-keys.XXXXXX 2>/dev/null) || {
		tmp=/tmp/bringup-keys.$$
		: > "$tmp"
	}
	grab=
	evtest_supports_grab && grab=--grab

	# Grab the device so a short power-key press is not also delivered to
	# the desktop session while we test it.
	evtest $grab "$dev" > "$tmp" 2>&1 &
	evpid=$!
	sleep 1
	if ! kill -0 "$evpid" 2>/dev/null; then
		bad "evtest could not open $dev (run as root?)"
		sed 's/^/  evtest: /' "$tmp"
		rm -f "$tmp"
		return 0
	fi

	report "ACTION: press: $* within ${KEY_WAIT}s, then press Enter"
	# read -t is not POSIX; use a background killer instead.
	(
		sleep "$KEY_WAIT"
		kill "$evpid" 2>/dev/null
	) &
	timer=$!
	# shellcheck disable=SC2034
	read -r _dummy || true
	kill "$timer" 2>/dev/null
	kill "$evpid" 2>/dev/null
	wait "$evpid" 2>/dev/null

	missing=
	for spec in "$@"; do
		code=${spec%%:*}
		label=${spec#*:}
		if grep -Eq "code ${code} \(${label}\), value 1" "$tmp"; then
			ok "key event: ${label} (code ${code}) received"
		else
			missing="$missing $label"
		fi
	done
	if [ -n "$missing" ]; then
		bad "key event(s) not seen:$missing (evtest output saved below)"
		sed 's/^/  evtest: /' "$tmp"
	else
		:
	fi
	rm -f "$tmp"
}

check_ap_auxadc() {
	report ""
	report "== MT6789 AP AUXADC (mt6577_auxadc) =="
	dev=$(find_iio_of 11001000) || dev=$(find_iio_name 11001000.adc) ||
		dev=$(find_iio_name_contains 11001000)
	if [ -z "${dev:-}" ]; then
		bad "AP AUXADC IIO device not found (expected 11001000.adc); check dmesg for auxadc"
		return
	fi
	ok "IIO device present: $dev ($(cat "$dev/name" 2>/dev/null))"

	good=0
	badch=0
	vals=
	for ch in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
		f="$dev/in_voltage${ch}_input"
		[ -r "$f" ] || continue
		v=$(cat "$f" 2>/dev/null)
		if ! is_uint "$v" || [ "$v" -gt 1500 ]; then
			badch=$((badch + 1))
			info "in_voltage${ch}_input = '$v' (invalid; expected 0..1500 mV)"
			continue
		fi
		good=$((good + 1))
		vals="$vals ch${ch}=${v}mV"
	done
	if [ "$good" -eq 0 ]; then
		bad "AP AUXADC no readable voltage channels"
	elif [ "$badch" -ne 0 ]; then
		bad "AP AUXADC $badch invalid channel read(s), $good valid"
	else
		ok "AP AUXADC $good channels readable, all in 0..1500 mV:$vals"
	fi
}

check_pmic_auxadc() {
	report ""
	report "== MT6366 PMIC AUXADC (mt6359_auxadc) =="
	dev=$(find_iio_name MT6358) || dev=$(find_iio_name_contains 6358)
	if [ -z "${dev:-}" ]; then
		bad "PMIC AUXADC IIO device not found (expected name MT6358); check dmesg for mt6359-auxadc"
		return
	fi
	ok "IIO device present: $dev ($(cat "$dev/name" 2>/dev/null))"

	# MT6358 channel layout: bat_adc, batt_temp, chip_temp, dcxo_v, batt_v.
	good=0
	badch=0
	vals=
	for spec in \
		in_resistance0_raw:bat_adc \
		in_temp2_raw:batt_temp \
		in_temp3_raw:chip_temp \
		in_voltage5_raw:dcxo_v \
		in_voltage13_raw:batt_v; do
		f=${spec%%:*}
		label=${spec#*:}
		p="$dev/$f"
		if [ ! -r "$p" ]; then
			badch=$((badch + 1))
			info "$label: missing $f"
			continue
		fi
		v=$(cat "$p" 2>/dev/null)
		if ! is_uint "$v"; then
			badch=$((badch + 1))
			info "$label: invalid value '$v'"
			continue
		fi
		good=$((good + 1))
		vals="$vals ${label}=${v}"
	done
	if [ "$good" -eq 0 ]; then
		bad "PMIC AUXADC no readable channels"
	elif [ "$badch" -ne 0 ]; then
		bad "PMIC AUXADC $badch channel(s) failed, $good readable"
	else
		ok "PMIC AUXADC $good channels readable:$vals"
	fi
}

check_efuse() {
	report ""
	report "== MT6789 efuse (nvmem_mtk-efuse) =="
	node=
	for n in /sys/bus/nvmem/devices/*/nvmem; do
		[ -r "$n" ] || continue
		of=$(readlink -f "${n%/nvmem}/of_node" 2>/dev/null ||
			readlink "${n%/nvmem}/of_node" 2>/dev/null)
		case "$of" in
		*11c10000*) node=$n; break ;;
		esac
	done
	if [ -z "$node" ]; then
		for n in /sys/bus/nvmem/devices/*/nvmem; do
			case "$n" in
			*efuse*) node=$n; break ;;
			esac
		done
	fi
	if [ -z "$node" ] || [ ! -r "$node" ]; then
		bad "efuse nvmem device not found (expected nvmem for 11c10000.efuse); check dmesg for mtk-efuse"
		return
	fi
	ok "nvmem device present: $node"

	tmp=$(mktemp /tmp/bringup-efuse.XXXXXX 2>/dev/null) || {
		tmp=/tmp/bringup-efuse.$$
		: > "$tmp"
	}
	# Read the efuse region the stock DT uses for calibration (offset 0x1b4,
	# length 0x2c); this proves the nvmem read path, not just its sysfs glue.
	# sysfs binary attributes cannot be lseeked, so read from offset 0 and
	# drop the first 436 bytes from the pipe.
	if dd if="$node" bs=1 count=452 2>/dev/null |
		dd bs=1 skip=436 count=16 of="$tmp" 2>/dev/null &&
		[ "$(wc -c < "$tmp")" -ge 16 ]; then
		hex=$(od -An -tx1 "$tmp" | tr -d ' \n')
		ok "efuse read at 0x1b4: $hex"
	else
		bad "efuse nvmem read failed at offset 0x1b4"
	fi
	rm -f "$tmp"
}

check_inputs() {
	report ""
	report "== Input devices =="
	pmic_ev=$(find_event_dev mtk-pmic-keys)
	if [ -z "${pmic_ev:-}" ]; then
		bad "mtk-pmic-keys input device not found; check dmesg for mtk-pmic-keys"
	else
		ok "PMIC keys input device present: $pmic_ev"
		test_keys_interactive "$pmic_ev" \
			115:KEY_VOLUMEUP 116:KEY_POWER
	fi

	kp_ev=$(find_event_dev mt6779-keypad)
	if [ -z "${kp_ev:-}" ]; then
		bad "mt6779-keypad input device not found; check dmesg for keypad"
	else
		ok "keypad input device present: $kp_ev"
		test_keys_interactive "$kp_ev" 114:KEY_VOLUMEDOWN
	fi
}

report "== Advan X1 bring-up peripheral check =="
report "kernel: $(uname -r) $(uname -v)"
report "date: $(date 2>/dev/null || echo unknown)"
[ "$(id -u 2>/dev/null || echo 0)" -eq 0 ] ||
	info "not running as root; evtest input access may be denied"

check_ap_auxadc
check_pmic_auxadc
check_efuse
check_inputs

report ""
report "Summary: $PASS passed, $FAIL failed, $SKIP skipped"
if [ "$FAIL" -ne 0 ]; then
	report "Relevant dmesg:"
	dmesg 2>/dev/null | grep -Ei 'auxadc|pmic-keys|mtk-pmic|keypad|mtk-efuse|mt6358|mtk-socinfo' |
		tail -n 30 | sed 's/^/  /'
	exit 1
fi
exit 0

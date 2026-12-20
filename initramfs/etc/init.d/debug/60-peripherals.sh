#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Capture the DT-only MT6789/MT6366 peripheral state at this boot stage:
# AP AUXADC (11001000), MT6366 PMIC AUXADC, MT6366 PMIC keys, MT6789 keypad
# and MT6789 efuse. BusyBox applets only; no interactive input.
#
# Output: $RD_DEBUG_DIR/$RD_STAGE.peripherals.txt

out="$RD_DEBUG_DIR/$RD_STAGE.peripherals.txt"
{
	echo "== peripherals at stage=$RD_STAGE =="
	echo "uname: $(uname -a)"

	echo "--- iio devices ---"
	for d in /sys/bus/iio/devices/iio:device*; do
		[ -d "$d" ] || continue
		echo "$d name=$(cat "$d/name" 2>/dev/null)"
	done

	echo "--- AP AUXADC (11001000) ---"
	ap=
	for d in /sys/bus/iio/devices/iio:device*; do
		[ -d "$d" ] || continue
		case "$(readlink "$d/of_node" 2>/dev/null)" in
		*11001000*) ap=$d; break ;;
		esac
	done
	if [ -n "$ap" ]; then
		for f in "$ap"/in_voltage*_input; do
			[ -r "$f" ] || continue
			echo "$(basename "$f")=$(cat "$f" 2>/dev/null)"
		done
	else
		echo "missing"
	fi

	echo "--- PMIC AUXADC (MT6358) ---"
	pm=
	for d in /sys/bus/iio/devices/iio:device*; do
		[ -d "$d" ] || continue
		[ "$(cat "$d/name" 2>/dev/null)" = "MT6358" ] && pm=$d && break
	done
	if [ -n "$pm" ]; then
		for f in "$pm"/in_temp2_raw "$pm"/in_temp3_raw \
			"$pm"/in_voltage5_raw "$pm"/in_voltage13_raw; do
			[ -r "$f" ] || continue
			echo "$(basename "$f")=$(cat "$f" 2>/dev/null)"
		done
	else
		echo "missing"
	fi

	echo "--- platform devices ---"
	ls /sys/bus/platform/devices 2>/dev/null |
		grep -Ei '10010000|11001000|mt6358|efuse|pmic'

	echo "--- input devices ---"
	grep -B1 -A2 -Ei 'Name="mtk-pmic-keys"|Name="mt6779-keypad"' \
		/proc/bus/input/devices 2>/dev/null

	echo "--- efuse nvmem ---"
	found=
	for n in /sys/bus/nvmem/devices/*/nvmem; do
		[ -r "$n" ] || continue
		found=1
		echo "$n"
		echo -n "first16: "
		dd if="$n" bs=1 count=16 2>/dev/null | od -An -tx1 | tr -s ' '
		echo -n "0x1b4: "
		dd if="$n" bs=1 count=452 2>/dev/null |
			dd bs=1 skip=436 count=16 2>/dev/null |
			od -An -tx1 | tr -s ' '
	done
	[ -n "$found" ] || echo "missing"

	echo "--- relevant dmesg ---"
	dmesg 2>/dev/null | grep -Ei \
		'auxadc|pmic-keys|mtk-pmic|keypad|mtk-efuse|mt6358|mtk-socinfo' |
		tail -n 40
} > "$out" 2>&1

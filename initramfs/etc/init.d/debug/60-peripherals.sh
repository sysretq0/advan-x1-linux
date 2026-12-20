#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Capture the MT6789/MT6366 peripheral and thermal state at this boot stage:
# MT6789 efuse/socinfo, AP AUXADC NTCs, PMIC efuse/AUXADC and thermal zones,
# LVTS zones, CPU DVFS, AW3641E LED, haptic, CW2217/SC89601A/RT1711H power
# supplies, MT6366 PMIC keys and MT6789 keypad.
# BusyBox applets only; no interactive input.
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

	echo "--- AP AUXADC (11001000) NTC channels ---"
	ap=
	for d in /sys/bus/iio/devices/iio:device*; do
		[ -d "$d" ] || continue
		case "$(readlink "$d/of_node" 2>/dev/null)" in
		*11001000*) ap=$d; break ;;
		esac
	done
	if [ -n "$ap" ]; then
		for ch in 0 1; do
			f="$ap/in_voltage${ch}_input"
			[ -r "$f" ] || continue
			echo "in_voltage${ch}_input=$(cat "$f" 2>/dev/null)"
		done
	else
		echo "missing"
	fi

	echo "--- PMIC AUXADC (MT6358) thermal channels ---"
	pm=
	for d in /sys/bus/iio/devices/iio:device*; do
		[ -d "$d" ] || continue
		[ "$(cat "$d/name" 2>/dev/null)" = "MT6358" ] && pm=$d && break
	done
	if [ -n "$pm" ]; then
		for f in "$pm"/in_temp3_raw "$pm"/in_temp10_raw \
			"$pm"/in_temp11_raw "$pm"/in_temp12_raw; do
			[ -r "$f" ] || continue
			echo "$(basename "$f")=$(cat "$f" 2>/dev/null)"
		done
	else
		echo "missing"
	fi

	echo "--- thermal zones ---"
	for z in /sys/class/thermal/thermal_zone*; do
		[ -r "$z/type" ] || continue
		echo "$(basename "$z") type=$(cat "$z/type" 2>/dev/null) temp=$(cat "$z/temp" 2>/dev/null)"
	done

	echo "--- socinfo ---"
	for f in soc_id family machine; do
		echo "$f=$(cat "/sys/devices/soc0/$f" 2>/dev/null)"
	done

	echo "--- CPU DVFS ---"
	for pol in policy0 policy6; do
		d="/sys/devices/system/cpu/cpufreq/$pol"
		[ -d "$d" ] || continue
		echo "$pol driver=$(cat "$d/scaling_driver" 2>/dev/null) cur=$(cat "$d/scaling_cur_freq" 2>/dev/null)"
		[ -r "$d/scaling_available_frequencies" ] &&
			echo "  freqs=$(cat "$d/scaling_available_frequencies" 2>/dev/null)"
	done

	echo "--- power supplies ---"
	for ps in /sys/class/power_supply/*; do
		[ -d "$ps" ] || continue
		echo "$(basename "$ps") type=$(cat "$ps/type" 2>/dev/null) status=$(cat "$ps/status" 2>/dev/null) online=$(cat "$ps/online" 2>/dev/null) capacity=$(cat "$ps/capacity" 2>/dev/null) voltage=$(cat "$ps/voltage_now" 2>/dev/null) current=$(cat "$ps/current_now" 2>/dev/null)"
	done
	for p in /sys/class/typec/port*; do
		[ -d "$p" ] || continue
		echo "typec $(basename "$p") power_role=$(cat "$p/power_role" 2>/dev/null) data_role=$(cat "$p/data_role" 2>/dev/null)"
	done

	echo "--- platform devices ---"
	ls /sys/bus/platform/devices 2>/dev/null |
		grep -Ei '10010000|11001000|mt6358|efuse|pmic|thermal'

	echo "--- input devices ---"
	grep -B1 -A2 -Ei 'Name="mtk-pmic-keys"|Name="mt6779-keypad"|Name="regulator-haptic"' \
		/proc/bus/input/devices 2>/dev/null

	echo "--- LED flash/torch ---"
	led_found=
	for d in /sys/class/leds/*; do
		[ -d "$d" ] || continue
		case "${d##*/}" in
		*:flash)
			led_found=1
			echo "$d"
			for f in brightness max_brightness flash_strobe \
				flash_timeout max_flash_timeout; do
				[ -r "$d/$f" ] || continue
				echo "  $f=$(cat "$d/$f" 2>/dev/null)"
			done
			;;
		esac
	done
	[ -n "$led_found" ] || echo "missing"

	echo "--- nvmem devices ---"
	found=
	for n in /sys/bus/nvmem/devices/*/nvmem; do
		[ -r "$n" ] || continue
		found=1
		of=$(readlink -f "${n%/nvmem}/of_node" 2>/dev/null ||
			readlink "${n%/nvmem}/of_node" 2>/dev/null)
		echo "$n of=$of"
		case "$of" in
		*11c10000*)
			echo -n "  socinfo-data1@4c: "
			dd if="$n" bs=80 count=1 2>/dev/null |
				dd bs=1 skip=76 count=4 2>/dev/null |
				od -An -tx1 | tr -s ' '
			echo -n "  socinfo-data2@50: "
			dd if="$n" bs=84 count=1 2>/dev/null |
				dd bs=1 skip=80 count=4 2>/dev/null |
				od -An -tx1 | tr -s ' '
			echo -n "  lvts-calib@1a4: "
			dd if="$n" bs=436 count=1 2>/dev/null |
				dd bs=1 skip=420 count=16 2>/dev/null |
				od -An -tx1 | tr -s ' '
			;;
		*efuse*)
			echo -n "  thermal-cali@40: "
			dd if="$n" bs=76 count=1 2>/dev/null |
				dd bs=1 skip=64 count=12 2>/dev/null |
				od -An -tx1 | tr -s ' '
			;;
		esac
	done
	[ -n "$found" ] || echo "missing"

	echo "--- relevant dmesg ---"
	dmesg 2>/dev/null | grep -Ei \
		'auxadc|pmic-keys|mtk-pmic|keypad|efuse|mt6358|mtk-socinfo|thermal|sgm3140|led|lvts|cpufreq|haptic|bq25890|rt1711|cw2217|typec|charger|battery' |
		tail -n 50
} > "$out" 2>&1

#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Post-boot verification for the MT6789/MT6366 peripherals:
#
#   - MT6789 efuse + socinfo (nvmem_mtk-efuse + mtk-socinfo)
#   - MT6789 AP AUXADC      (mt6577_auxadc) -> 2 board NTC thermal zones
#   - MT6366 PMIC eFuse     (nvmem-mt6358-efuse)
#   - MT6366 PMIC AUXADC    (mt6359_auxadc) -> 4 PMIC thermal zones
#   - Awinic AW3641E LED flash/torch (leds-sgm3140)
#   - MT6789 LVTS thermal   (13 zones)
#   - CPU DVFS              (mtk-cpufreq-hw, policy0/policy6)
#   - regulator-haptic vibrator
#   - CW2217 fuel gauge, SC89601A charger and RT1711H Type-C PD
#   - MT6366 PMIC keys      (mtk-pmic-keys: power + volume up)
#   - MT6789 keypad         (mt6779-keypad: volume down)
#
# Run as root after booting the kernel:
#   ./bringup-check.sh [--no-keys] [--led-test] [--log FILE]
#
# Without --no-keys (or when not on a tty) the script asks you to press the
# keys while evtest grabs the input device, so key events are verified rather
# than only the input device presence.

set -u

TEST_KEYS=1
TEST_LED=0
LOGFILE=
KEY_WAIT=60

usage() {
	cat <<EOF
Usage: $0 [--no-keys] [--led-test] [--log FILE] [--key-wait SECONDS]

  --no-keys          skip the interactive evtest key-press test
  --led-test         run the AW3641E torch/flash hardware exercise
  --log FILE         also write the report to FILE
  --key-wait SECS    seconds to wait for key presses (default: $KEY_WAIT)
EOF
}

while [ $# -gt 0 ]; do
	case "$1" in
	--no-keys)
		TEST_KEYS=0
		;;
	--led-test)
		TEST_LED=1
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

is_int() {
	case "$1" in
	''|-) return 1 ;;
	-*) is_uint "${1#-}" ;;
	*) is_uint "$1" ;;
	esac
}

find_thermal_zone() {
	for z in /sys/class/thermal/thermal_zone*; do
		[ -r "$z/type" ] || continue
		[ "$(cat "$z/type" 2>/dev/null)" = "$1" ] && {
			echo "$z"
			return 0
		}
	done
	return 1
}

check_thermal_zone() {
	name=$1
	min=$2
	max=$3
	z=$(find_thermal_zone "$name")
	if [ -z "${z:-}" ]; then
		bad "thermal zone $name not registered"
		return
	fi
	t=$(cat "$z/temp" 2>/dev/null)
	if ! is_int "$t"; then
		bad "thermal zone $name: invalid temp '$t'"
		return
	fi
	if [ "$t" -lt "$min" ] || [ "$t" -gt "$max" ]; then
		bad "thermal zone $name: ${t}mC outside ${min}..${max}mC"
		return
	fi
	ok "thermal zone $name: ${t}mC"
}

# sysfs nvmem binary attributes cannot be lseeked and reject reads smaller
# than the device word size: read one block from offset 0 and drop the
# leading bytes via a second dd.
read_nvmem_at() {
	node=$1
	offset=$2
	len=$3
	dd if="$node" bs=$((offset + len)) count=1 2>/dev/null |
		dd bs=1 skip="$offset" count="$len" 2>/dev/null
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

	# Only channels 0 and 1 are wired on this board (NTC1 and NTC2).
	good=0
	vals=
	for ch in 0 1; do
		f="$dev/in_voltage${ch}_input"
		v=$(cat "$f" 2>/dev/null)
		if ! is_uint "$v" || [ "$v" -gt 1500 ]; then
			bad "AP AUXADC channel $ch invalid: '$v' (expected 0..1500 mV)"
			continue
		fi
		good=$((good + 1))
		vals="$vals ch${ch}=${v}mV"
	done
	[ "$good" -eq 2 ] &&
		ok "AP AUXADC NTC channels readable:$vals"
	check_thermal_zone ap-ntc-thermal -40000 125000
	check_thermal_zone ltepa-ntc-thermal -40000 125000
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

	# Channels consumed by mt6366-pmic-thermal: PMU die, VCORE, VPROC, VGPU.
	good=0
	vals=
	for spec in \
		in_temp3_raw:pmu \
		in_temp10_raw:vcore \
		in_temp11_raw:vproc \
		in_temp12_raw:vgpu; do
		f=${spec%%:*}
		label=${spec#*:}
		v=$(cat "$dev/$f" 2>/dev/null)
		if ! is_uint "$v" || [ "$v" -eq 0 ] || [ "$v" -gt 4095 ]; then
			bad "PMIC AUXADC $label raw invalid: '$v' ($f)"
			continue
		fi
		good=$((good + 1))
		vals="$vals ${label}=${v}"
	done
	[ "$good" -eq 4 ] &&
		ok "PMIC AUXADC thermal channels readable:$vals"

	efuse=
	for n in /sys/bus/nvmem/devices/mt6358-efuse*/nvmem; do
		[ -r "$n" ] || continue
		efuse=$n
		break
	done
	if [ -z "${efuse:-}" ]; then
		for n in /sys/bus/nvmem/devices/*/nvmem; do
			[ -r "$n" ] || continue
			of=$(readlink -f "${n%/nvmem}/of_node" 2>/dev/null ||
				readlink "${n%/nvmem}/of_node" 2>/dev/null)
			case "$of" in
			*11c10000*) continue ;;
			*efuse*) efuse=$n; break ;;
			esac
		done
	fi
	if [ -z "${efuse:-}" ]; then
		bad "MT6358 PMIC efuse nvmem device not found"
	else
		# Read only the 12-byte calibration cell at 0x40 (word size 2).
		hex=$(dd if="$efuse" bs=2 skip=32 count=6 2>/dev/null |
			od -An -tx1 | tr -d ' \n')
		if [ "${#hex}" -ne 24 ] || [ -z "$(printf '%s' "$hex" | tr -d '0f')" ]; then
			cali=$(dmesg 2>/dev/null |
				grep -m1 'MT6366 thermal cali: en=1' || true)
			if [ -n "$cali" ]; then
				ok "MT6358 PMIC efuse calibration consumed by PMIC thermal: ${cali#*: }"
			else
				bad "MT6358 PMIC efuse calibration read failed or blank at 0x40: '$hex'"
			fi
		else
			ok "MT6358 PMIC efuse calibration: $hex"
		fi
	fi

	check_thermal_zone pmic-pmu-thermal -40000 150000
	check_thermal_zone pmic-vcore-thermal -40000 150000
	check_thermal_zone pmic-vproc-thermal -40000 150000
	check_thermal_zone pmic-vgpu-thermal -40000 150000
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

	for spec in 76:4:socinfo-data1 80:4:socinfo-data2 420:16:lvts-calib; do
		oldifs=$IFS
		IFS=:
		# shellcheck disable=SC2086
		set -- $spec
		IFS=$oldifs
		offset=$1
		len=$2
		name=$3
		hex=$(read_nvmem_at "$node" "$offset" "$len" 2>/dev/null |
			od -An -tx1 | tr -d ' \n')
		if [ "${#hex}" -ne $((len * 2)) ] ||
			[ -z "$(printf '%s' "$hex" | tr -d '0f')" ]; then
			bad "efuse cell $name read failed or blank at $offset: '$hex'"
		else
			ok "efuse cell $name: $hex"
		fi
	done

	soc_id=$(cat /sys/devices/soc0/soc_id 2>/dev/null)
	family=$(cat /sys/devices/soc0/family 2>/dev/null)
	if [ "$soc_id" = "MT6789" ]; then
		ok "socinfo soc_id: $soc_id"
	else
		bad "socinfo soc_id: '$soc_id' (expected MT6789); check dmesg for mtk-socinfo"
	fi
	case "$family" in
	*"Helio G99"*) ok "socinfo family: $family" ;;
	*) bad "socinfo family: '$family' (expected MediaTek Helio G99)" ;;
	esac
}

check_led() {
	report ""
	report "== AW3641E LED flash/torch =="
	led=
	for d in /sys/class/leds/*; do
		[ -d "$d" ] || continue
		case "${d##*/}" in
		white:flash)
			led=$d
			break
			;;
		esac
	done
	if [ -z "${led:-}" ]; then
		for d in /sys/class/leds/*; do
			[ -d "$d" ] || continue
			case "${d##*/}" in
			*:flash) led=$d; break ;;
			esac
		done
	fi
	if [ -z "${led:-}" ]; then
		bad "LED flash class device not found (expected white:flash); check dmesg for leds-sgm3140"
		return
	fi
	ok "LED class device present: $led"

	for f in brightness flash_strobe flash_timeout max_flash_timeout \
		max_brightness; do
		if [ ! -e "$led/$f" ]; then
			bad "LED attribute missing: $f"
			return
		fi
	done
	ok "LED flash attributes present"

	max=$(cat "$led/max_flash_timeout" 2>/dev/null)
	if is_uint "$max" && [ "$max" -gt 0 ]; then
		ok "LED flash max timeout: ${max}us"
	else
		bad "LED flash max timeout invalid: '$max'"
	fi

	if [ "$TEST_LED" -ne 1 ]; then
		info "torch/flash not exercised; rerun with --led-test to pulse the LED"
		return
	fi
	if [ ! -w "$led/brightness" ] || [ ! -w "$led/flash_strobe" ]; then
		bad "LED sysfs attributes not writable (run as root?)"
		return
	fi
	if printf '1\n' > "$led/brightness" 2>/dev/null; then
		sleep 1
		printf '0\n' > "$led/brightness" 2>/dev/null
		val=$(cat "$led/brightness" 2>/dev/null)
		if [ "$val" = "0" ]; then
			ok "LED torch on/off cycle completed (verify it lit)"
		else
			bad "LED torch did not turn off (brightness='$val')"
		fi
	else
		bad "failed to enable LED torch"
	fi
	if printf '1\n' > "$led/flash_strobe" 2>/dev/null; then
		sleep 1
		state=$(cat "$led/flash_strobe" 2>/dev/null)
		if [ "$state" = "0" ]; then
			ok "LED flash strobe completed and cleared (verify pulse)"
		else
			bad "LED flash strobe did not clear (flash_strobe='$state')"
		fi
	else
		bad "failed to trigger LED flash strobe"
	fi
}

check_lvts() {
	report ""
	report "== MT6789 LVTS thermal =="
	good=0
	badz=0
	vals=
	for name in cpu0-thermal cpu1-thermal cpu2-thermal cpu3-thermal \
		cpu4-thermal cpu5-thermal cpu6-thermal cpu7-thermal \
		gpu1-thermal gpu2-thermal soc1-thermal soc2-thermal \
		md-thermal; do
		z=$(find_thermal_zone "$name")
		if [ -z "${z:-}" ]; then
			bad "LVTS thermal zone $name not registered"
			badz=$((badz + 1))
			continue
		fi
		t=$(cat "$z/temp" 2>/dev/null)
		if ! is_int "$t" || [ "$t" -lt -40000 ] || [ "$t" -gt 150000 ]; then
			bad "LVTS thermal zone $name invalid temp '$t'"
			badz=$((badz + 1))
			continue
		fi
		good=$((good + 1))
		vals="$vals ${name%=thermal}=${t}"
	done
	[ "$badz" -eq 0 ] && ok "LVTS $good zones readable:$vals"
}

check_cpufreq() {
	report ""
	report "== CPU DVFS (mtk-cpufreq-hw) =="
	for pol in policy0 policy6; do
		d=/sys/devices/system/cpu/cpufreq/$pol
		if [ ! -d "$d" ]; then
			bad "cpufreq $pol not present; check dmesg for cpufreq-hw"
			continue
		fi
		driver=$(cat "$d/scaling_driver" 2>/dev/null)
		freqs=$(cat "$d/scaling_available_frequencies" 2>/dev/null)
		cur=$(cat "$d/scaling_cur_freq" 2>/dev/null)
		if [ "$driver" != "mtk-cpufreq-hw" ]; then
			bad "cpufreq $pol driver is '$driver' (expected mtk-cpufreq-hw)"
			continue
		fi
		if [ -z "$freqs" ] || ! is_uint "$cur"; then
			bad "cpufreq $pol frequency table/current frequency unavailable"
			continue
		fi
		set -- $freqs
		n=$#
		min=$1
		max=$1
		for f in "$@"; do
			[ "$f" -lt "$min" ] && min=$f
			[ "$f" -gt "$max" ] && max=$f
		done
		ok "cpufreq $pol: driver=$driver freq=${cur}kHz range=${min}..${max}kHz ($n steps)"
	done
}

check_power() {
	report ""
	report "== Battery, charger and USB-C PD =="
	psy=/sys/class/power_supply/cw2217-battery
	if [ -d "$psy" ]; then
		v=$(cat "$psy/voltage_now" 2>/dev/null)
		i=$(cat "$psy/current_now" 2>/dev/null)
		cap=$(cat "$psy/capacity" 2>/dev/null)
		st=$(cat "$psy/status" 2>/dev/null)
		if is_int "$v" && is_int "$i" && is_uint "$cap"; then
			ok "fuel gauge cw2217-battery: ${v}uV ${i}uA ${cap}% status=${st}"
		else
			bad "fuel gauge cw2217-battery: invalid readings v='$v' i='$i' cap='$cap'"
		fi
	else
		bad "cw2217-battery power supply not registered"
	fi

	chg=
	for d in /sys/class/power_supply/*; do
		case "${d##*/}" in
		bq25890-charger*)
			chg=$d
			break
			;;
		esac
	done
	if [ -z "${chg:-}" ]; then
		bad "bq25890 charger power supply not registered"
	else
		model=$(cat "$chg/model_name" 2>/dev/null)
		manuf=$(cat "$chg/manufacturer" 2>/dev/null)
		online=$(cat "$chg/online" 2>/dev/null)
		st=$(cat "$chg/status" 2>/dev/null)
		if [ "$model" = "SC89601A" ] && [ "$manuf" = "Southchip" ]; then
			ok "charger ${chg##*/}: model=$model manufacturer=$manuf online=$online status=${st}"
		else
			bad "charger ${chg##*/}: unexpected model='$model' manufacturer='$manuf'"
		fi
	fi

	port=
	for d in /sys/class/typec/port*; do
		[ -d "$d" ] || continue
		port=$d
		break
	done
	if [ -z "${port:-}" ]; then
		bad "Type-C class port not registered (rt1711h/tcpci)"
	else
		pr=$(cat "$port/power_role" 2>/dev/null)
		dr=$(cat "$port/data_role" 2>/dev/null)
		if [ -n "$pr" ]; then
			ok "Type-C ${port##*/}: power_role=${pr} data_role=${dr:-unknown}"
		else
			bad "Type-C ${port##*/}: power_role unavailable"
		fi
	fi

	reg=
	for r in /sys/class/regulator/regulator.*; do
		[ -r "$r/name" ] || continue
		if [ "$(cat "$r/name" 2>/dev/null)" = "usb-otg-vbus" ]; then
			reg=$r
			break
		fi
	done
	if [ -n "${reg:-}" ]; then
		ok "USB OTG VBUS regulator present"
	else
		bad "usb-otg-vbus regulator not registered"
	fi
	info "physical check: plug USB-C charger, verify charger online=1/status=Charging and /sys/class/typec/port0"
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

	haptic_ev=$(find_event_dev regulator-haptic)
	if [ -z "${haptic_ev:-}" ]; then
		bad "regulator-haptic input device not found; check dmesg for regulator-haptic"
	else
		ok "haptic input device present: $haptic_ev"
		info "haptic check: trigger an FF effect on $haptic_ev (e.g. fftest) to verify vibration"
	fi
}

report "== Advan X1 bring-up peripheral check =="
report "kernel: $(uname -r) $(uname -v)"
report "date: $(date 2>/dev/null || echo unknown)"
[ "$(id -u 2>/dev/null || echo 0)" -eq 0 ] ||
	info "not running as root; evtest input access may be denied"

check_ap_auxadc
check_pmic_auxadc
check_lvts
check_efuse
check_led
check_cpufreq
check_power
check_inputs

report ""
report "Summary: $PASS passed, $FAIL failed, $SKIP skipped"
if [ "$FAIL" -ne 0 ]; then
	report "Relevant dmesg:"
	dmesg 2>/dev/null |
		grep -Ei 'auxadc|pmic-keys|mtk-pmic|keypad|efuse|mt6358|mtk-socinfo|thermal|sgm3140|led|lvts|cpufreq|haptic|bq25890|rt1711|cw2217|typec|charger|battery' |
		tail -n 40 | sed 's/^/  /'
	exit 1
fi
exit 0

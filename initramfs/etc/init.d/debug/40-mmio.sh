#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Dump MMIO registers listed in /etc/init.d/debug/mmio.conf (format:
# "name=address", '#' comments, addresses as for busybox devmem).
#
# For display bring-up the interesting window is pre-switch: the DSI,
# OVL and mutex registers then hold the kernel's live programming and
# can be compared against the bootloader values (captured by the
# instrumented kernel patches) and against the vendor driver's model.
#
# Requires CONFIG_DEVMEM=y and CONFIG_STRICT_DEVMEM=n (or the register
# range allowed), plus the busybox devmem applet. Degrades gracefully.
#
# Output: $RD_DEBUG_DIR/$RD_STAGE.mmio.txt

conf="/etc/init.d/debug/mmio.conf"
out="$RD_DEBUG_DIR/$RD_STAGE.mmio.txt"
{
	echo "== mmio at stage=$RD_STAGE =="
	if [ ! -r "$conf" ] || ! grep -qv '^#' "$conf"; then
		echo "no entries in $conf - add name=address pairs there"
		exit 0
	fi
	if [ ! -e /dev/mem ]; then
		echo "no /dev/mem (CONFIG_DEVMEM / CONFIG_STRICT_DEVMEM?)"
		exit 0
	fi
	command -v devmem >/dev/null 2>&1 || {
		echo "no devmem applet in busybox"
		exit 0
	}
	grep -v '^#' "$conf" | while IFS='=' read -r name addr; do
		[ -n "${addr:-}" ] || continue
		echo "$name ($addr): $(devmem "$addr" 32 2>&1)"
	done
} > "$out" 2>&1

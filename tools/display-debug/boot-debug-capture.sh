#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Persist the initramfs debug artifacts and mirror them into the journal.
#
# /run/boot-debug is tmpfs: it survives switch_root (by design) but not
# a reboot. This unit runs once the rootfs is mounted and
#   1. copies the artifacts to /var/lib/display-debug/<boot-id>/initramfs/
#   2. mirrors them into journald under the tag "boot-debug-initramfs",
#      so they are retrievable with `journalctl -t boot-debug-initramfs`
#      (and with persistent journal storage, they survive reboots).
#
# Install:
#   install -m 0755 boot-debug-capture.sh /usr/local/sbin/
#   install -m 0644 boot-debug-capture.service /etc/systemd/system/
#   systemctl enable boot-debug-capture.service

set -u

SRC=/run/boot-debug
DEST=/var/lib/display-debug

[ -d "$SRC" ] || exit 0

boot_id=$(cut -c1-8 /proc/sys/kernel/random/boot_id 2>/dev/null)
[ -n "${boot_id:-}" ] || boot_id=boot
dir="$DEST/$boot_id/initramfs"
mkdir -p "$dir"
cp -a "$SRC/." "$dir/" 2>/dev/null

# Mirror into the journal: kmsg itself is a tiny ring and cannot hold
# whole register/DRM dumps, journald is the durable channel for that.
if command -v systemd-cat >/dev/null 2>&1; then
	for f in "$dir"/*; do
		[ -f "$f" ] || continue
		{
			echo "===== $(basename "$f") ====="
			cat "$f"
		} | systemd-cat -t boot-debug-initramfs
	done
elif command -v logger >/dev/null 2>&1; then
	for f in "$dir"/*; do
		[ -f "$f" ] || continue
		while IFS= read -r line; do
			logger -t boot-debug-initramfs "$(basename "$f"): $line"
		done < "$f"
	done
fi

exit 0

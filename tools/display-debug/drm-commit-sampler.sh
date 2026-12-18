#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# DRM commit sampler - captures the plane formats and blend modes the
# compositor (KWin/Plasma) actually commits, by snapshotting the DRM
# atomic state whenever it changes.
#
# The initramfs hooks (rd.debug) only see fbcon; the premultiplied-
# blend question is decided by whatever KWin commits after it becomes
# DRM master. This script bridges that gap on the running rootfs.
#
# Artifacts:
#   /var/lib/display-debug/                 persistent storage
#     boot-<bootid>/                       one dir per boot
#       000.state, 001.state ...          distinct DRM states, in order
#       initramfs/                         copy of /run/boot-debug (if any)
#       dmesg.txt                          final ring snapshot
#
# Install (Gentoo rootfs):
#   install -m 0755 drm-commit-sampler.sh /usr/local/sbin/
#   install -m 0644 display-debug-sampler.service /etc/systemd/system/
#   systemctl enable display-debug-sampler.service
#
# Run manually at any time: drm-commit-sampler.sh

set -u

DEST=/var/lib/display-debug
STATE_GLOB='/sys/kernel/debug/dri/*/state'
POLL=2              # seconds between samples
MAX_STATES=16       # stop after this many distinct states
QUIET_AFTER=180     # give up if the compositor never commits (seconds)

mkdir -p "$DEST"
boot_id=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null | cut -c1-8)
[ -n "$boot_id" ] || boot_id=boot
dir="$DEST/$boot_id"
mkdir -p "$dir"

# Persist the initramfs artifacts from /run/boot-debug (tmpfs, lost on
# reboot) into this boot's directory.
if [ -d /run/boot-debug ]; then
	mkdir -p "$dir/initramfs"
	cp -a /run/boot-debug/. "$dir/initramfs/" 2>/dev/null
fi

# debugfs must be mounted to read the DRM state
if ! grep -q ' /sys/kernel/debug ' /proc/mounts; then
	mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null
fi

sig=""
n=0
elapsed=0

echo "sampler: waiting for DRM state changes -> $dir"
while [ "$elapsed" -lt $((QUIET_AFTER + 300)) ]; do
	cur=""
	for f in $STATE_GLOB; do
		[ -r "$f" ] && cur="$cur$(cat "$f")"
	done
	if [ -z "$cur" ]; then
		sleep "$POLL"
		elapsed=$((elapsed + POLL))
		continue
	fi
	if [ "$cur" != "$sig" ]; then
		sig="$cur"
		{
			echo "== $(date) sample $n =="
			for f in $STATE_GLOB; do
				[ -r "$f" ] || continue
				echo "--- $f ---"
				cat "$f"
			done
		} > "$dir/$(printf '%03d' "$n").state" 2>&1
		n=$((n + 1))
		elapsed=0
		[ "$n" -ge "$MAX_STATES" ] && break
	fi
	sleep "$POLL"
	elapsed=$((elapsed + POLL))
done

dmesg > "$dir/dmesg.txt" 2>&1
echo "sampler: captured $n distinct states in $dir"

#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Byte-level sample of what the framebuffer is actually being fed.
# For colour-format debugging this is the ground truth that no log can
# replace: the raw bytes prove the channel order the composer wrote, to
# be compared against what appears on the panel.
#
# Output: $RD_DEBUG_DIR/$RD_STAGE.fb0.txt

out="$RD_DEBUG_DIR/$RD_STAGE.fb0.txt"
{
	echo "== /dev/fb0 bytes at stage=$RD_STAGE =="
	if [ ! -e /dev/fb0 ]; then
		echo "no /dev/fb0"
		exit 0
	fi
	for f in bits_per_pixel stride virtual_size mode rotate; do
		echo "$f: $(cat "/sys/class/graphics/fb0/$f" 2>/dev/null)"
	done
	echo "--- first 512 bytes ---"
	dd if=/dev/fb0 bs=64 count=8 2>/dev/null | hexdump -C
} > "$out" 2>&1

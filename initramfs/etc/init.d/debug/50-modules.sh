#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Loaded-module and DRM device inventory at this boot stage.
#
# Output: $RD_DEBUG_DIR/$RD_STAGE.modules.txt

out="$RD_DEBUG_DIR/$RD_STAGE.modules.txt"
{
	echo "== modules at stage=$RD_STAGE =="
	cat /proc/modules
	echo "--- /dev/dri ---"
	ls -l /dev/dri 2>&1
	echo "--- /sys/class/drm ---"
	ls -l /sys/class/drm 2>&1
} > "$out" 2>&1

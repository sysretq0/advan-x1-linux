#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Capture the full DRM atomic state (CRTCs, planes, formats, blend modes)
# for every card at this boot stage. This is the ground truth for
# display bring-up: which DRM_FORMAT and pixel_blend_mode each plane is
# actually scanning out. Requires CONFIG_DEBUG_FS (mounted best-effort
# by /init when rd.debug is set) and CONFIG_DRM.
#
# Output: $RD_DEBUG_DIR/$RD_STAGE.drm-state.txt

out="$RD_DEBUG_DIR/$RD_STAGE.drm-state.txt"
{
	echo "== drm state at stage=$RD_STAGE =="
	echo "uname: $(uname -a)"
	for d in /sys/kernel/debug/dri/*; do
		[ -d "$d" ] || continue
		echo "--- $d/state ---"
		cat "$d/state" 2>&1
	done
	echo "--- connectors ---"
	for c in /sys/class/drm/card*-DSI* /sys/class/drm/card*-eDP* \
	         /sys/class/drm/card*-DSI-1; do
		[ -d "$c" ] || continue
		echo "$c: $(cat "$c/status" 2>/dev/null) enabled=$(cat "$c/enabled" 2>/dev/null)"
		echo "  modes:"
		sed 's/^/    /' "$c/modes" 2>/dev/null
	done
} > "$out" 2>&1

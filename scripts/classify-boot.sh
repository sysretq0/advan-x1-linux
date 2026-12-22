#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# classify-boot.sh - one countable row per boot in a journal/ramoops export.
#
# Usage: scripts/classify-boot.sh <log-file> [more-log-files...]
#
# Prints a header, then one tab-separated row per boot found in each file.
# A new boot starts at each "Linux version" line that is not an initramfs
# re-print of dmesg (boot-debug-initramfs lines are ignored).  A file with
# no "Linux version" line (e.g. a ramoops tail or a journal tail) is
# reported as a single partial boot with build stamp "unknown".
#
# Columns:
#   file            input file, as given
#   boot            boot index within the file, starting at 1
#   kernel_build    build stamp from the "Linux version" line, or unknown
#   ignore_unused   clk/pd/both/none/unknown, from the kernel command line
#   tps65132        fail if the -ENXIO registration failure is present,
#                   ok if DSI bound (bias supplier must have registered),
#                   unknown otherwise
#   dsi_bound       yes/no: "bound 14013000.dsi"
#   drm_initialized yes/no: "Initialized mediatek"
#   vblank_timeouts count of "vblank wait timed out"
#   iommu_faults    count of "mtk-iommu ... fault type="
#   sched_atomic    count of "scheduling while atomic"
set -euo pipefail

if [ $# -eq 0 ]; then
	echo "usage: $0 <log-file> [more-log-files...]" >&2
	exit 2
fi

printf 'file\tboot\tkernel_build\tignore_unused\ttps65132\tdsi_bound\tdrm_initialized\tvblank_timeouts\tiommu_faults\tsched_atomic\n'

for f in "$@"; do
	awk -v file="$f" '
	function flush(   iu, tps) {
		if (!started)
			return
		iu = "unknown"
		if (cmdline_seen) {
			if (clk_iu && pd_iu) iu = "both"
			else if (clk_iu) iu = "clk"
			else if (pd_iu) iu = "pd"
			else iu = "none"
		}
		if (tps_fail) tps = "fail"
		else if (dsi || drm || atomic) tps = "ok"
		else tps = "unknown"
		printf "%s\t%d\t%s\t%s\t%s\t%s\t%s\t%d\t%d\t%d\n", \
			file, boot, build, iu, tps, \
			(dsi ? "yes" : "no"), (drm ? "yes" : "no"), \
			vblank, iommu, sched
	}
	function reset() {
		build = "unknown"; cmdline_seen = 0; clk_iu = 0; pd_iu = 0
		tps_fail = 0; dsi = 0; drm = 0; atomic = 0; vblank = 0; iommu = 0; sched = 0
	}
	BEGIN { boot = 0; started = 0; reset() }
	/boot-debug-initramfs/ { next }
	/Linux version / {
		flush()
		boot++; started = 1; reset()
		# Build stamp: "#1 SMP PREEMPT_DYNAMIC Mon Dec 21 20:27:52 UTC 2026"
		if (match($0, /(Mon|Tue|Wed|Thu|Fri|Sat|Sun) [A-Z][a-z][a-z] [0-9]+ [0-9:]+ UTC [0-9]+/))
			build = substr($0, RSTART, RLENGTH)
		next
	}
	{
		# Lines before the first marker or "Linux version" are preamble
		# (e.g. "Booting Linux on physical CPU"), not a separate boot.
		if (!started && !/Kernel command line:|tps65132-outp register failed|lcd_bias_outp: failed|bound 14013000\.dsi|Initialized mediatek|vblank wait timed out|mtk-iommu.*fault type=|scheduling while atomic|mediatek-drm.*drm_atomic/)
			next
		if (!started) { boot = 1; started = 1 }
		if (/Kernel command line:/) {
			cmdline_seen = 1
			if (/clk_ignore_unused/) clk_iu = 1
			if (/pd_ignore_unused/) pd_iu = 1
		}
		if (/tps65132-outp register failed/ || \
		    /lcd_bias_outp: failed to get the current voltage/)
			tps_fail = 1
		if (/bound 14013000\.dsi/) dsi = 1
		if (/Initialized mediatek/) drm = 1
		if (/mediatek-drm.*drm_atomic/) atomic = 1
		if (/vblank wait timed out/) vblank++
		if (/mtk-iommu.*fault type=/) iommu++
		if (/scheduling while atomic/) sched++
	}
	END { flush() }
	' "$f"
done

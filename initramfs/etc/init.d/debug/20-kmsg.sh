#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Kernel ring-buffer snapshot at this boot stage. Valuable when the boot
# dies before journald starts: everything the kernel said about probe,
# DSI takeover, panel init and IOMMU up to this point is in here.
#
# Output: $RD_DEBUG_DIR/$RD_STAGE.dmesg.txt

dmesg > "$RD_DEBUG_DIR/$RD_STAGE.dmesg.txt" 2>&1

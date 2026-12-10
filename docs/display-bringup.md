# Advan X1 (MT6789) mainline display bring-up

Status as of 2026-12-11. This file records what is known, what was tried and
what is still unexplained so the work can continue from the evidence instead
of from guesses.

## Goal and setup

- Mainline Linux 7.4-rc6 + the MT6789 series, no CMDQ (`CONFIG_MTK_CMDQ=n`,
  the board DT has no GCE client region).
- Panel: Chipone ICNL9922C, 1080x2460, 4-lane DSI, VESA DSC 1.1, video burst
  mode, 60/90/120 Hz modes, backlight `disp_pwm0`, bias `tps65132` on i2c6.
- Pipeline from the DT graph:
  `OVL0 -> RDMA0 -> COLOR0 -> CCORR0 -> AAL0 -> GAMMA0 -> POSTMASK0 ->
  DITHER0 -> DSC0 -> DSI0 -> ICNL9922C`.
- The reference for register semantics:
  - vendor Android kernel source: `/work/android-kernel/mp01-kernel`
    (display: `drivers/gpu/drm/mediatek/mediatek_v2/`, platform data in
    `platform/mtk_drm_6789.c`),
  - the earlier out-of-tree port: `/work/mainline/advan-x1-mainline`
    (its `docs/hardware-status.md` claims this display was fully working
    with DSC 1.1 and 0 IOMMU faults; its patches are under
    `patches/06-display/` and were used only as a cross-check, never ported),
  - live register values read on the device.

## Current status

- `mediatek-drm` binds its master and registers a DRM device.
- The CRTC enable path completes: clocks, mutex, mmsys routing, every
  component configured and started, DSI powered on.
- Panel init commands now succeed and the backlight turns on - the screen is
  lit but **blank**.
- **No vblank/EOF interrupt is ever delivered**: the first commit waits for
  vblanks (times out after ~1.7 s) and for flip-done (10 s), then the boot
  stops before userspace.

## Established facts (from pstore logs)

1. Component bind order is fine: OVL, RDMA, COLOR, CCORR, AAL, GAMMA and DSI
   all bind; the master binds all of them.
2. Clock gates: every display gate in use reports *running*
   (`gate0=0xfe848040`, `gate1=0xfffffbfe`, bit=1 means gated).
   `rst0` (mmsys 0x700) = 0, `rst1` (0x704) = 0xffffffff - 0x700 is believed to
   be the MDP reset bank, not the DISP one.
3. Plane commit: `mtk-plane0: update vis=1 fb=62 addr=0xfe300000
   size=1080x2460 pitch=4320`; with the shadow path enabled the OVL layer
   registers read back the programmed address.
4. OVL state after enable: `INTEN=0x2` (FME_CPL), `INTSTA=0x7fe03d` -
   `FME_CPL` (bit 1) is **never set**, but `FME_UND` (bit 2, frame underrun)
   and many other status bits are. `SRC_CON` has the layer enable, layer 0
   address/size/pitch are valid.
5. DSI state after enable: `INTSTA=0x80005790` = BUSY (bit 31) +
   FRAME_DONE (bit 4) + BUFFER_UNDERRUN (bit 12) + INP_UNFINISH (bit 14).
   `VM_DONE` (bit 3) is never set. `START=1`, `MODE=3` (burst video),
   `PSCTRL=0x50438` (word count 1080, DSC selected), `SIZE_CON=0x99c0168`
   (360x2460), `TXRX=0x1007c` (4 lanes), `INTEN=0xb`.
6. **`DSI_CON_CTRL` (0x10) never reads back `DSI_EN` (bit 1)** even
   immediately after writing it, while START/MODE/PSCTRL/SIZE_CON writes do
   stick. It reads `0x1000000` (bit 24, `DSI_CM_MODE_WAIT_DATA_EVERY_LINE_EN`,
   probably left by the bootloader).
7. Mutex: `mtk_mutex_acquire()` times out (`could not acquire mutex 0`), but
   the register later shows `INT=0x1`, `SOF=0x41` (DSI0 | EOF) and
   `MOD0=0x167b7` - exactly the value the vendor driver has on this board.
8. RDMA0 is in relay mode (`GLOBAL_CON=0x101`, `MODE_MEMORY` bit 1 clear),
   memory path disabled (`MEM_CON=0`, address 0) - it is not a data source.
9. Before the IOMMU translation was made passthrough, a display master read
   faulted at fixed addresses (`0xfea41000`...) *before* any of this boot's
   buffers were mapped - i.e. a leftover bootloader display pipeline scanning
   a physical address. With `iommu.passthrough=1` the faults disappear but
   the vblank timeout stays, so the faults are a separate (also real)
   problem, not the cause of the missing vblank.
10. The framebuffer console takeover does a full modeset under `console_lock`,
    which hides all output; `fb.lockless_register_fb=1` makes it visible.
11. All three panel modes pass mode validation once the DSC compression
    ratio is accounted for (link rate ~708 Mbps/lane, panel `hs_rate`
    852 Mbps, PLL max 2 GHz).
12. The real DSC PPS words computed from `icnl9922c_dsc` match the values
    left in the DSC registers by the vendor boot (`PPS0=0xc8089`,
    `PPS1=0x2250200`), which validates the PPS packing.

## What was tried (in order)

1. **OVL had driver data but no of_match entry** - fixed; OVL binds.
2. **DSC link rate**: `mode_valid()`/`poweron()` used the uncompressed RGB888
   bpp, so every mode was `MODE_CLOCK_HIGH` and the PLL was asked for 2.02 G.
   Now the pixel clock is adjusted for compression (active compressed,
   porches kept, like msm's `dsi_adjust_pclk_for_compression()`).
3. **Shadow path** (`mtk_mmsys_driver_data.shadow_register = true`): makes
   the atomic flush apply plane configs directly instead of waiting for the
   OVL EOF IRQ. It worked (address readback matched) but did not produce
   vblanks. This is a workaround; the upstream-clean alternative is CMDQ.
4. **DSI command mode after engine reset**: the reset does not clear
   `DSI_MODE_CTRL`, so the first panel command inherited the bootloader's
   video mode and waited for `VM_DONE` before the stream existed. Fixed -
   panel init no longer times out.
5. **MIPI-TX PLL**: `usleep_range()` in `clk_ops.enable` runs under the CCF
   `enable_lock` spinlock ("scheduling while atomic") - replaced by
   `udelay()`.
6. **Real DSC encoder programming** (previously the DSC was left in bypass
   while the DSI expected a compressed stream): picture/slice geometry,
   chunk/buffer sizes, mode, shadow, OBUF switch and PPS words derived from
   `struct drm_dsc_config`, handed from the DSI host to the DSC component
   through the CRTC.
7. **OVL relay mode and bootloader cleanup** (from the old working port,
   re-verified against the vendor driver):
   - `DISP_OVL_FORCE_RELAY_MODE` (SRC_CON bit 8), `GCLAST_EN` and
     `OUTPUT_CLAMP` (DATAPATH_CON bits 24/26), `RDMA_BURST16_EN` (0x1f4
     bit 28), `GDRDY_PRD=0xffffffff`, RDMA GMC/FIFO thresholds
     (`0x03ff03ff`/`0x01200000`),
   - `DISP_OVL_BYPASS_SHADOW` (OVL_EN bit 22; the vendor OVL data says
     `support_shadow = false`, `need_bypass_shadow = true`),
   - halt an active bootloader splash scanout in `mtk_disp_ovl_probe()`.
8. **RDMA 10-bit input** (the MT6789 OVL sends 10-bit RGB to RDMA0
   regardless of panel bpc): `RDMA_RG_PIXEL_10_BIT` (GLOBAL_CON bit 3).
9. **DSI wait-fifo**: `DSI_CM_WAIT_FIFO_FULL_EN` (CON_CTRL bit 27), matching
   the vendor `need_wait_fifo = true`.

Items 1-5 are in the series; 6-9 are the newest patches (0055-0060) and have
never been booted.

## Ruled out

- Missing display clocks or clock gates (all running, DSI/OVL/RDMA/...
  gates verified).
- Power domains (DISP stays on).
- Component of_match / driver binding.
- Panel mode validity and DSC link-rate math.
- Panel init communication failure (fixed; backlight comes on).
- Mutex module table mismatch (MOD0 matches the vendor's live value).
- RDMA as a memory source (it is in relay, memory path off).

## Open anomalies and theories (ranked)

1. **DSI never raises EOF/VM_DONE although FRAME_DONE is pending, and
   `DSI_EN` does not read back.** The DSI may not actually be enabled:
   `DSI_EN` is not latched, `BUSY` is stuck and the data path underruns.
   Candidate causes worth checking next:
   - the DSI needs the D-PHY reset sequence (`DPHY_RESET`, CON_CTRL bit 2)
     and/or `MM_RST_SEL` in `DSI_DEBUG_SEL` as the vendor driver does,
   - a reset/clock-domain issue in the DSI block (the DSI reset is not in
     our DT at all; mt8183-style DTs give the DSI a mmsys reset),
   - `DSI_EN` may be self-clearing while the DSI is in an error state.
2. **OVL never completes a frame.** The old port's notes say the MT6789 OVL
   "never completes its first frame / OVL_FME_CPL_INT vblank" without
   `FORCE_RELAY_MODE`; that has now been implemented but not tested. If it
   still fails, check the OVL RDMA/underrun status and the SMI QoS.
3. **The vblank source may be wrong.** The OVL vblank callback is registered
   from the OVL IRQ; the vendor may use RDMA or the mutex SOF. If the OVL
   never raises its IRQ by design, the CRTC should get vblank from the block
   that actually signals frame end (mutex SOF=0x41 is alive).
4. **Leftover bootloader pipeline**: the fixed faulting IOVAs that do not
   follow this boot's allocations show a stale master. The OVL probe halt is
   a first mitigation; a full display reset (mmsys SW reset) may be needed.

## Useful next steps for a stronger model

- Decide whether MT6789 must use CMDQ for display (the vendor uses GCE +
  mutex; mainline supports it): if yes, add the GCE node/`gce-client-reg`
  and drop the `shadow_register` workaround.
- Resolve the `DSI_EN` readback anomaly before adding more pipeline work.
- Mine the old port's remaining display patches for register facts and
  re-verify each against `mediatek_v2`:
  `patches/06-display/0012` (OVL relay/COLOR/POSTMASK/DSI wait-fifo),
  `0014` (RDMA GMC/SRAM_CASCADE/OVL GMC+FIFO/DSI MM_RST_SEL),
  `0015` (poll CMD_DONE), `0005` (DSI + DSC), `0004` (pipeline).
- The old port's `docs/hardware-status.md` documents that this display and
  IOMMU did work on this board, so every difference from it is a candidate.

## Key files

- Series (source of truth for CI): `/work/mainline/advan-x1-linux/patches/mt6789-soc/`
  - `0052` DSI cmd mode after reset
  - `0053` MIPI-TX PLL no sleep
  - `0054` mmsys shadow register path (workaround)
  - `0055` pass the panel DSC config to the DSC component
  - `0056` program the hardware DSC encoder
  - `0057` head component internal background colour
  - `0058` OVL relay mode, GMC/FIFO, bypass shadow, probe halt
  - `0059` RDMA 10-bit input
  - `0060` DSI wait-fifo
- Local worktree: `/work/mainline/linux-display` (branch `display-redo-v2`).
- Vendor display driver: `/work/android-kernel/mp01-kernel/drivers/gpu/drm/mediatek/mediatek_v2/`
  (`mtk_dsi.c`, `mtk_disp_ovl.c`, `mtk_disp_rdma.c`, `mtk_disp_dsc.c`, `platform/mtk_drm_6789.c`).
- Old port: `/work/mainline/advan-x1-mainline/` (`patches/06-display/`, `docs/hardware-status.md`).

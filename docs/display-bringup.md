# Advan X1 (MT6789) mainline display bring-up

## Known issue — bring-up only

> Bring-up only: if bl2_ext initialises the display, a forced reset can
> leave it broken on the next boot. Not reproduced without bl2_ext
> display init.

Recorded as a known issue for the bring-up; do not fix it in the display
series.  Mainline `12a1df6c091` (`drm/mediatek: dsi: Force command mode in
mtk_dsi_poweron()`) handles a bootloader handing over DSI still in video
mode and mentions the same `failed to switch cmd mode` / `-62` errors seen
in earlier tests, so this may already be fixed upstream.  Rerun the
`sysrq` test after rebasing onto mainline; until then keep it as a known
issue.  See [`display-mainline-rework.md`](display-mainline-rework.md)
for the rework list.

## Current status (mainline-next, 41-patch display series)

On `mainline-next` display support is a 41-patch series in `patches/display/`:
five prep fixes, the display bindings, mmsys/mutex and mmsys clock support,
the DRM/KMS main path, the DDP/DSC components, DSI host, panel, MIPI-TX PHY,
I2C/PWM/SMI/IOMMU/GCE and TPS65132 support.  Its MT6789/Advan X1 DTS and
OF-graph wiring moved to the `arm64-dts` series (wave 2). The earlier 61
incremental `display-v2` patches and their fixups were folded into the
per-component patches that introduce the code; the full 1024-entry 12-bit
gamma LUT uses the MT8195 gamma data in `display/0028`.

The series was ported from `advan-x1-mainline` `mt6789-linux-v2` display
work and reshaped to mainline conventions: the removable vendor quirks
were deleted from the driver patches (no flag-gated dead code), the
minimal quirk set Q01/Q10/Q11/Q14 was folded in, and the cold-init and
suspend/resume display fixes (SMI 2x1 sub-commons, MMSYS/mutex restore,
DSI runtime PM and command sequencing, panel exit command, PWM double
buffering, TPS65132 I2C wakeup) were added.  See
[`docs/display-v2-port.md`](display-v2-port.md) for the exact mapping.

On the Advan X1 it boots the Gentoo f2fs rootfs to the **Plasma Mobile
desktop with correct colour** (software rendering, no GPU driver). The
earlier rainbow-colour issue was the gamma LUT size; the 2026-12-11
CPU-shadow-path investigation below is historical and superseded.

Current display setup:

- Register updates go through the **GCE/CMDQ** path (`CONFIG_MTK_CMDQ=y`):
  mmsys claims a GCE thread, every DDP component has a client register
  window and the display mutex supplies the stream-done event.
- OF-graph pipeline:
  `OVL0 -> RDMA0 -> COLOR0 -> CCORR0 -> AAL0 -> GAMMA0 -> POSTMASK0 ->
  DITHER0 -> DSC0 -> DSI0 -> ICNL9922C`.
- Panel: Chipone ICNL9922C, 1080x2460, 4-lane DSI, VESA DSC 1.1, video
  burst mode, 60/90/120 Hz modes, backlight `disp_pwm0`, bias `tps65132`
  on i2c6.
- MT6789 DDP behaviours are per-compatible match data; DSI holds its
  runtime-PM reference across its powered lifetime and takes over the
  bootloader stream deterministically.
- The series also carries the generic mutex/DRM probe deferrals, the I2C
  `vbus-supply` lookup fix and the IOMMU saved-state fix.

Remaining display suspend/resume and vendor-quirk differences are
deliberately deferred and listed in
[`docs/kernel.md`](kernel.md#deferred-absorption-from-advan-x1-mainline).

## Previous display-v2 update history (old 61-patch numbering; superseded)

Patch numbers in this history refer to the previous incremental 61-patch
series; those changes now live consolidated in the 34 patches of
`patches/display/` plus the DTS patch in `patches/arm64-dts/`.

- 2026-12-13 (`26e5a9b`): first 48-patch display series on the CPU
  shadow-register path (`CONFIG_MTK_CMDQ=n`, no GCE client regions); the
  on-device boot test was still pending.
- 2026-12-17 (`0d21f89`): rewrote the display series onto the GCE command
  queue. Added the MT6789 GCE binding, header and mailbox platform data,
  client register windows and stream-done event, dropped the
  `shadow_register` CPU-commit workaround, held the DSI runtime-PM
  reference and enabled `CONFIG_MTK_CMDQ`. Hardware-derived MT6789 data
  (D-PHY timing, RDMA GMC, DSC word counts, ULPS, takeover) was kept as
  SoC data rather than a command-queue workaround.
- 2026-12-17 (`bc6ef89`, `3ca0866`): upstream-convention cleanup. Converted
  the DDP pipeline to OF graph ports and dropped the hardcoded path array,
  connected postmask/dither/dsc in the board graph, replaced compatible
  checks with match data, gated DSI takeover/shadow behaviour on driver
  data and shared the MIPI-DPHY lane-control submodes.
- 2026-12-17 (`3320a47`, reverted by `05253e4`): tried a premultiplied OVL
  colour-format patch for the rainbow output; it was reverted and the
  colour investigation continued.
- 2026-12-17/18 review and safe-fix updates:
  - `53ab2ae`: applied shared review findings across the base series and
    refreshed docs; regenerated display patches on the updated base.
  - `a3a7ebc`: moved remaining MT6789 register quirks into named constants
    and per-SoC match data (`display/0056`); series at 56 patches.
  - `72bf5ee`: stricter panel binding constraints and DSI error-path
    cleanup.
  - `a2ae474`: prepended three generic fixes (mutex probe deferral, DRM
    probe deferral, I2C `vbus-supply` lookup); series at 59 patches.
  - `87785b4`: explicit IOMMU saved-state tracking, MT6789 SMI common init
    restore on resume and the mmsys software-reset bank; series at 60
    patches.
  - `f67213e`: added the deferred-absorption table to `docs/kernel.md`.
- 2026-12-18 (`4aa124a`): added `display/0061`, selecting the full
  1024-entry 12-bit gamma LUT (four 256-entry banks) to match the vendor
  `DISP_GAMMA_12BIT_LUT_SIZE`; this fixed the rainbow colours. Series at
  61 patches; confirmed boot to Plasma Mobile desktop with correct colour.
- 2026-12-18 (`5b645aa`, `6adf935`): folded in the final mainline-safe
  cleanup - standard pinctrl drive-strength scaling, MT6789 SMI common
  binding clocks, 15-bit `DSI_PS_WC`, atomic DSI `irq_data`,
  `phy_power_on()` checking and DSI host unregister on runtime-PM setup
  failure - plus patch bookkeeping and the deferred-quirk documentation.
- 2026-12-19 (`1b857e6`): PR #1 merged `display-v2` into `main`.

## Historical bring-up log (2026-12-11, CPU path — superseded)

The sections below are the original 2026-12-11 bring-up log from the CPU
shadow-register path before the GCE/CMDQ rewrite and gamma LUT fix. They
are kept for register evidence and diagnostic history, not as current
series status. In particular, statements below about no CMDQ/GCE, the
panel never showing kernel output, and the listed "next tests" describe
that superseded tree only.

Status as of 2026-12-11. This file records what is known, what was tried and
what is still unexplained so the work can continue from the evidence instead
of from guesses.

## Goal and setup

- **The adb device is the machine running the agent.** The phone dual-boots,
  and the agent's workspace lives on the same rootfs partition
  (`PARTLABEL=rootfs`, inner GPT at 1 MiB): `/work` and `/` are on the device
  being debugged. Never reboot it (no `adb reboot`) without the user's
  explicit consent - a reboot also kills the agent's own runtime, and the
  user is the one watching the panel.
- Mainline Linux (then based on 7.4-rc6) + the MT6789 series, no CMDQ
  (`CONFIG_MTK_CMDQ=n`, the board DT has no GCE client region).
- Panel: Chipone ICNL9922C, 1080x2460, 4-lane DSI, VESA DSC 1.1, video burst
  mode, 60/90/120 Hz modes, backlight `disp_pwm0`, bias `tps65132` on i2c6.
- Pipeline from the DT graph:
  `OVL0 -> RDMA0 -> COLOR0 -> CCORR0 -> AAL0 -> GAMMA0 -> POSTMASK0 ->
  DITHER0 -> DSC0 -> DSI0 -> ICNL9922C`.
- The reference for register semantics:
  - vendor Android kernel `mp01-kernel` (display:
    `drivers/gpu/drm/mediatek/mediatek_v2/`, platform data in
    `platform/mtk_drm_6789.c`),
  - the earlier out-of-tree port `advan-x1-mainline` (its
    `docs/hardware-status.md` claims this display was fully working with
    DSC 1.1 and 0 IOMMU faults; its patches under `patches/06-display/` were
    used only as a cross-check, never ported),
  - live register values read on the device.

## Historical status (2026-12-11 CPU path; superseded)

- `mediatek-drm` binds its master and registers a DRM device.
- The CRTC enable path completes: clocks, mutex, mmsys routing, every
  component configured and started, DSI powered on.
- Panel init commands now succeed and the backlight turns on - the screen is
  lit but shows only the U-Boot bootmenu frame (never kernel output).
- **The first commit gets no vblank**: it waits for vblanks (times out after
  ~1.7 s) and for flip-done (10 s). One build (`9c59b34`) then reached
  userspace with the OVL frame-completion IRQ firing, but two later boots of
  a nearly identical build hung at the same point - see the instrumented
  boot results below.
- **The panel never shows kernel output** (user observation, 2026-12-11):
  after booting mainline the screen keeps the U-Boot bootmenu background,
  and the forced green OVL background (`0066`, no layers, relay mode) did
  not appear either. The panel can display - it shows the bootloader frame -
  so the kernel's DSI stream is never accepted; it is not a plane-scanout
  problem.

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
   address/size/pitch are valid. Caveat: this status was not cleared first,
   so it may be the bootloader's leftovers rather than this boot's events.
5. DSI state after enable: `INTSTA=0x80005790` = BUSY (bit 31) +
   FRAME_DONE (bit 4) + BUFFER_UNDERRUN (bit 12) + INP_UNFINISH (bit 14).
   Caveat: `0x80005790` is identical to the pre-enable value, so these bits
   are very likely the bootloader's leftovers, not this boot's underrun.
   The instrumented boot shows the engine reset clears them
   (`INTSTA=0x80` afterwards). `VM_DONE` (bit 3) is never set.
   `START=1`, `MODE=3` (burst video),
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
10. **COLOR0 bypass start**: clear CM1/CM2 and write `COLOR_START |
    COLOR_OUT_SEL`, matching the vendor colour engine when no colour
    conversion is requested.

Items 1-5 are in the series; 6-10 are the newest patches (0055-0061), which
are part of the merged series now booting the Plasma Mobile desktop.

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

0. **RESOLVED - `DSI_EN` readback is a red herring.** The 2026-12-11
   instrumented boot (0062+0063) read `DSI_CON_CTRL=0x1000000` at power-on
   *before* the driver wrote it, while the bootloader's DSI was configured
   for video (`START=1`, `MODE=3`, `INTSTA=0x80005790`). Bit 1 read 0 there
   too, so it does not reflect the DSI's enable state on MT6789; drop the
   thread. The same boot shows `CON_CTRL` writes do land (wait-fifo bit 27
   set, `0x9000000`) and the shadow bypass works (`SHADOW=0x3`), so neither
   shadowing nor the enable/reset ordering explains anything. The engine
   reset also works: `INTSTA` went `0x80005790` -> `0x80`. `BUSY` (bit 31)
   stays set, but it was set in the bootloader's streaming state as well, so
   it is not evidence of an error either.
   What is left is that mutex 0 never grants (`EN=1`, `MUTEX` reads 0,
   `MOD0=0x167b7`, `SOF=0x41`, no `INT`). That is consistent with a missing
   DSI EOF, but this boot cannot say whether anything fails after the start:
   the RDMA/DSC dumps were taken before any frame of this boot and were not
   cleared (`INTSTA=0x4c`, `0x9`), so they are probably bootloader leftovers
   - there is no evidence yet that frames travel to the DSC/DSI input.
   Likewise there is no post-start underrun evidence: the old OVL/DSI
   values may be stale. The enable/reset ordering is also untested, not
   ruled out: `DSI_EN` cannot be read back, so it cannot be confirmed either
   way, and matching the vendor order (enable after poweron, reset only in
   the idle paths) is still a one-line test for a separate boot.
1. **Leftover bootloader pipeline (primary).** One boot ran the pipeline and
   two boots of the same code hung, which looks like a race at takeover
   rather than a missing register: a bootloader DSI still streaming at an
   arbitrary phase while the OVL is restarted fits the OVL `ABNORMAL_SOF`
   (a start of frame at the wrong moment) and the abnormal EOFs downstream.
   Fixed faulting IOVAs that do not follow this boot's allocations also show
   a stale master. Counterpoint: the old working port did *not* do a full
   teardown either - it halted OVL in probe and restored cold-start
   registers - but it ran with `CONFIG_MTK_CMDQ=y`, so its mutex path went
   through GCE and is not comparable to the CPU path. The OVL probe halt is
   only a partial mitigation (OVL only); DSI and the mutex are still live.
2. **OVL frame completion (reopened).** One boot showed the OVL raising
   `FME_CPL` continuously (`INTSTA=0x7fc003`, `INTEN=0x2`, `SRC_CON=0x101`,
   no `FME_UND`) and reached userspace, but two boots of nearly identical
   code hung with no OVL IRQ at all. One success against two failures
   cannot tell the hang rate, or whether the IRQ print rate-limiting
   matters. In the hung boots the OVL late dump has `ABNORMAL_SOF` only.
   The ~44 Hz OVL IRQ rate in the working boot is below the mode's 60 Hz
   and is a real timing signal, not noise (the driver already warns
   "HFP + HBP less than d-phy").
3. **The vblank source may be wrong.** The OVL vblank callback is registered
   from the OVL IRQ; the vendor may use RDMA or the mutex SOF. Deprioritized:
   switching vblank to the mutex SOF would produce a vblank without a
   picture and hide the real fault - but if the RDMA IRQ does arrive, using
   it as a diagnostic (not as the final source) would tell us whether the
   DDP is producing frames.

## Instrumented boot 2026-12-11 (0062+0063): results

Booted the CI image built from `25d2d07` (kernel `7.4.0-rc6-dirty`, AOSP
Clang 24) and pulled `console-ramoops-0`. The register dumps:

| Point | Value |
| :--- | :--- |
| DSI pre-enable (bootloader) | `CON_CTRL=0x1000000 MODE=0x3 START=0x1 INTSTA=0x80005790 DEBUG_SEL=0x200` |
| DSI post-enable | `CON_CTRL=0x9000000` (bit 27 set, bit 1 clear) |
| DSI post-bypass | `CON_CTRL=0x9000000 SHADOW=0x3` |
| DSI post-reset | `CON_CTRL=0x9000000 MODE=0x3 INTSTA=0x80` |
| DSI output enable | `CON_CTRL=0x9000000 START=0x1 MODE=0x3 INTSTA=0x80000080 INTEN=0xb PSCTRL=0x50438 SIZE=0x99c0168` |
| OVL start | `EN=0x400001 INTEN=0x0 INTSTA=0x0 SRC_CON=0x100 DATAPATH=0x7000001` |
| RDMA start | `GLOBAL_CON=0x109 INTSTA=0x4c INTEN=0x0 FIFO_CON=0x8bf6085f` |
| DSC start | `CON=0x10001 INTSTA=0x9 INTEN=0x0 MODE=0x10101` |
| Mutex acquire (timeout) | `EN=0x1 MUTEX=0x0 MOD0=0x167b7 SOF=0x41 GINTEN=0x0 GINTSTA=0x10001 CFG=0x0` |

Second instrumented boot (`9c59b34`, clear-first + IRQ logging): the OVL
raises `FME_CPL` continuously (`INTSTA=0x7fc003`, `INTEN=0x2`,
`SRC_CON=0x101`, no `FME_UND`) and userspace (systemd) starts; no vblank or
flip-done timeout appears. Mutex 0 still times out during the later hotplug
modeset (`MUTEX` reads 0). The 32 KB pstore ring wrapped and is dominated by
the OVL IRQ lines, so the 1.8 s late dump was overwritten - the next TEMP
patch rate-limits that print so the early dumps survive.

Third and fourth boots (`4ebed8b`, rate-limited logging): both **hung** -
no OVL IRQ at all, vblank timeout at 1.69 s, flip-done/commit timeout at
12 s. The 2.1 s late dump shows real post-clear statuses: OVL `INTSTA=0x2000`
(`ABNORMAL_SOF` only; layer 0 enabled, layer 1 still holds the bootloader
address `0xfea41000` but is disabled in `SRC_CON`), RDMA `INTSTA=0xf`
(`REG_UPDATE|FRAME_START|FRAME_END|EOF_ABNORMAL`), DSC `INTSTA=0x8`
(abnormal EOF), DSI `INTSTA=0x80005790`, mutex still not granted.

The DSI value is the bootloader's `0x80005790` again. It was initially
dismissed as normal streaming state, but the working-case reference below
(`0x80000790`) disproves that: bit 12 is `BUFFER_UNDERRUN` and bit 14 is
`INP_UNFINISH` (vendor names), and the working boot clears both while the
hung boot has both. The bootloader shows them too, so they mean "the DSI
input is not keeping up", not "the DSI is disabled". The panel-init burst
is ~46 CMD_DONE IRQs (`INTSTA=0x82`) for ~21 DSI commands in the mainline
panel driver, i.e. roughly one IRQ per command - likely normal.

Boot outcomes so far are not consistent: `9c59b34` (clear-first, per-frame
IRQ logging) reached userspace with OVL `FME_CPL` firing, while `4ebed8b`
(the same code with the IRQ print rate-limited) hung twice. Either the
outcome is timing-dependent or the logging change matters; there is not
enough data to tell. The real discriminators in the hung boots are the OVL
`ABNORMAL_SOF` and the two `EOF_ABNORMAL` flags (RDMA bit 3, DSC bit 3),
which are consistent with a takeover race.

## Baseline and DSI timing diff 2026-12-11 (`d306bce`)

Five boots of the same flashed image (first-occurrence logging, timing dump):

| Boot | Outcome |
| :--- | :--- |
| 1 | **hang**: no OVL IRQ, vblank timeout 1.69 s, commit timeout 12 s |
| 2-5 | reached systemd (userspace), no timeout |

So the hang rate is 1/5 (~20%, with a wide interval at this sample size).
Successful boots keep systemd running, and systemd-pstore consumes the
early pstore log at ~2.7 s: only a ~7.7 KB tail is left. Successful boots
are therefore classified by "systemd-journald started", not by the absence
of timeout lines. Hung boots keep the full log.

DSI timing, bootloader (pre-enable) vs driver (late dump, boot 1):

| Register | Bootloader | Driver |
| :--- | :--- | :--- |
| `HSA_WC` | `0x8` | `0x2` |
| `HBP_WC` | `0x1c` | `0x1a` |
| `HFP_WC` | `0x24` | `0x30` |
| `VSA/VBP/VFP/VACT` | `4/0x20/0xa0c/0x99c` | identical |
| `PHY_TIMECON0` | `0x90f0808` | `0x80a0706` |
| `PHY_TIMECON1` | `0xf2d0d24` | `0xd180816` |
| `PHY_TIMECON2` | `0x81f0103` | `0x6180100` |
| `PHY_TIMECON3` | `0xe0f07` | `0xc0e06` |

The vertical timing is identical, so the mode is right. The horizontal byte
counts differ by a few bytes (the two sides are consistent with different
formula paths) and the PHY timing is data-rate dependent (the driver's is
faster). The porch warning is not a transcription error: with the driver
values `HFP+HBP = 74` bytes vs `(lpx+hs_prep+hs_zero+hs_exit+3)*lanes+delta
= 170`; with the bootloader's own values `HFP+HBP = 64` vs `210`. Even the
known-good bootloader timing cannot satisfy the constraint, so matching it
cannot fix the ~44 Hz. No timing change was made: it is inherent to this
panel's very small porches at this DSI rate.

## Deterministic DSI takeover (`0064`)

The next one-change boot is `0064` (linux-display `ca03643ad`): at power-on
the DSI stops the bootloader stream, polls `!BUSY` (50 ms timeout, result
logged), masks and clears `INTEN`/`INTSTA`, then resets the engine and the
D-PHY before enabling. Booted 5x after this section was written.

## Solid-colour test (`0065`)

The DSC-vs-DSI mismatch (#0051) is stale: the live `DSC_CON=0x10001` is
`DSC_UFOE_SEL|DSC_EN`, not `DSC_BYPASS` (bit 4), so the DSC is not bypassed.
The old working port also used the same DSC-based DSI path.

Successful boots only keep a ~7.7 KB pstore tail: systemd-pstore consumes
the early log at ~2.7 s, and the rootfs pstore/journal archives contain no
recent logs, so no working-case register dump was available. `0065` moves
the late dump to 5 s (after that consumption) and, at the dump, disables
all OVL layers and forces a green background through relay mode. A visible
green screen proves the downstream RDMA/DSC/DSI/panel path works; a black
screen means it does not. The plane scanout (address/format/alpha) is a
separate question only if green appears. `0066` re-applies the override
after every layer-0 enable so the green covers the whole boot instead of
the window after the 5 s dump.

## Working-case reference (successful boot, 5 s dump of `0065`)

The first successful boot whose register dump survived systemd-pstore:

| Block | Value at ~5.35 s |
| :--- | :--- |
| OVL | `EN=0x400001 INTEN=0x2 INTSTA=0x7fc001 SRC_CON=0x101 DATAPATH=0x7000001 ROI=0x99c0438` |
| OVL layer0 | `CON=0x8030ff ADDR=0xfe000000 SIZE=0x99c0438` |
| OVL layer1 | `CON=0x21ff ADDR=0xfea41000` (bootloader address, disabled) |
| RDMA | `GLOBAL_CON=0x109 INTSTA=0x27 INTEN=0x0 FIFO_CON=0x8bf6085f` |
| DSC | `CON=0x10001 INTSTA=0x1` (`DSC_DONE`) `INTEN=0x0 MODE=0x10101` |
| DSI | `CON_CTRL=0x9000000 START=0x1 MODE=0x3 INTSTA=0x80000790 INTEN=0xb PSCTRL=0x50438 SIZE=0x99c0168 DEBUG_SEL=0x600 SHADOW=0x3` |
| Mutex | `EN=0x1 MUTEX=0x0 MOD0=0x167b7 SOF0=0x41 GINTEN=0x0 GINTSTA=0x10001 CFG=0x0` |

So in the working case the DSC completes (`DSC_DONE`), the DSI has no
underrun/input-unfinished bits, and the mutex still never grants. The OVL
layer-0 address is `0xfe000000` here; it must be compared against the
same boot's framebuffer address (the plane commit log line) before
concluding anything - they were `0xfe300000` in another boot.

## Visual result (2026-12-11, user observation)

- The screen shows the **U-Boot bootmenu background** after the kernel
  takes over - no kernel console text, no green from the forced OVL
  background. The U-Boot menu entries are `Boot Android`, `Boot Mainline`,
  `Boot UEFI`, `Loki Firmware`, `USB Fastboot Mode`, `USB Serial Console`,
  `Switch Slot`, `Reboot`, `Power Off` (`include/configs/mt6789.h` in
  loki-uboot).
- Implication: the panel, DSI PHY and lanes work in U-Boot, and the panel
  simply keeps the last valid frame. The kernel never delivers a stream the
  panel accepts - consistent with the DSC abnormal EOF and the DSI
  `BUFFER_UNDERRUN|INP_UNFINISH` bits. Plane scanout is ruled out (the green
  test had no layers at all).

## Handoff notes

This file is the handoff artifact: read the instrumented boot results above
before touching the display patches. The TEMP instrumentation patch is
`patches/mt6789-soc/0063` (debug only; drop it before submission). It clears
OVL/RDMA/DSC/DSI `INTSTA` before start, dumps every block plus the mutex
5 s after enable, logs the first occurrence (with a ktime timestamp) of
each OVL/RDMA/DSI status bit and each DSC status bit seen in the late dump,
and dumps the DSI timing/PHY registers both pre-enable (bootloader values,
each read logged before it happens) and in the late dump (driver values).
`0064` adds the deterministic DSI takeover. The local worktree used for that
test (`linux-display`, branch `display-redo-v2`) was at the same historical
state.

Conclusions:

- `DSI_EN` (bit 1) is not a usable readback on MT6789: it is 0 even in the
  bootloader's configured video state, and never reads 1 afterwards. Writes
  to `CON_CTRL` do land (wait-fifo bit), the shadow bypass works, and the
  engine reset clears the status flags except `BUSY`. The readback can
  neither confirm nor refute the enable/reset ordering.
- `BUSY` and DSI `INTSTA=0x80005790` are not discriminative: both appear in
  the bootloader's streaming state and again after our start. They are not
  failure evidence.
- Mutex 0 is not held by the bootloader - `MUTEX` reads 0 and `EN` is ours -
  it never gets a grant event, which is consistent with the DSI not reaching
  the EOF the mutex waits for.
- RDMA `INTSTA=0xf` (`REG_UPDATE|FRAME_START|FRAME_END|EOF_ABNORMAL`) and DSC
  `INTSTA=0x8` (abnormal EOF) are real post-clear values in the hung boots:
  the first frame ends abnormally somewhere between the RDMA and the DSC,
  but this does not show which block failed first.
- OVL `ABNORMAL_SOF` (bit 13) is latched in the hung boots; the one working
  boot had OVL `FME_CPL` at ~44 Hz.
- The panel shows the U-Boot frame, never kernel output - even with a forced
  green OVL background and no layers. The panel is fine; the kernel's DSI
  stream is not accepted. Next one-change test: drop/bypass the DSC and run
  the DSI as plain RGB888 (PS_SEL=3, PS_WC=3240), which separates the DSC
  data path from the DSI/PHY timing.

## Historical next tests (2026-12-11; superseded)

Run in order, one change per boot, with a stop point after step 4.

1. **Instrumentation only, no behaviour changes** (this build): bootloader
   DSI timing/PHY dump pre-enable, first-occurrence timestamps per status
   bit, theory 2 reopened above.
2. **Baseline.** Boot that image 3-5 times and record how many hang. Without
   a rate, later changes cannot be judged. Done: 1 hang / 5 boots.
3. **Fix the DSI timing.** Diff the driver's values against the bootloader's
   and correct the mismatch behind the ~44 Hz. Boot a few times again. Done:
   no mismatch to correct - even the bootloader's timing violates the porch
   constraint, so no change was made (see the timing diff above).
4. **Make the takeover deterministic.** Stop the DSI at power-on, wait for
   `!BUSY`, clear `INTEN`/`INTSTA`, then engine + D-PHY reset. Boot 3-5
   times; if possible also try skipping display init in LK (the cleanest
   test). This needs the MT6789 mmsys reset offset (the mainline MT6789
   mmsys data has no `sw0_rst_offset`, so the DT has no DSI/mmsys reset
   today).

**Checkpoint after step 4:** if the hang rate is about zero, drop the TEMP
patch and bisect 0055-0061 for upstream-quality patches. If it still hangs,
try the CMDQ route (GCE node, drop the shadow workaround) with a fixed
budget; if that does not work, stay on the old tree without guilt.

5. **Vendor DSI enable order** (one-line boot), only if hangs persist.

Use stock-Android MMIO only if step 3 leaves a question the bootloader dump
cannot answer (per-mode timings, which reset bank is DISP). Start with the
clock-gate check and the log-before-read pattern.

Process note: 0055-0061 have never been booted individually. If the next boot
fails it will not be clear which patch caused it; bisecting that set, or
booting them one at a time, is worth the extra boots. A debugfs dump of the
full display register space would also give far more per boot than the
pstore prints.

## Historical next steps (2026-12-11; superseded)

- Decide whether MT6789 must use CMDQ for display (the vendor uses GCE +
  mutex; mainline supports it): if yes, add the GCE node/`gce-client-reg`
  and drop the `shadow_register` workaround. Note the old working port ran
  with `CONFIG_MTK_CMDQ=y`, so its mutex/vblank behaviour is not comparable
  with the current CPU path.
- Mine the old port's remaining display patches for register facts and
  re-verify each against `mediatek_v2`:
  `patches/06-display/0012` (OVL relay/COLOR/POSTMASK/DSI wait-fifo),
  `0014` (RDMA GMC/SRAM_CASCADE/OVL GMC+FIFO/DSI MM_RST_SEL),
  `0015` (poll CMD_DONE), `0005` (DSI + DSC), `0004` (pipeline).
- The old port's `docs/hardware-status.md` documents that this display and
  IOMMU did work on this board, so every difference from it is a candidate.

## Key files (current tree)

- Display series: `patches/display/` (34 patches; cover letter at
  `patches/display/0000-cover-letter.patch`; the series is listed in
  `patches/series`, cover letters are not applied).  The DTS patch is in
  `patches/arm64-dts/`.
- Final DTS snapshot: `dts/mt6789.dtsi` and `dts/mt6789-advan-x1.dts`.
- Series status, deferred quirks and base-commit notes: [`docs/kernel.md`](kernel.md).
- Display debug tooling: `tools/display-debug/` and
  `initramfs/etc/init.d/debug/` (documented in `tools/display-debug/README.md`).
- Hardware register model reference used during bring-up: vendor
  `mp01-kernel` under `drivers/gpu/drm/mediatek/mediatek_v2/`; the old
  `advan-x1-mainline` tree is only a historical cross-check, with its
  deferred details recorded in `docs/kernel.md`.

The absolute paths and old patch numbers (`0052`-`0061` from the old
`mt6789-soc` staging series and the `display-redo-v2` worktree) mentioned in
the historical sections above belong to the 2026-12-11 test-device workspace;
the current source of truth is this repository.

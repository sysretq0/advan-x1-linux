# Advan X1 (MT6789) display

History of the bring-up is in Git.  Open work is in [`TODO.md`](TODO.md);
test steps are in [`testing.md`](testing.md).

## Known issue — s2idle resume blank screen (parked)

> After `s2idle` suspend/resume the display consistently fails to re-init and
> ends up with a gray blank screen, both with and without `bl2_ext` display
> init.  The
> console shows `vblank wait timed out` on
> CRTC0, then `mtk-smi-larb 14003000.smi: sleep ctrl is not ready(0x1).`,
> then `mediatek-disp-ovl 14005000.ovl: Failed to enable power domain: -22`.

This is parked as a known issue.  The pre-refactor `advan-x1-mainline` tree
had MT6789 shadow-bypass and cold-start restore patches that are not in the
current fallback-compatible display series; no fix is carried on
`rework/foundation` for this issue yet.

## Known issue — bring-up only

> Intermittent display-init failure at boot when booted after stock `bl2_ext`
> display init; boot without `bl2_ext` display init or after a full cold
> display init always succeeds.  A patched `bl2_ext` avoids the failure.  A forced
> reset after `bl2_ext` display init can also leave the display broken on the
> next boot.

The production boot chain is not meant to initialise the display from
`bl2_ext`.  Tried without success on `fix/merge-blockers`:

- Q10 restore (`test/q10`).
- Q10 restore with the DSI data rate forced back to 852 MHz (`test/handover-852`).
- TPS65132 GPIO108/109 `output-high` pinctrl on top of that (`test/handover-852`).

Restoring the DISP power-domain clocks is untested: adding the `mmsys`
clocks creates a dependency loop because `mmsys` has
`power-domains = <&spm MT6789_POWER_DOMAIN_DISP>` in this tree.  The failure
looks like a timing race, since the fuller older series is stable.

Mainline `12a1df6c091` (force DSI command mode at power-on) is in the current
base.

## Status

Base: `a79543c10b2022bbe6bc557a4c2f945f3b959e9e`.
`patches/display/` holds 30 patches; the DT half is in `patches/arm64-dts/`.

- Board boots to the Plasma Mobile desktop on the rebased series; screen
  off/on works (board reports).
- PHY without the bootloader PLL handover: tested with `bl2_ext` display
  init on and off.
- Static TV: unchanged by the PHY work, still open.
- DISP bus protection (`pmdomain/0005`): masks and offsets checked against
  vendor `scpsys.h` / `mtk-scpsys-mt6789.c`; suspend behaviour untested.
- Fallback compatibles replace the OVL, COLOR, CCORR, GAMMA, AAL, DITHER,
  POSTMASK, DSC, PWM and I2C driver patches.  RDMA keeps its own data
  (`fifo_size=48992`).

## Setup

- Pipeline:
  `OVL0 -> RDMA0 -> COLOR0 -> CCORR0 -> AAL0 -> GAMMA0 -> POSTMASK0 ->
  DITHER0 -> DSC0 -> DSI0 -> ICNL9922C`.
- Register updates go through GCE/CMDQ (`CONFIG_MTK_CMDQ=y`).
- Panel: Chipone ICNL9922C, 1080x2460, 4-lane DSI, VESA DSC 1.1, video burst
  mode, 60/90/120 Hz, backlight `disp_pwm0`, bias TPS65132 on i2c6.
- Debug tooling: `tools/display-debug/` and `initramfs/etc/init.d/debug/`.
- Hardware references: vendor `mp01-kernel`
  (`drivers/gpu/drm/mediatek/mediatek_v2/`) and `mt6789-linux-v2`.

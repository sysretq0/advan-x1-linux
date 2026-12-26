# Advan X1 (MT6789) display

History of the bring-up is in Git.  Open work is in [`TODO.md`](TODO.md);
test steps are in [`testing.md`](testing.md).

## Known issue — bring-up only

> Bring-up only: if bl2_ext initialises the display, a forced reset can
> leave it broken on the next boot. Not reproduced without bl2_ext
> display init.

The production boot chain is not meant to initialise the display from
`bl2_ext`.  Mainline `12a1df6c091` (force DSI command mode at power-on) is in
the current base; a retest result for this issue is not recorded.

## Status

Base: `a79543c10b2022bbe6bc557a4c2f945f3b959e9e`.
`patches/display/` holds 33 patches; the DT half is in `patches/arm64-dts/`.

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

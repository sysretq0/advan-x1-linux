# Display port from advan-x1-mainline mt6789-linux-v2

The display series on `rework/phase3-quirks` was ported against the
`mt6789-linux-v2` display topic (based on `a79543c10b20`), reshaped to
mainline conventions and kept on this repository's pinned base
`292ac9b693fa` (Linux v7.4-rc6).

Both series were applied to local kernel checkouts at their pinned bases
and the resulting trees diffed file by file to separate display deltas
from base drift between v7.4-rc6 and the later v2 baseline.  The ported
series applies cleanly to v7.4-rc6; `scripts/series-lint` reports OK for
all 22 series and 133 patches.  No cross compiler or board was available
for a build or hardware test of this revision.

## Quirk removals adopted from v2

The minimal quirk result (Q01+Q10+Q11+Q14) is folded in and the removed
quirks are deleted from the driver patches rather than left as
flag-gated dead code:

| Quirk | Old location | Port result |
| :--- | :--- | :--- |
| Q01 | `display/0020` bgclr head force | Kept as a generic topology patch, `display/0005` (head internal, later components external) |
| Q02 | `display/0020` DSC OBUF/force-commit | Removed from `display/0023` |
| Q03 | `display/0020` dither bypass/postmask DRAM | Removed from `display/0023` |
| Q04 | `display/0021` OVL relay/golden/shadow/probe halt | Removed from `display/0024`; standard OVL start/stop/probe |
| Q05 | `display/0022` RDMA shadow/soft-reset/zero threshold/golden/10-bit | Removed from `display/0025`; standard RDMA shadow/threshold |
| Q06 | `display/0023`-`0026` colour/ccorr/gamma/aal bypass/relay | Removed from `display/0026`-`0029`; gamma reuses `mt8195_gamma_driver_data` (1024-entry 12-bit LUT) |
| Q07 | `display/0029` DSI bootloader takeover | Removed from `display/0033` |
| Q08 | `display/0027`/`0029` ULPS lane isolation submodes | Removed from PHY and DSI patches (`display/0030`, `display/0033`) |
| Q09 | `display/0029` DSI vendor timing/FIFO/MM reset/EOT/shadow/poll quirks | Removed from `display/0033`; MT6789 DSI data is the standard shadow/size set |
| Q10 | `display/0027` PHY locked-PLL busy-wait | Kept in `display/0030` |
| Q11 | `display/0004` IOMMU saved-state restore | Kept as prep fix `display/0004` |
| Q12 | `display/0032` SMI skip mask/common init | Replaced by upstream-shaped 2x1 sub-common support in `display/0037`/`0038` |
| Q13 | `display/0003`/`0030` I2C vbus lookup + `dma_sync=1` | Vbus lookup fix kept in `display/0003`; `dma_sync=0` in `display/0035` |
| Q14 | `display/0028` panel reset/delay timing | Kept in `display/0031` |

## Cold display / suspend-resume components ported

- `display/0005` programs the DDP background-colour input by pipeline
  topology (mainline-shaped replacement for the Q01 head force).
- `display/0009` restores MT6789 MMSYS MISC/SODI/EMI configuration when
  OVL0 -> RDMA0 is connected after DISP power-domain loss.
- `display/0012` sets the MT6789 DSI0 mutex module bit on DSI0
  add/remove (`need_dsi_mod`).
- `display/0032` sends the panel 0xac 0x0a 0x00 exit command before
  Display Off in unprepare.
- `display/0033` adds the MT6789 DSI host with standard upstream
  shadow, size and command-mode semantics; `display/0034` enables
  runtime PM, checks `phy_power_on()`, restores synchronously on
  poweroff, clears DSI_INTSTA on command-mode switch/start, and only
  switches to command mode during poweroff when the controller is not
  already in command mode.
- `display/0035` uses `dma_sync = 0` for the MT6789 I2C controller.
- `display/0036` uses `mt8183_pwm_data` (double buffering disabled via
  DISP_PWM_DEBUG) so the backlight duty cycle does not depend on a
  MUTEX0 SOF strobe after DISP domain cycles.
- `display/0037`/`0038` add MT6789 SMI data and 2x1 sub-common support
  (two upstream suppliers, optional gals1 clock, sub-common resume init
  and larb `cmd_thrt_con` 0x370256); the arm64-dts display patch wires
  the SMI common to both sub-commons and gives the sub-commons gals1.
- `display/0040` ports the TPS65132 enable-GPIO sync and bounded I2C
  wakeup poll; the arm64-dts display patch marks both bias rails
  `regulator-boot-on`.

## Not ported

The v2 cold-start register-restore patches (v2 `drm/0016` and
`drm/0017`) are disabled infrastructure there (`force_relay_mode`,
`postmask_ext_cfg` and `mt6789_cold_start` all false; no MT6789 path
runs).  They were left out rather than carrying dead flag-gated code.
The v2 PHY ULPS `set_mode` submodes are likewise not carried; the DSI
match data does not request them.  The v2 IOMMU binding rename
(`mt6789-iommu-mm`) is outside the display fix scope and was not
changed.

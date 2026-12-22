# TPS65132 probe-failure test candidates

Test inputs only. These patches do not modify `patches/` or
`patches/series`, are not proposed upstream changes as-is, and carry no
`Signed-off-by` by instruction. Patch identity: CoreShift
<324514544+sysretq0@users.noreply.github.com>.

Datasheet not checked: no TPS65132 datasheet was found locally, so every
chip-behaviour statement below is the old tree's recorded claim or a
hypothesis, not a datasheet fact.

## Failure being tested

The `quirks=all` control mostly fails cold boot with
`lcd_bias_outp: failed to get the current voltage: -ENXIO` and
`tps65132 2-003e: regulator tps65132-outp register failed: -6`; DSI then
never binds. Tester-reported rate 10 fails to 1 success; see
`docs/display-quirk-board-results.md`. `docs/kernel.md:155` (cited as
line 136 in an older revision) records the deferred old-tree item
"TPS65132 wakeup and board bias defaults" for exactly a bias left
disabled by the bootloader. Cause is **unproven**: hypothesis is the
chip does not ACK I2C while enable GPIOs 108/109 are low.

## Old tree, three mechanisms separately

Predecessor tree `advan-x1-mainline`,
`patches/04-peripherals/0023-regulator-tps65132-Ensure-I2C-wakeup-and-sync-enable.patch`,
plus board nodes in `patches/07-dts/0003-...-board-device-tree.patch`
(`lcd_bias` with `regulator-boot-on` on both rails and
`pinctrl-0 = <&lcd_bias_pins>`; `lcd_bias_pins` muxes GPIO108/109 with
`output-high`):

1. **Probe-entry wake wait.** `usleep_range(10000, 12000)` at the start
   of `tps65132_probe()`, so enables asserted by pinctrl immediately
   before probe have time to wake the I2C interface before
   registration reads the voltage register.
2. **Enable-GPIO state sync + boot-on assert.** In
   `tps65132_of_parse_cb()`: read the actual GPIO level into
   `ena_gpio_state` instead of assuming 0; if the rail is still low
   and DT says `regulator-boot-on`/`regulator-always-on`, drive the
   enable GPIO high and wait 10–12 ms, before
   `machine_constraints_voltage()` performs I2C access. The board DT
   half of this mechanism is `regulator-boot-on` plus the
   `output-high` pinctrl state.
3. **Bounded I2C wakeup retry.** For VPOS with enable confirmed high,
   poll `TPS65132_REG_VPOS` up to 5 times, 10–12 ms apart, retrying
   only on `-ENXIO`/`-ETIMEDOUT`. The old tree includes this; nothing
   in the retained evidence proves it was ever needed on this board.

## v7.4-rc6 trace (base `09a36f3815fa`)

- Registration reads voltage **before** boot-on enables.
  `set_machine_constraints()` calls `machine_constraints_voltage()`
  at `drivers/regulator/core.c:1499`; that reads the current voltage
  (`core.c:1319`, error print `core.c:1335`) because
  `apply_uV` is set when min/max microvolt are present
  (`drivers/regulator/of_regulator.c:110-111`) and both rails set
  5800000/5800000. The boot-on/always-on enable
  (`_regulator_do_enable()`) is later, `core.c:1667-1690`.
  `regulator-boot-on` alone therefore **cannot** fix a chip that does
  not ACK while disabled: the failing read happens first.
- The driver requests enables as-is. `tps65132_of_parse_cb()` gets
  the enable GPIO with `GPIOD_ASIS`
  (`drivers/regulator/tps65132-regulator.c:139-141`), which changes
  neither direction nor level (`include/linux/gpio/consumer.h:44,52`;
  direction is only set when `GPIOD_FLAGS_BIT_DIR_SET` is present,
  `drivers/gpio/gpiolib.c:5118-5126`). `ena_gpio_state` starts at 0
  regardless of hardware level, and `is_enabled` reports that cached
  value (`tps65132-regulator.c:108-118`).
- A pinctrl default state **does** survive that request, and is
  applied before probe: `pinctrl_bind_pins(dev)` runs in
  `really_probe()` before the driver probe
  (`drivers/base/dd.c:685`). So a DT `output-high` state on the
  `lcd_bias` node drives 108/109 high before `tps65132_probe()`, and
  the `GPIOD_ASIS` request does not undo it. What DT cannot provide
  is a settle delay between that assertion and the registration read.
  Note the current series' `panel_pins` (mt6789.dtsi) muxes 108/109
  with no output level and belongs to the panel device, so it does
  not drive the enables high.

DT-only conclusion: `regulator-boot-on` alone cannot work;
`output-high` pinctrl on `lcd_bias` (with boot-on) can work if the
chip wakes fast enough after assertion, which is unproven.

## Candidates, smallest first

Each applies on the fully applied series (v7.4-rc6 `09a36f3815fa`
plus every `patches/series` entry, prepared by `git archive` of the
pinned base and applying the series in order; `git apply --check`
proven there for all three). No local compile, no hardware validation
claimed.

| Candidate | Change | Power / suspend side effects | Upstreamability |
| :--- | :--- | :--- | :--- |
| `T1-dt-boot-on-output-high.patch` | DT only: `lcd_bias_pins` output-high on GPIO108/109 as `lcd_bias` pinctrl default, `regulator-boot-on` both rails. Old board DT, restored. | Bias rails are driven on from probe and boot-on; panel bias stays powered until a consumer disables it or late-init cleanup. No driver suspend change; if suspend disables the rails, resume re-enables through the normal regulator path, but the pinctrl default is not re-applied on resume, so a resume-time I2C access while disabled would hit the same hypothesis. | Board DT only; plausible upstream if the board genuinely needs bias at boot, but `output-high` pinctrl duplicating regulator enable GPIOs will draw reviewer questions. |
| `T2-driver-wake-wait.patch` | Driver mechanisms 1+2 (probe-entry 10–12 ms wait; GPIO state sync; boot-on/always-on assert + 10–12 ms wait in `of_parse_cb`) plus board `regulator-boot-on`. No pinctrl change. | Only boot-on/always-on rails are asserted early; other boards unchanged except a 10–12 ms probe delay and corrected `is_enabled` state. Bias powered from probe on this board, same as T1. Suspend: no new callbacks; state sync only at probe, so suspend/resume behaviour is unchanged from base. | Best upstream shape of the three if the chip behaviour is confirmed: generic driver fix, gated on existing DT properties. Needs datasheet confirmation and a maintainer-acceptable wake-time source instead of a magic 10–12 ms. |
| `T3-driver-wake-retry.patch` | T2 plus mechanism 3: bounded VPOS read retry, 5 tries, 10–12 ms apart, `-ENXIO`/`-ETIMEDOUT` only. | Same as T2, plus up to ~60 ms extra probe time on a dead chip before failing. No suspend change. | Weakest: retrying a NACK in `of_parse_cb` hides real bus faults and duplicates the registration read; only justified if T2 still fails intermittently on board. |

## Test order and counting

Flash one candidate at a time, all quirks applied (`quirks=all`,
`tps=T1|T2|T3` in CI), cold boot, and count with
`scripts/classify-boot.sh` on each boot's journal/ramoops export:
record `tps65132` ok/fail per boot, at least 20 cold boots per
candidate, same cmdline every time (state whether
`clk_ignore_unused pd_ignore_unused` are present; the retained
control boots had them). Baseline for comparison is the
tester-reported 10:1 failure rate of the unmodified control; re-count
the control the same way (`tps=none`) if the rate is to be quoted.

- If T1 reaches 0 fails in 20, DT-only is sufficient on this board
  and the wake-settle race does not bite in practice.
- If T1 still fails and T2 reaches 0 fails, the settle wait / driver
  assert is the discriminating mechanism.
- Only run T3 if T2 still fails intermittently; T3 succeeding where
  T2 fails is the evidence that bounded retry is needed.
- If all three still fail near the control rate, the enable-GPIO
  hypothesis is wrong or incomplete; Q13/`dma_sync` and bus timing
  return as suspects. Do not stack candidates.

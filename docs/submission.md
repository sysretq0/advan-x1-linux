# Upstream submission

The MT6789 work is split into 22 self-contained series under `patches/`.
Multi-patch series carry a cover letter (`0000-cover-letter.patch`) and
`[PATCH N/M]` numbering; single-patch series have no cover letter and use
`[PATCH]`.  Cover letters are documentation only and are not listed in
`patches/series`.  All series are based on the pinned upstream base
**Linux v7.4-rc6** (`292ac9b693fa0ccb541abb54c60a8507507ce364`, recorded in
`BASE`).

Wave-1 series contain DT bindings and driver changes.  Every DTS patch lives
in `arm64-dts/`, which is applied last (wave 2) after all headers and
compatibles are available.  Fixups are folded into the patches that introduce
the code.  Audio is not part of this branch; it remains on `bringup/audio`.

## Order and dependencies

| Order | Series | Patches | Subsystem |
| :--- | :--- | :--- | :--- |
| 1 | `clk/` | 8 | clock providers (incl. MFGCFG) and reset IDs |
| 2 | `pinctrl/` | 2 | pin controller |
| 3 | `pmdomain/` | 5 | SCPSYS power-domain bindings/drivers, MFG supplies and regulator coupler |
| 4 | `pwrap/` | 4 | PMIC wrapper arbiter fix, MT6789 pwrap and MT6366 PMIC |
| 5 | `ufs/` | 1 | UFS host binding (DTS is in `arm64-dts`) |
| 6 | `watchdog/` | 1 | MTK watchdog binding (DTS is in `arm64-dts`) |
| 7 | `gpu/` | 2 | Mali Bifrost / Panfrost binding and match (DTS is in `arm64-dts`) |
| 8 | `display/` | 34 | display pipeline: 4 prep fixes, bindings, mmsys/mutex, mmsys clk, DRM/KMS DDP/DSC, DSI, panel, PHY, I2C/PWM/SMI/IOMMU/GCE |
| 9 | `spi/` | 2 | MT6789 SPI binding and controller data |
| 10 | `touch/` | 2 | Chipone ICNL9922C SPI TDDI binding and driver |
| 11 | `scp/` | 2 | MT6789 SCP RV55 remoteproc binding and driver |
| 12 | `sensorhub/` | 2 | MT6789 SCP sensorhub IIO binding and driver |
| 13 | `adc/` | 3 | MT6366 PMIC AUXADC, MT6789 AP AUXADC and MT6358 VCDT fix |
| 14 | `input/` | 3 | MT6366 PMIC keys, MT6789 keypad and MT6358 long-press fix |
| 15 | `nvmem/` | 3 | MT6789 efuse and MT6358/MT6366 PMIC eFuse binding/driver |
| 16 | `soc/` | 1 | MT6789 SoC support in mtk-socinfo |
| 17 | `thermal/` | 2 | MT6366 PMIC thermal binding and driver |
| 18 | `leds/` | 2 | Awinic AW3641E compatible and leds-sgm3140 VIN supply |
| 19 | `lvts/` | 7 | MT6789 LVTS binding, per-SoC infrastructure and controller data |
| 20 | `power/` | 12 | Southchip prefix, SC89601A binding/quirk/chip-data patches and CW2217 fuel gauge |
| 21 | `maintainers/` | 1 | MAINTAINERS entries for the new files |
| 22 | `arm64-dts/` | 27 | board binding, MT6789 SoC/board base and every MT6789 peripheral DTS patch (applied last) |

Dependencies:

- Wave 1 contains the independent bindings and drivers.  Wave 2 is the single
  `arm64-dts` series; it is applied after every header and compatible it uses
  has landed.
- `clk` provides `dt-bindings/clock/mt6789-clk.h` and
  `dt-bindings/reset/mt6789-resets.h`; `pinctrl` provides
  `dt-bindings/pinctrl/mediatek,mt6789-pinfunc.h`; `pmdomain` provides
  `dt-bindings/power/mediatek,mt6789-power.h`; `lvts` adds the MT6789 sensor
  IDs to `dt-bindings/thermal/mediatek,lvts-thermal.h`; `display` provides the
  GCE and M4U port headers.
- The `arm64-dts` series carries the base SoC/board tree and all peripheral
  DTS patches, ordered SoC base, board, peripherals.  Its DTS patches depend
  on the wave-1 node providers: `pmdomain` (SCPSYS), `pwrap` (PMIC/regulators),
  `display` (I2C6, display pipeline, panel), `spi` (SPI0), `scp`/`sensorhub`,
  `adc`, `input`, `nvmem`, `thermal`, `gpu` (`&gpu` label), `leds`, `lvts`,
  and the CPU DVFS/charging nodes folded in from the old `cpufreq`/`power`
  DTS patches.  See the send-waves section below.
- `display` uses `clk`'s dt-binding headers and must precede `touch` (touch
  labels the panel node in `arm64-dts`).
- `adc` and `nvmem` feed the AUXADC/thermal consumers; `nvmem` supplies the
  efuse cells consumed by `soc`, `thermal` and `lvts`; `thermal` supplies the
  shared thermal-zone block extended by `lvts`; `gpu` supplies the `&gpu`
  cooling device used by `lvts`.
- `scp` and `sensorhub` are independent of display; `sensorhub` depends on
  the SCP node/shared memory.
- `maintainers` is a bookkeeping series and can be sent last in wave 1 (or
  folded by the subsystem maintainers).

## Send waves and "Depends on" lines

Wave 1 - independent bindings and drivers (send in this dependency order;
each cover letter repeats its `Depends on:` line):

- `clk`: Depends on: none.
- `pinctrl`: Depends on: none.
- `pmdomain`: Depends on: none.
- `pwrap`: Depends on: none.
- `ufs`: Depends on: none.
- `watchdog`: Depends on: none.
- `gpu`: Depends on: clk, pmdomain.
- `display`: Depends on: clk.
- `spi`: Depends on: pinctrl (SPI0 DTS in wave 2).
- `touch`: Depends on: display, spi (board wiring in wave 2).
- `scp`: Depends on: clk (DTS clock ID in wave 2).
- `sensorhub`: Depends on: scp.
- `adc`: Depends on: pwrap (PMIC node in wave 2).
- `input`: Depends on: pwrap (PMIC node in wave 2).
- `nvmem`: Depends on: pwrap (PMIC node in wave 2).
- `soc`: Depends on: nvmem (efuse cells at runtime).
- `thermal`: Depends on: adc, nvmem.
- `leds`: Depends on: pinctrl (board pinctrl in wave 2).
- `lvts`: Depends on: nvmem, thermal, gpu.
- `power`: Depends on: display, pwrap, pinctrl (board wiring in wave 2).
- `maintainers`: Depends on: all wave-1 series above.

Wave 2 - device trees after the wave-1 headers/compatibles land:

- `arm64-dts`: Depends on: clk, pinctrl, pmdomain, pwrap, ufs, watchdog, gpu,
  display, spi, touch, scp, sensorhub, adc, input, nvmem, thermal, leds, lvts,
  power.
- The old `cpufreq` DTS patch is folded into `arm64-dts` (patch 0026) and is
  sent with that series, not as a separate wave-1 submission.

## Recipients

Generated from `scripts/get_maintainer.pl` on the applied tree.  Re-run it
before sending, the lists change:

```sh
cd <applied-tree>
scripts/get_maintainer.pl --git --no-rolestats <files-of-the-series>
```

The lists below cover the older, long-standing series; run the command above
for `watchdog`, `gpu`, `spi`, `touch`, `scp`, `sensorhub`, `adc`, `input`,
`nvmem`, `soc`, `thermal`, `leds`, `lvts`, `power` and `maintainers`.

### clk

To:
- Stephen Boyd `<sboyd@kernel.org>`
- Matthias Brugger `<matthias.bgg@gmail.com>`

Cc:
- AngeloGioacchino Del Regno `<angelogioacchino.delregno@collabora.com>`
- Brian Masney `<bmasney+clk@redhat.com>`
- Jerome Brunet `<jbrunet+clk@baylibre.com>`
- `devicetree@vger.kernel.org` (binding patches)
- `linux-clk@vger.kernel.org`
- `linux-mediatek@lists.infradead.org`
- `linux-arm-kernel@lists.infradead.org`
- `linux-kernel@vger.kernel.org`

### pinctrl

To:
- Linus Walleij `<linusw@kernel.org>`
- Sean Wang `<sean.wang@kernel.org>`

Cc:
- Matthias Brugger `<matthias.bgg@gmail.com>`
- AngeloGioacchino Del Regno `<angelogioacchino.delregno@collabora.com>`
- `devicetree@vger.kernel.org` (binding patch)
- `linux-gpio@vger.kernel.org`
- `linux-mediatek@lists.infradead.org`
- `linux-arm-kernel@lists.infradead.org`
- `linux-kernel@vger.kernel.org`

### pwrap

To:
- Matthias Brugger `<matthias.bgg@gmail.com>`
- AngeloGioacchino Del Regno `<angelogioacchino.delregno@collabora.com>`

Cc:
- Rob Herring `<robh@kernel.org>`
- Krzysztof Kozlowski `<krzk+dt@kernel.org>`
- Conor Dooley `<conor+dt@kernel.org>`
- `devicetree@vger.kernel.org`
- `linux-mediatek@lists.infradead.org`
- `linux-arm-kernel@lists.infradead.org`
- `linux-kernel@vger.kernel.org`

### pmdomain

To:
- Ulf Hansson `<ulfh@kernel.org>`
- Lee Jones `<lee@kernel.org>` (the SCPSYS MFD binding)

Cc:
- Matthias Brugger `<matthias.bgg@gmail.com>`
- AngeloGioacchino Del Regno `<angelogioacchino.delregno@collabora.com>`
- Rob Herring `<robh@kernel.org>`
- Krzysztof Kozlowski `<krzk+dt@kernel.org>`
- Conor Dooley `<conor+dt@kernel.org>`
- `devicetree@vger.kernel.org`
- `linux-pm@vger.kernel.org`
- `mfd@lists.linux.dev`
- `linux-mediatek@lists.infradead.org`
- `linux-arm-kernel@lists.infradead.org`
- `linux-kernel@vger.kernel.org`

### ufs

To:
- Peter Wang `<peter.wang@mediatek.com>`
- Chaotian Jing `<chaotian.jing@mediatek.com>`

Cc:
- Alim Akhtar `<alim.akhtar@samsung.com>`
- Bart Van Assche `<bvanassche@acm.org>`
- Bean Huo `<beanhuo@micron.com>`
- Rob Herring `<robh@kernel.org>`
- Krzysztof Kozlowski `<krzk+dt@kernel.org>`
- Conor Dooley `<conor+dt@kernel.org>`
- `devicetree@vger.kernel.org`
- `linux-scsi@vger.kernel.org`
- `linux-mediatek@lists.infradead.org`
- `linux-arm-kernel@lists.infradead.org`
- `linux-kernel@vger.kernel.org`

### arm64-dts

To:
- Matthias Brugger `<matthias.bgg@gmail.com>`

Cc:
- AngeloGioacchino Del Regno `<angelogioacchino.delregno@collabora.com>`
- Rob Herring `<robh@kernel.org>`
- Krzysztof Kozlowski `<krzk+dt@kernel.org>`
- Conor Dooley `<conor+dt@kernel.org>`
- `devicetree@vger.kernel.org`
- `linux-mediatek@lists.infradead.org`
- `linux-arm-kernel@lists.infradead.org`
- `linux-kernel@vger.kernel.org`

### display

To:
- Chun-Kuang Hu `<chunkuang.hu@kernel.org>`
- Philipp Zabel `<p.zabel@pengutronix.de>`
- Matthias Brugger `<matthias.bgg@gmail.com>`

Cc:
- AngeloGioacchino Del Regno `<angelogioacchino.delregno@collabora.com>`
- Jitao Shi `<jitao.shi@mediatek.com>` (MIPI-TX PHY)
- Neil Armstrong `<neil.armstrong@linaro.org>` (panel)
- Qii Wang `<qii.wang@mediatek.com>` (I2C)
- Yong Wu `<yong.wu@mediatek.com>` (IOMMU)
- Uwe Kleine-König `<ukleinek@kernel.org>` (PWM)
- Stephen Boyd `<sboyd@kernel.org>` (mmsys clock)
- Rob Herring `<robh@kernel.org>`
- Krzysztof Kozlowski `<krzk+dt@kernel.org>`
- Conor Dooley `<conor+dt@kernel.org>`
- `devicetree@vger.kernel.org` (binding patches)
- `dri-devel@lists.freedesktop.org`
- `linux-clk@vger.kernel.org`
- `linux-i2c@vger.kernel.org`
- `linux-phy@lists.infradead.org`
- `linux-pwm@vger.kernel.org`
- `iommu@lists.linux.dev`
- `linux-mediatek@lists.infradead.org`
- `linux-arm-kernel@lists.infradead.org`
- `linux-kernel@vger.kernel.org`

### power

To:
- Sebastian Reichel `<sre@kernel.org>`

Cc:
- Rob Herring `<robh@kernel.org>`
- Krzysztof Kozlowski `<krzk+dt@kernel.org>`
- Conor Dooley `<conor+dt@kernel.org>`
- `devicetree@vger.kernel.org` (binding patches)
- `linux-pm@vger.kernel.org`
- `linux-i2c@vger.kernel.org`
- `linux-usb@vger.kernel.org` (RT1711H / Type-C connector DT)
- `linux-mediatek@lists.infradead.org`
- `linux-arm-kernel@lists.infradead.org`
- `linux-kernel@vger.kernel.org`

## git send-email setup

Repository commits are authored and signed by the CoreShift GitHub identity
(`324514544+sysretq0@users.noreply.github.com`, GPG key
`DE4E3B3B7FD677F7ECC9D4EEC44820CEFB9BAF31`). The upstream patch series remain
authored by Diky Vinus; configure `git send-email` with the patch author
identity (`Diky Vinus <dikyvinus@gmail.com>`) before sending.

Gmail (needs an app password, not the account password):

```sh
git config --global sendemail.smtpserver smtp.gmail.com
git config --global sendemail.smtpserverport 587
git config --global sendemail.smtpencryption tls
git config --global sendemail.smtpuser dikyvinus@gmail.com
git config --global sendemail.from "Diky Vinus <dikyvinus@gmail.com>"
git config --global sendemail.confirm auto
git config --global sendemail.chainreplyto false
git config --global sendemail.thread true
```

Proton (via Proton Bridge, which must run locally):

```sh
git config --global sendemail.smtpserver 127.0.0.1
git config --global sendemail.smtpserverport 1025
git config --global sendemail.smtpencryption none
git config --global sendemail.smtpuser sysretq0@proton.me
```

Send a series (dry run first - it prints the mails without sending).  The
shell expands the glob in sorted order and includes the cover letter first:

```sh
cd <repo>
git send-email --dry-run \
  --to='Stephen Boyd <sboyd@kernel.org>' \
  --to='Matthias Brugger <matthias.bgg@gmail.com>' \
  --cc='AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>' \
  --cc='linux-clk@vger.kernel.org' \
  --cc='linux-mediatek@lists.infradead.org' \
  --cc='linux-arm-kernel@lists.infradead.org' \
  --cc='linux-kernel@vger.kernel.org' \
  patches/clk/0000-cover-letter.patch patches/clk/000[1-9]-*.patch
```

`git send-email` asks for the SMTP password unless it is in a credential
store. Use `--smtp-server` to test against a local MTA instead.

## Review fixes and deferred follow-ups

The `mainline-next` branch is based on pinned upstream **v7.4-rc6**
(`292ac9b693fa0ccb541abb54c60a8507507ce364`, recorded in `BASE`):

- All 126 patches apply cleanly to v7.4-rc6; every cover-letter footer and
  single-patch `base-commit:` trailer records `BASE`.  Multi-patch series have
  a cover letter and `[PATCH N/M]` numbering; single-patch series use
  `[PATCH]` and have no cover letter.
- Mechanical Phase 1 changes: CoreShift-authored patch headers were changed
  to the canonical Diky Vinus identity, deprecated `GPL-2.0` SPDX identifiers
  in three new files were changed to `GPL-2.0-only`, the long power DTS
  subject was shortened, and `scripts/series-lint` was added and wired into
  CI.
- The display series was consolidated from 61 incremental patches into 35
  coherent per-component patches (34 driver/binding patches in `display/` plus
  the DTS patch moved to `arm64-dts`).  Fixups (DSI takeover/shadow/ULPS/D-PHY
  quirks, DDP quirk data, gamma LUT size) are folded into the component
  patches that introduce the code.
- All DTS patches live in `arm64-dts`, which is applied last (wave 2) after
  every wave-1 header/compatible has landed.  The old `cpufreq` DTS-only
  series is folded into `arm64-dts`; SCPSYS, PMIC, UFS, GPU, watchdog, display,
  SPI, touch, SCP/sensorhub, AUXADC, keys/keypad/haptic, efuse cells, thermal,
  LEDs, LVTS, CPU DVFS and charging DTS companions were moved out of their
  driver series into `arm64-dts`.  Fixups (UFS MCQ/clock table, 32 kHz
  oscillator, sensorhub split, etc.) are folded into the patch that introduces
  the node.
- The old `iio` VCDT fix is merged into `adc`; `input` owns PMIC keys, keypad
  and haptic; `maintainers` holds the MAINTAINERS additions for all files.
- The earlier review fixes (eFuse endian/layout handling, binding example
  fixes, bq25890 per-chip quirk split, CW2217 profile-size validation,
  `Fixes:`/`Cc: stable` tags on the MT6358 VCDT and long-press reset fixes,
  LVTS per-SoC infrastructure split, thermal calibration documentation) are
  retained in the rebuilt series.
- Audio bring-up remains on `bringup/audio` and is not part of this branch.

Intentionally deferred because they need rework or design decisions:

- Thermal/tree cleanup: decide whether the monitor-only board-NTC and PMIC
  zones (`arm64-dts` patch 0023) need trips (they currently log `No trip points
  found`) using hardware-backed limits, and sort the `soc` children in
  `mt6789.dtsi` by unit-address — a mainline node-ordering convention
  reviewers will ask for (the nodes are currently grouped by subsystem, not
  by address).
- Resolve the MediaTek provenance noted below.

## AI-assistance policy

The pinned base documents both AI-assistant and tool-generated-content rules.
This series follows them:

- `Documentation/process/coding-assistants.rst:34-41` (v7.4-rc6):
  "AI agents MUST NOT add Signed-off-by tags. Only humans can legally certify
  the Developer Certificate of Origin (DCO). The human submitter is
  responsible for: Reviewing all AI-generated code ... Adding their own
  Signed-off-by tag to certify the DCO ... Taking full responsibility for the
  contribution."  No Signed-off-by was added by the AI tool; all Signed-off-by
  tags remain the human author's Diky Vinus identity.
- `Documentation/process/generated-content.rst:72-83` (v7.4-rc6):
  "when making a contribution, be transparent about the origin of content in
  cover letters and changelogs. You can be more transparent by adding
  information like this: - What tools were used? ... - Which portions of the
  content were affected by that tool? - How is the submission tested and what
  tools were used to test the fix?"  Every patch carries an
  `AI-assisted: Hermes Agent (deepseek-v4.1-flash-1214)` trailer and every
  cover letter (and single-patch message) carries the disclosure paragraph
  describing the tool, the mechanical/metadata portions it edited, and that
  no hardware testing was performed by it.  `scripts/series-lint` fails if the
  trailer is missing.

## Vendor-derived files for provenance review

List only; provenance and permission are not resolved here.  Phase 2 detailed
reports are in `docs/provenance.md`, `docs/bootloader-dependence.md` and
`docs/suspend-readiness.md`.

Files carrying MediaTek copyright notices:

- `include/dt-bindings/clock/mt6789-clk.h`
- `include/dt-bindings/reset/mt6789-resets.h`
- `include/dt-bindings/pinctrl/mediatek,mt6789-pinfunc.h`
- `drivers/clk/mediatek/clk-mt6789-apmixedsys.c`
- `drivers/clk/mediatek/clk-mt6789-topckgen.c`
- `drivers/clk/mediatek/clk-mt6789-infracfg_ao.c`
- `drivers/clk/mediatek/clk-mt6789-imp_iic_wrap.c`
- `drivers/clk/mediatek/clk-mt6789-mfgcfg.c`
- `drivers/pinctrl/mediatek/pinctrl-mt6789.c`
- `drivers/pinctrl/mediatek/pinctrl-mtk-mt6789.h`
- `drivers/pmdomain/mediatek/mt6789-pm-domains.h`

Files whose patch messages/comments state vendor-derived register data,
tables, sequences or device-tree values:

- `drivers/thermal/mediatek/mt6366_thermal.c`
- `drivers/thermal/mediatek/lvts_thermal.c`
- `drivers/gpu/drm/panel/panel-chipone-icnl9922c.c`
- `drivers/phy/mediatek/phy-mtk-mipi-dsi-mt6789.c`
- `drivers/phy/mediatek/phy-mtk-mipi-dsi.c`
- `drivers/phy/mediatek/phy-mtk-mipi-dsi.h`
- `drivers/gpu/drm/mediatek/mtk_dsi.c`
- `drivers/gpu/drm/mediatek/mtk_ddp_comp.c`
- `drivers/gpu/drm/mediatek/mtk_disp_ovl.c`
- `drivers/gpu/drm/mediatek/mtk_disp_color.c`
- `drivers/gpu/drm/mediatek/mtk_disp_rdma.c`
- `drivers/gpu/drm/mediatek/mtk_disp_gamma.c`
- `drivers/gpu/drm/mediatek/mtk_disp_aal.c`
- `drivers/gpu/drm/mediatek/mtk_disp_ccorr.c`
- `drivers/i2c/busses/i2c-mt65xx.c`
- `drivers/memory/mtk-smi.c`
- `drivers/mailbox/mtk-cmdq-mailbox.c`
- `include/dt-bindings/gce/mt6789-gce.h`
- `include/linux/phy/phy-mipi-dphy.h`
- `drivers/soc/mediatek/mtk-pmic-wrap.c`
- `drivers/pmdomain/mediatek/mtk-pm-domains.c`
- `drivers/input/touchscreen/chipone_icnl9922c.c`
- `include/dt-bindings/power/mediatek,mt6789-power.h`
- `arch/arm64/boot/dts/mediatek/mt6789.dtsi`
- `arch/arm64/boot/dts/mediatek/mt6789-advan-x1.dts`

Files implementing MediaTek firmware/register protocols without an explicit
provenance statement in the patch message:

- `drivers/remoteproc/mtk_scp_rv55.c`
- `drivers/iio/common/mtk_scp_sensorhub/mtk_scp_sensorhub.c`

## Pre-send checklist

- [x] `patches/series` applies cleanly to pinned v7.4-rc6
      (`292ac9b693fa0ccb541abb54c60a8507507ce364`, `BASE`); the final MT6789
      DTS is byte-identical to `dts/`.  The final applied tree differs from the
      previous `main` tree only in the three `GPL-2.0` -> `GPL-2.0-only` SPDX
      identifier lines required by Phase 1.
- [x] Every multi-patch series has a cover letter with fresh diffstats and
      `[PATCH N/M]` numbering; single-patch series use `[PATCH]` without a
      cover letter; `scripts/series-lint` passes.
- [x] Every patch has a human `Signed-off-by:` and the AI-policy
      `AI-assisted:` trailer; no AI tool added a `Signed-off-by:`.
- [x] `checkpatch --strict` with full history reports 0 errors for all 126
      patches; the only warnings are 31 CI-ignored `FILE_PATH_CHANGES`
      MAINTAINERS questions (the MAINTAINERS series is sent last), and the
      remaining CHECKs are documented in CI logs.
- [ ] Re-run `dt_binding_check` and `dtbs_check` on a machine with dtschema
      before sending for the newly added PMIC/thermal/power bindings and DTS
      patches (`input`, `adc`, `nvmem`, `thermal`, `lvts`, `leds`, `power`,
      `display`, `arm64-dts`, etc.); the earlier pass did not cover every
      newly added binding.  The CI `dtbs_check` step covers every
      `mediatek/*.dts` board and `dt_binding_check` covers the bindings changed
      by the applied diff once the workflow runs.
- [x] The board boots from a healthy rootfs. Display, touch and the SCP RV55
      sensorhub are hardware-verified and working; the display series boots
      the Gentoo f2fs rootfs to the Plasma Mobile desktop with correct colour
      (the 1024-entry gamma LUT is part of `display/0025`). The SCP/sensorhub
      series still needs upstream cleanup before it is ready to send. The
      small-peripheral stack is hardware-verified: bringup-check reports
      30 passed / 0 failed / 2 skipped (`evtest` missing; keys tested
      manually), including PMIC/AP AUXADC, PMIC eFuse calibration, MT6789
      efuse/socinfo, 13 LVTS zones, CPU DVFS, AW3641E LED flash/torch, CW2217
      gauge, SC89601A charger, RT1711H Type-C/USB-C charging and
      `regulator-haptic` vibration.
- [ ] bq25890 unwind paths are not runtime-tested: the probe-unwind and
      devres/notifier cleanup paths need the fault-injection run described in
      the unmerged `origin/debug/bq25890-unwind` branch (`debug/bq25890/procedure.md`).
- [ ] bq25890 skip-reset is unjustified: `power/0009` explicitly records that
      the failure without skipping reset on SC89601A is undocumented; verify
      on hardware or drop the quirk before sending.
- [ ] bq25890 VINDPM-write early return is a behavior change from the previous
      main: `power/0008` returns before programming IINLIM and calling
      `power_supply_changed()` if the VINDPM write fails; review/test this
      error path before sending.
- [ ] Provenance of the MediaTek-copyright files, the vendor-derived files
      listed above and the MT6366 PMIC thermal calibration derivation is
      resolved (permission and `Co-developed-by:` / sign-offs from the
      original authors).
- [ ] `git send-email --dry-run` shows the expected To/Cc and threading.

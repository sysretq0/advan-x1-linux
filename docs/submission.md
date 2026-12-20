# Upstream submission

The MT6789 work is split into twenty-three series under `patches/`.
Each directory is a standalone series with `base-commit: v7.4-rc6`.
The existing base series carry their own cover letter
(`0000-cover-letter.patch`); the newer SPI, touch, SCP, sensorhub, input, adc,
iio, nvmem, soc, leds, power and maintainers series still need cover
letters and per-patch numbering before sending. Cover
letters are documentation only and are not listed in `patches/series`; the
`base-commit` is the v7.4-rc6 commit hash
`292ac9b693fa0ccb541abb54c60a8507507ce364`.

## Order and dependencies

| Order | Series | Patches | Subsystem |
| :--- | :--- | :--- | :--- |
| 1 | `clk/` | 9 | clock providers (incl. MFGCFG/MMSYS) |
| 2 | `pinctrl/` | 2 | pin controller |
| 3 | `pwrap/` | 4 | PMIC wrapper arbiter fix + MT6789 + MT6366 |
| 4 | `pmdomain/` | 5 | SCPSYS power domains + regulator coupler |
| 5 | `ufs/` | 1 | UFS host binding |
| 6 | `gpu/` | 2 | Mali Bifrost / Panfrost binding and match |
| 7 | `watchdog/` | 1 | MTK watchdog binding |
| 8 | `arm64-dts/` | 23 | board/SoC device trees, GPU/watchdog, fixes, firmware-region carveouts, AUXADC, PMIC keys/ADC, efuse, volume-down keypad, efuse cells, NTC/PMIC/LVTS thermal zones, AW3641E LED flash, CPU DVFS, haptic vibrator, CW2217/SC89601A/RT1711H charger/TCPC/fuel gauge |
| 9 | `display/` | 61 | display pipeline (DRM, panel, PHY, SMI/IOMMU, DTS) |
| 10 | `spi/` | 2 | MT6789 SPI binding and controller data |
| 11 | `touch/` | 3 | Chipone ICNL9922C SPI TDDI touchscreen (depends on display panel label) |
| 12 | `scp/` | 2 | MT6789 SCP RV55 remoteproc |
| 13 | `sensorhub/` | 3 | MT6789 SCP sensorhub IIO |
| 14 | `input/` | 3 | MT6366 PMIC keys and MT6789 keypad compatibles; MT6358 long-press reset fix |
| 15 | `adc/` | 2 | MT6366 PMIC AUXADC and MT6789 AP AUXADC compatibles |
| 16 | `iio/` | 1 | MT6358 VCDT request bit fix |
| 17 | `nvmem/` | 3 | MT6789 efuse compatible, MT6358/MT6366 PMIC eFuse binding and driver |
| 18 | `soc/` | 1 | MT6789 SoC support in mtk-socinfo |
| 19 | `thermal/` | 2 | MT6366 PMIC thermal binding and driver |
| 20 | `lvts/` | 7 | MT6789 LVTS binding, per-SoC infrastructure and controller data |
| 21 | `leds/` | 2 | Awinic AW3641E compatible and optional VIN supply for leds-sgm3140 |
| 22 | `power/` | 12 | Southchip vendor prefix, SC89601A binding and quirk/chip-data patches, CW2217 fuel gauge binding/driver |
| 23 | `maintainers/` | 1 | MAINTAINERS entries for the new PMIC eFuse/thermal and CW2217 files |

`arm64-dts` uses the bindings and drivers of the preceding series (including
the GPU/watchdog compatibles and the input/adc/nvmem bindings), so send it
only after they are accepted (or at least reviewed). `display` uses the
bindings and drivers of all preceding series, so send it last among those;
`touch` depends on the display panel label and should follow it. `scp` and
`sensorhub` are independent of display but sensorhub depends on the SCP
driver. The first five series, plus `input`, `adc` and `nvmem`, are
independent of each other.

## Recipients

Generated from `scripts/get_maintainer.pl` on the applied tree. Re-run it
before sending, the lists change:

```sh
cd <applied-tree>
scripts/get_maintainer.pl --git --no-rolestats <files-of-the-series>
```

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

Send a series (dry run first - it prints the mails without sending):

```sh
cd /work/mainline/advan-x1-linux
git send-email --dry-run \
  --to='Stephen Boyd <sboyd@kernel.org>' \
  --to='Matthias Brugger <matthias.bgg@gmail.com>' \
  --cc='AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>' \
  --cc='linux-clk@vger.kernel.org' \
  --cc='linux-mediatek@lists.infradead.org' \
  --cc='linux-arm-kernel@lists.infradead.org' \
  --cc='linux-kernel@vger.kernel.org' \
  patches/clk/0000-cover-letter.patch patches/clk/00[0-9][1-9]-*.patch
```

`git send-email` asks for the SMTP password unless it is in a credential
store. Use `--smtp-server` to test against a local MTA instead.

## Review fixes and deferred follow-ups

The current mainline/LKML review pass folded these fixes into the series:

- `thermal/0001`/`0002` and `arm64-dts/0018`: fixed the binding example's
  missing `adc` label, referenced `thermal-sensor.yaml#`, renamed the calibration
  cell to `calibration`, replaced the `__free(kfree)` error path with explicit
  `kfree()` plus little-endian/unaligned-safe eFuse reads, and documented the
  fallback calibration values.
- `nvmem/0002`/`0003` and `arm64-dts/0018`: dropped the uninstantiable
  `mediatek,mt6359p-efuse` compatible, made the eFuse read callback
  endian/alignment-safe, replaced the duplicated MFD `efuse` schema with a
  `$ref` to the standalone binding, and added the MT6366/MT6358 compatible
  fallback.
- `power/0000`/`0001`: split the Southchip vendor prefix into its own patch,
  added the missing `usb-otg-vbus` child schema to `bq25890.yaml` so
  `arm64-dts/0023` validates, and updated the title.
- `power/0010`/`0011`: removed the unverified CW2215 compatible and validate
  that `cellwise,battery-profile` is exactly 80 bytes before reading it.
- `power/0002`-`0009`: reworked bq25890 SC89601A support into default-off
  per-chip quirk patches (per-chip data infrastructure, absolute VINDPM,
  DPDM/BC1.2/HVDCP disable, OTG CHG_CFG sequencing, TS hiding with an
  explicit no-TEMP property set, TCPM power-supplies tracking/work with
  explicit work/notifier cleanup and IRQ-before-cleanup action ordering, and
  skip-reset), with a final chip ID/data/OF match patch.  The positional
  `num_properties` hack was removed; existing TI chips keep their data and
  behavior.  The lifetime cleanup has no `Fixes:` tag because v7.4-rc6 has no
  `psy_work`/`psy_nb` code to fix; both are new in the rework.
- `arm64-dts/0015-0018`: renamed the volume-up PMIC key child to
  `key-volume-up`, folded the `input.h` include, AUXADC interrupt removal, and
  4 KiB efuse window into the first patches for bisectability, and named the
  PMIC eFuse node with the MT6366/MT6358 fallback.
- `lvts/0004`: removed the board-specific `Advan X1` comment from the
  generic LVTS driver.
- `thermal/0001`-`0002` and `lvts/0001`-`0007`: kept the MT6366 PMIC thermal
  and MT6789 LVTS work as separate series.  The LVTS series has a separate
  binding, optional per-SoC infrastructure patches (`LVTS_CALSCALE`, V5
  manual RCK calibration, STAGE3 hardware reboot, zero-MSR retry, start settle
  delay) and a final MT6789 controller data/OF match patch; all per-SoC
  behavior is selected through `lvts_data`.  `LVTS_CALSCALE` is now optional
  per-SoC data and leaves existing LVTS SoCs on their current behavior.
- `thermal/0002`: documented the MT6366 calibration factors and 1600/50/53
  fallback values as matching MediaTek's downstream MT6366 PMIC thermal
  driver for this device.
- `iio/0001`, `input/0003`: added `Fixes:` and `Cc: stable@vger.kernel.org`
  for the MT6358 VCDT request bit and long-press reset bit fixes.
- `maintainers/0001`: added MAINTAINERS entries for the new PMIC eFuse,
  PMIC thermal and CW2217 bindings/drivers.

These review items are intentionally deferred because they need rework or
design decisions rather than mechanical edits:

- `arm64-dts` thermal/tree cleanup: decide whether monitor-only NTC/PMIC
  thermal zones need trips (they currently log `No trip points found`) using
  hardware-backed limits, and do the remaining node ordering/naming cleanup.
- Add cover letters and per-patch numbering for the remaining series before
  sending; resolve the MediaTek provenance noted below.

## Vendor-derived files for provenance review

List only; provenance and permission are not resolved here.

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

- [x] `patches/series` applies cleanly to `v7.4-rc6` / current mainline.
- [x] `checkpatch --strict` reports no errors; expected new-file MAINTAINERS
      warnings, the pinctrl pin-table `MTK_PIN(` CHECKs, the `display/0052`
      alignment CHECKs and four intentional `udelay()` CHECKs in atomic paths
      remain.
- [x] `dt_binding_check` and `dtbs_check` are clean for the original series.
- [ ] Run `dt_binding_check` and `dtbs_check` on a machine with dtschema
      before sending for these newly added bindings/DTS patches:
      `input/0001`, `input/0002`, `adc/0001`, `adc/0002`, `nvmem/0001`,
      `nvmem/0002`, `thermal/0001`, `lvts/0001`, `leds/0001`,
      `power/0000`, `power/0001`, `power/0010`, and the `arm64-dts/0015`
      through `arm64-dts/0023` updates (schemas:
      `mediatek,pmic-keys.yaml`, `mediatek,mt6779-keypad.yaml`,
      `mediatek,mt6359-auxadc.yaml`, `mediatek,mt2701-auxadc.yaml`,
      `mediatek,efuse.yaml`, `mediatek,mt6358-efuse.yaml` +
      `mediatek,mt6397.yaml`, `mediatek,mt6366-pmic-thermal.yaml`,
      `mediatek,lvts-thermal.yaml` + `mediatek,lvts-thermal.h`,
      `leds-sgm3140.yaml`, `vendor-prefixes.yaml`, `bq25890.yaml`,
      `cellwise,cw2217.yaml`).
- [x] The board boots from a healthy rootfs and the result is quoted in the
      cover letter ("Tested-by" only if someone else ran it). The display
      series boots the Gentoo f2fs rootfs to the Plasma Mobile desktop with
      correct colour after the 1024-entry gamma LUT fix (`display/0061`).
      Display, touch and the SCP RV55 sensorhub are hardware-verified and
      working; the SCP/sensorhub series still needs upstream cleanup before
      it is ready to send. The small-peripheral stack is also hardware-verified:
      bringup-check reports 30 passed / 0 failed / 2 skipped (`evtest` missing;
      keys tested manually), including PMIC/AP AUXADC, PMIC eFuse calibration,
      MT6789 efuse/socinfo, 13 LVTS zones, CPU DVFS, AW3641E LED flash/torch,
      CW2217 gauge, SC89601A charger, RT1711H Type-C/USB-C charging and
      `regulator-haptic` vibration.
- [ ] Provenance of the MediaTek-copyright files, the vendor-derived files
      listed above and the MT6366 PMIC thermal calibration derivation is
      resolved (permission and `Co-developed-by:` / sign-offs from the
      original authors).
- [x] Each cover letter has a real subject, a summary and `base-commit`.
- [ ] `git send-email --dry-run` shows the expected To/Cc and threading.

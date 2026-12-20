# Upstream submission

The MT6789 work is split into twenty-one series under `patches/`.
Each directory is a standalone series with `base-commit: v7.4-rc6`.
The existing base series carry their own cover letter
(`0000-cover-letter.patch`); the newer SPI, touch, SCP, sensorhub, input, adc,
iio, nvmem, soc, thermal, leds and power series still need cover letters and
per-patch numbering before sending. Cover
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
| 8 | `arm64-dts/` | 24 | board/SoC device trees, GPU/watchdog, fixes, firmware-region carveouts, AUXADC, PMIC keys/ADC, efuse, volume-down keypad, efuse cells, NTC/PMIC/LVTS thermal zones, AW3641E LED flash, CPU DVFS, haptic vibrator, CW2217/SC89601A/RT1711H charger/TCPC/fuel gauge |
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
| 19 | `thermal/` | 4 | MT6366 PMIC thermal binding/driver and MT6789 LVTS binding/driver |
| 20 | `leds/` | 2 | Awinic AW3641E compatible and optional VIN supply for leds-sgm3140 |
| 21 | `power/` | 4 | SC89601A/bq25890 binder and driver support, CW2217 fuel gauge binding and driver |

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

The current mainline/LKML review pass folded these mechanical fixes into the
series:

- `thermal/0001`/`0002` and `arm64-dts/0018`: fixed the binding example's
  missing `adc` label, referenced `thermal-sensor.yaml#`, renamed the calibration
  cell to `calibration`, and replaced the `__free(kfree)` error path with
  explicit `kfree()` plus little-endian/unaligned-safe eFuse reads.
- `nvmem/0002`/`0003`: dropped the uninstantiable `mediatek,mt6359p-efuse`
  compatible and made the eFuse read callback endian/alignment-safe.
- `power/0001`: added the missing `usb-otg-vbus` child schema to
  `bq25890.yaml` so `arm64-dts/0023` validates, and updated the title.
- `power/0004`: validate that `cellwise,battery-profile` is exactly 80 bytes
  before reading it.
- `arm64-dts/0015`: renamed the volume-up PMIC key child from `home` to
  `key-volume-up`.
- `thermal/0004`: removed the board-specific `Advan X1` comment from the
  generic LVTS driver.

These review items are intentionally deferred because they need rework or
design decisions rather than mechanical edits:

- `power/0002` (bq25890 SC89601A): fix the work/IRQ lifetime (work is
  initialized after the IRQ request, devm cleanup runs before IRQ release, and
  notifier registration can unwind without cleanup), remove the positional
  `num_properties` hack, and split the SC89601A policy/quirks (VINDPM, BC1.2,
  OTG sequencing, TS hiding, TCPM tracking, skip-reset) into justified patches
  or chip-data operations before sending.
- `thermal/0004` (LVTS): split MT6789 support, V5 manual-RCK calibration,
  STAGE3 hardware reboot, zero-MSR retry, settle delay, and the generic
  `LVTS_CALSCALE` write into separate patches; add `Fixes:` for the CALSCALE
  fix and document provenance of the command/calibration tables.
- `nvmem/0002`/`0003`: the MFD `efuse` node duplicates the standalone binding;
  replace it with `$ref` while preserving `mt6323-efuse` support, and consider
  a `mediatek,mt6366-efuse` fallback-compatible consistent with the other
  MT6366 PMIC children.
- `arm64-dts/0015-0018`: fold the AUXADC interrupt drop, efuse window shrink,
  and `input.h` include cleanup into the first patches for per-patch
  bisectability; decide whether monitor-only thermal zones need trips (they
  currently log `No trip points found`); keep node ordering/naming cleanup
  separate.
- `thermal/0002`: document the origin of the MT6366 calibration constants and
  fallback values (`1681`/`1863`/`1600`/`50`/`53`) and whether missing
  calibration may continue to fall back to them.
- `power/0004`: verify whether CW2215 uses the same chip ID (`0xa0`) as CW2217,
  or drop the CW2215 compatible.
- `iio/0001`, `input/0003`: add `Fixes:` and `Cc: stable@vger.kernel.org` once
  the originating upstream commits are identified.
- `power/0001`: the new Southchip vendor prefix could be split into its own
  vendor-prefixes patch.
- Add MAINTAINERS entries for new drivers/bindings and cover letters/per-patch
  numbering before sending; resolve the MediaTek provenance noted below.

## Pre-send checklist

- [x] `patches/series` applies cleanly to `v7.4-rc6` / current mainline.
- [x] `checkpatch --strict` reports no errors; expected new-file MAINTAINERS
      warnings, the pinctrl pin-table `MTK_PIN(` CHECKs, the `display/0052`
      alignment CHECKs and four intentional `udelay()` CHECKs in atomic paths
      remain.
- [x] `dt_binding_check` and `dtbs_check` are clean for the original series.
- [ ] Run `dt_binding_check` and `dtbs_check` for the newly added LVTS,
      AW3641E, CW2217/SC89601A and arm64-dts updates on a machine with
      dtschema before sending.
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
- [ ] Provenance of the MediaTek-copyright files is resolved (permission
      and `Co-developed-by:` / sign-offs from the original authors).
- [x] Each cover letter has a real subject, a summary and `base-commit`.
- [ ] `git send-email --dry-run` shows the expected To/Cc and threading.

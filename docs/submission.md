# Upstream submission

The MT6789 work is split into 24 self-contained series under `patches/`.
Every directory carries a cover letter (`0000-cover-letter.patch`) and
numbered patches; cover letters are documentation only and are not listed in
`patches/series`.  All series are based on upstream Linux `master` (commit
`64d0b2eb8742862beb59c400a33fafcf924f1165`).

Each series combines its DT bindings, driver changes and DTS companion; the
base `arm64-dts/` series holds only the SoC/board skeleton, core clock/pinctrl
nodes, ramoops and firmware carveouts.  Fixups are folded into the patches
that introduce the code.  The `audio/` series is carried on this branch.

## Order and dependencies

| Order | Series | Patches | Subsystem |
| :--- | :--- | :--- | :--- |
| 1 | `clk/` | 8 | clock providers (incl. MFGCFG) and reset IDs |
| 2 | `pinctrl/` | 2 | pin controller |
| 3 | `arm64-dts/` | 6 | board binding, MT6789 SoC/board base, core clock/pinctrl nodes, ramoops and firmware carveouts |
| 4 | `pmdomain/` | 6 | SCPSYS power domains, MFG supplies, regulator coupler and DTS |
| 5 | `pwrap/` | 5 | PMIC wrapper arbiter fix, MT6789 pwrap, MT6366 PMIC and DTS |
| 6 | `ufs/` | 2 | UFS host binding and DTS (MCQ disable and clock table folded in) |
| 7 | `watchdog/` | 2 | MTK watchdog binding and DTS node |
| 8 | `gpu/` | 3 | Mali Bifrost / Panfrost binding, match and GPU/MFG DTS |
| 9 | `display/` | 35 | display pipeline: 4 prep fixes, bindings, mmsys/mutex, mmsys clk, DRM/KMS DDP/DSC, DSI, panel, PHY, I2C/PWM/SMI/IOMMU/GCE, DTS |
| 10 | `spi/` | 3 | MT6789 SPI binding, controller data and SPI0 DTS |
| 11 | `touch/` | 3 | Chipone ICNL9922C SPI TDDI touchscreen (uses the display panel label) |
| 12 | `scp/` | 3 | MT6789 SCP RV55 remoteproc binding, driver and DTS |
| 13 | `sensorhub/` | 3 | MT6789 SCP sensorhub IIO binding, driver and board wiring |
| 14 | `adc/` | 4 | MT6366 PMIC AUXADC, MT6789 AP AUXADC, MT6358 VCDT fix and AUXADC DTS |
| 15 | `input/` | 6 | MT6366 PMIC keys, MT6789 keypad, MT6358 long-press fix, keys/keypad/haptic DTS |
| 16 | `nvmem/` | 5 | MT6789 efuse, MT6358/MT6366 PMIC eFuse binding/driver and efuse cell DTS |
| 17 | `soc/` | 1 | MT6789 SoC support in mtk-socinfo |
| 18 | `thermal/` | 3 | MT6366 PMIC thermal binding/driver and board NTC/PMIC thermal DTS |
| 19 | `leds/` | 3 | Awinic AW3641E compatible, leds-sgm3140 VIN supply and board flash DTS |
| 20 | `lvts/` | 8 | MT6789 LVTS binding, per-SoC infrastructure, controller data and LVTS/thermal-zone DTS |
| 21 | `cpufreq/` | 1 | MT6789 CPU DVFS DTS |
| 22 | `power/` | 13 | Southchip prefix, SC89601A binding/quirk/chip-data patches, CW2217 fuel gauge and charging DTS |
| 23 | `audio/` | 9 | MT6789 AFE/MT6366 sound card, MT6358 lineout, FS1599 speaker amp and MT6358/MT6366 ACCDET bindings/drivers and board DTS |
| 24 | `maintainers/` | 2 | MAINTAINERS entries for the new files (incl. audio) |

Dependencies:

- `clk` and `pinctrl` bindings precede `arm64-dts`, whose DTS includes their
  headers; `arm64-dts` precedes every peripheral series that extends the SoC
  or board tree.
- `pmdomain` and `pwrap` add the SCPSYS and PMIC nodes that later series
  (input, adc, nvmem, thermal, lvts, cpufreq, power) build on.
- `display` uses the bindings and drivers of the preceding series and must
  precede `touch`, which labels the panel node it references.
- `adc` precedes `input` for the PMIC AUXADC/key node ordering; `nvmem`
  precedes `thermal`, `soc` and `lvts` for the efuse cells they consume;
  `thermal` precedes `lvts` for the shared thermal-zone block.
- `scp` and `sensorhub` are independent of display; `sensorhub` depends on
  the SCP driver.
- `maintainers` is a bookkeeping series and can be sent last (or folded by
  the subsystem maintainers).

## Recipients

Generated from `scripts/get_maintainer.pl` on the applied tree.  Re-run it
before sending, the lists change:

```sh
cd <applied-tree>
scripts/get_maintainer.pl --git --no-rolestats <files-of-the-series>
```

The lists below cover the older, long-standing series; run the command above
for `watchdog`, `gpu`, `spi`, `touch`, `scp`, `sensorhub`, `adc`, `input`,
`nvmem`, `soc`, `thermal`, `leds`, `lvts`, `cpufreq` and `maintainers`.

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

### audio

To:
- Liam Girdwood `<lgirdwood@gmail.com>`
- Mark Brown `<broonie@kernel.org>`

Cc:
- Jaroslav Kysela `<perex@perex.cz>`
- Takashi Iwai `<tiwai@suse.com>`
- Lee Jones `<lee@kernel.org>` (MT6397 ACCDET MFD binding)
- Rob Herring `<robh@kernel.org>`
- Krzysztof Kozlowski `<krzk+dt@kernel.org>`
- Conor Dooley `<conor+dt@kernel.org>`
- `devicetree@vger.kernel.org` (binding patches)
- `linux-sound@vger.kernel.org`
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

The `mainline-next` branch is rebased onto upstream `master`:

- All 126 patches apply cleanly on top of upstream `master`; the series keeps
  the clean-rebuild headers, per-patch numbering, diffstats and cover letters,
  with the recorded `base-commit` footer bumped to `master`.
- The display series was consolidated from 61 incremental patches into 35
  coherent per-component patches.  Fixups (DSI takeover/shadow/ULPS/D-PHY
  quirks, DDP quirk data, gamma LUT size) are folded into the component
  patches that introduce the code.
- DTS changes now live in the series that owns the device.  The old
  `arm64-dts` grab-bag was split: base SoC/board/ramoops/firmware carveouts
  stay in `arm64-dts`; SCPSYS, PMIC, UFS, GPU, watchdog, display, SPI, touch,
  SCP/sensorhub, AUXADC, keys/keypad/haptic, efuse cells, thermal, LVTS, CPU
  DVFS, LED and charging DTS companions moved into their subsystem series.
  Fixups (UFS MCQ/clock table, 32 kHz oscillator, sensorhub split, etc.) are
  folded into the patch that introduces the node.
- The old `iio` VCDT fix is merged into `adc`; `input` owns PMIC keys, keypad
  and haptic DTS; `maintainers` holds the MAINTAINERS additions for all files.
- The earlier review fixes (eFuse endian/layout handling, binding example
  fixes, bq25890 per-chip quirk split, CW2217 profile-size validation,
  `Fixes:`/`Cc: stable` tags on the MT6358 VCDT and long-press reset fixes,
  LVTS per-SoC infrastructure split, thermal calibration documentation) are
  retained in the rebuilt series.
- `audio/0001`-`0009`, `maintainers/0002`: the audio branch boots on hardware
  (FS1599, `mt6358-sound`, MT6789 AFE, card0 `mt6789-mt6366` and ACCDET jack
  probe).  The routing lives in the UCM2 HiFi profile under `tools/ucm2/`;
  without it `Playback_1` fails with "no backend DAIs enabled".  End-to-end
  playback with the profile installed is pending.

Intentionally deferred because they need rework or design decisions:

- Thermal/tree cleanup: decide whether the monitor-only board-NTC and PMIC
  zones (`thermal/0003`) need trips (they currently log `No trip points
  found`) using hardware-backed limits, and sort the `soc` children in
  `mt6789.dtsi` by unit-address — a mainline node-ordering convention
  reviewers will ask for (the nodes are currently grouped by subsystem, not
  by address).
- Resolve the MediaTek provenance noted below.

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
- `sound/soc/mediatek/mt8186/mt6789-mt6366.c`
- `sound/soc/codecs/mt6358-accdet.c`
- `sound/soc/codecs/fs1599.c`
- `include/dt-bindings/power/mediatek,mt6789-power.h`
- `arch/arm64/boot/dts/mediatek/mt6789.dtsi`
- `arch/arm64/boot/dts/mediatek/mt6789-advan-x1.dts`

Files implementing MediaTek firmware/register protocols without an explicit
provenance statement in the patch message:

- `drivers/remoteproc/mtk_scp_rv55.c`
- `drivers/iio/common/mtk_scp_sensorhub/mtk_scp_sensorhub.c`

## Pre-send checklist

- [x] `patches/series` applies cleanly to upstream `master` (commit
      `64d0b2eb8742862beb59c400a33fafcf924f1165`); only two `MAINTAINERS`
      hunks land with a line offset and the final MT6789 DTS is byte-identical
      to the previous `main` tree.
- [x] Every series has a cover letter, per-patch `[PATCH N/M]` numbering and
      fresh diffstats.
- [x] `checkpatch --strict` (CI ignores `FILE_PATH_CHANGES,UNKNOWN_COMMIT_ID`)
      reports 0 errors and 0 warnings for all 126 patches; remaining CHECKs
      are the pinctrl pin tables (188 lines ending in `(`), 3 alignment
      checks, 1 intentional atomic-path `udelay()` and 1 blank-line check.
- [x] `dt_binding_check` and `dtbs_check` were clean for the original series;
      the DTS snapshot in `dts/` matches the applied tree.
- [ ] Re-run `dt_binding_check` and `dtbs_check` on a machine with dtschema
      before sending for the newly added PMIC/thermal/power/audio bindings and
      DTS patches (`input`, `adc`, `nvmem`, `thermal`, `lvts`, `leds`, `power`,
      `audio`, `display`, `arm64-dts`, etc.); the earlier pass did not cover
      every newly added binding.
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
      `regulator-haptic` vibration. The audio branch boot/probe is verified on
      the same board (card0 `mt6789-mt6366`, FS1599, AFE and ACCDET jack);
      playback with the UCM2 HiFi profile is still pending.
- [ ] Provenance of the MediaTek-copyright files, the vendor-derived files
      listed above and the MT6366 PMIC thermal calibration derivation is
      resolved (permission and `Co-developed-by:` / sign-offs from the
      original authors).
- [ ] `git send-email --dry-run` shows the expected To/Cc and threading.

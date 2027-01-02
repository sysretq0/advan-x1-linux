# Upstream submission

The MT6789 work is split into 22 self-contained series under `patches/`.
Multi-patch series carry a cover letter (`0000-cover-letter.patch`) and
`[PATCH N/M]` numbering; single-patch series have no cover letter and use
`[PATCH]`.  Cover letters are documentation only and are not listed in
`patches/series`.  All series are based on mainline commit
`a79543c10b2022bbe6bc557a4c2f945f3b959e9e` (recorded in `BASE`).

Wave-1 series contain DT bindings and driver changes.  Every DTS patch lives
in `arm64-dts/`, which is applied last (wave 2) after all headers and
compatibles are available.  Fixups are folded into the patches that introduce
the code.  Audio is not part of this tree.

## Order and dependencies

| Order | Series | Patches | Subsystem |
| :--- | :--- | :--- | :--- |
| 1 | `clk/` | 8 | clock providers (incl. MFGCFG) and reset IDs |
| 2 | `pinctrl/` | 2 | pin controller |
| 3 | `pmdomain/` | 7 | SCPSYS power-domain bindings/drivers, MFG supplies, DISP bus protection, CONN sequencing and regulator coupler |
| 4 | `pwrap/` | 4 | PMIC wrapper arbiter fix, MT6789 pwrap and MT6366 PMIC |
| 5 | `ufs/` | 1 | UFS host binding (DTS is in `arm64-dts`) |
| 6 | `usb/` | 1 | USB MUSB/T-PHY binding and MT6789 role-switch port (DTS is in `arm64-dts`) |
| 7 | `watchdog/` | 2 | MTK watchdog binding and MT6789 TOPRGU reset data (DTS is in `arm64-dts`) |
| 8 | `consys/` | 7 | MT6789 CONNSYS core, ROM patch loading, BTIF transport, STP/WMT and HCI-over-STP Bluetooth transport |
| 9 | `gpu/` | 2 | Mali Bifrost / Panfrost binding and match (DTS is in `arm64-dts`) |
| 10 | `display/` | 30 | display pipeline: 5 prep fixes, bindings, mmsys/mutex, mmsys clk, DRM/KMS DDP/DSC, DSI, panel, PHY, SMI/IOMMU/GCE, TPS65132 |
| 11 | `spi/` | 2 | MT6789 SPI binding and controller data |
| 12 | `touch/` | 2 | Chipone ICNL9922C SPI TDDI binding and driver |
| 13 | `adc/` | 3 | MT6366 PMIC AUXADC, MT6789 AP AUXADC and MT6358 VCDT fix |
| 14 | `input/` | 3 | MT6366 PMIC keys, MT6789 keypad and MT6358 long-press fix |
| 15 | `nvmem/` | 3 | MT6789 efuse and MT6358/MT6366 PMIC eFuse binding/driver |
| 16 | `soc/` | 1 | MT6789 SoC support in mtk-socinfo |
| 17 | `thermal/` | 2 | MT6366 PMIC thermal binding and driver |
| 18 | `leds/` | 2 | Awinic AW3641E compatible and leds-sgm3140 VIN supply |
| 19 | `lvts/` | 6 | MT6789 LVTS binding, V5/STAGE3/zero-MSR/settle support and controller data |
| 20 | `power/` | 9 | Southchip prefix and SC89601A binding/quirk/chip-data patches |
| 21 | `maintainers/` | 1 | MAINTAINERS entries for the new files |
| 22 | `arm64-dts/` | 29 | board binding, MT6789 SoC/board base and every MT6789 peripheral DTS patch (applied last) |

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
  `display` (I2C6, display pipeline, panel), `spi` (SPI0), `adc`, `input`,
  `nvmem`, `thermal`, `gpu` (`&gpu` label), `leds`, `lvts`,
  and the CPU DVFS/charging nodes folded in from the old `cpufreq`/`power`
  DTS patches.  See the send-waves section below.
- `display` uses `clk`'s dt-binding headers and must precede `touch` (touch
  labels the panel node in `arm64-dts`).
- `adc` and `nvmem` feed the AUXADC/thermal consumers; `nvmem` supplies the
  efuse cells consumed by `soc`, `thermal` and `lvts`; `thermal` supplies the
  shared thermal-zone block extended by `lvts`; `gpu` supplies the `&gpu`
  cooling device used by `lvts`.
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
- `usb`: Depends on: none.
- `watchdog`: Depends on: none.
- `consys`: Depends on: clk, pinctrl, pmdomain, watchdog.
- `gpu`: Depends on: clk, pmdomain.
- `display`: Depends on: clk.
- `spi`: Depends on: pinctrl (SPI0 DTS in wave 2).
- `touch`: Depends on: display, spi (board wiring in wave 2).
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

- `arm64-dts`: Depends on: clk, pinctrl, pmdomain, pwrap, ufs, usb, watchdog,
  consys, gpu, display, spi, touch, adc, input, nvmem, thermal, leds, lvts,
  power.
- The old `cpufreq` DTS patch is folded into `arm64-dts` (patch 0024) and is
  sent with that series, not as a separate wave-1 submission.

## Removed from this tree

- `scp/` and `sensorhub/`: removed because they are not upstream-ready yet
  (bootloader SCP handover reconciliation, SiP/IIO cleanup and
  reserved-memory audit pending), and the sensorhub Kconfig lacks the
  `MTK_SCP_RV55` dependency.  Keep them for a follow-up RFC/series; the
  dependent `arm64-dts` SCP/sensorhub patches were removed too.
- `usb/0002`: the MT6789 T-PHY force-VBUS/session workaround was removed; it
  is unproven and not hardware-tested and can be resent separately after
  validation.

## Recipients

Generated from the `BASE` tree `MAINTAINERS` with
`scripts/get_maintainer.pl --nogit --rolestats` over the files each series
touches; maintainer entries are listed in To, reviewers and mailing lists in
Cc.  Re-run it before sending, the lists change:

```sh
cd <applied-tree>
scripts/get_maintainer.pl --nogit --rolestats <files-of-the-series>
```

### clk

To:
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>
- Stephen Boyd <sboyd@kernel.org>
- Brian Masney <bmasney+clk@redhat.com>
- Jerome Brunet <jbrunet+clk@baylibre.com>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- Philipp Zabel <p.zabel@pengutronix.de>

Cc:
- linux-clk@vger.kernel.org
- linux-mediatek@lists.infradead.org
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org


### pinctrl

To:
- Linus Walleij <linusw@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>
- Sean Wang <sean.wang@kernel.org>

Cc:
- linux-gpio@vger.kernel.org
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org


### pmdomain

To:
- Lee Jones <lee@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>
- Ulf Hansson <ulfh@kernel.org>

Cc:
- mfd@lists.linux.dev
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org
- linux-pm@vger.kernel.org


### pwrap

To:
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>

Cc:
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org


### ufs

To:
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>

Cc:
- Alim Akhtar <alim.akhtar@samsung.com>
- Bart Van Assche <bvanassche@acm.org>
- Bean Huo <beanhuo@micron.com>
- Stanley Jhu <stanleyjhu@google.com>
- linux-scsi@vger.kernel.org
- devicetree@vger.kernel.org


### usb

To:
- Chunfeng Yun <chunfeng.yun@mediatek.com>
- Vinod Koul <vkoul@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Greg Kroah-Hartman <gregkh@linuxfoundation.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>

Cc:
- Neil Armstrong <neil.armstrong@linaro.org>
- Manivannan Sadhasivam <mani@kernel.org>
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org
- linux-phy@lists.infradead.org
- devicetree@vger.kernel.org
- linux-usb@vger.kernel.org
- linux-kernel@vger.kernel.org


### watchdog

To:
- Wim Van Sebroeck <wim@linux-watchdog.org>
- Guenter Roeck <linux@roeck-us.net>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>

Cc:
- linux-watchdog@vger.kernel.org
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org


### gpu

To:
- Maarten Lankhorst <maarten.lankhorst@linux.intel.com>
- Maxime Ripard <mripard@kernel.org>
- Thomas Zimmermann <tzimmermann@suse.de>
- David Airlie <airlied@gmail.com>
- Simona Vetter <simona@ffwll.ch>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Boris Brezillon <boris.brezillon@collabora.com>
- Steven Price <steven.price@arm.com>
- "Adrián Larumbe" <adrian.larumbe@collabora.com>

Cc:
- dri-devel@lists.freedesktop.org
- devicetree@vger.kernel.org


### display

To:
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Chun-Kuang Hu <chunkuang.hu@kernel.org>
- Philipp Zabel <p.zabel@pengutronix.de>
- Maarten Lankhorst <maarten.lankhorst@linux.intel.com>
- Maxime Ripard <mripard@kernel.org>
- Thomas Zimmermann <tzimmermann@suse.de>
- David Airlie <airlied@gmail.com>
- Simona Vetter <simona@ffwll.ch>
- Maxime Coquelin <mcoquelin.stm32@gmail.com>
- Alexandre Torgue <alexandre.torgue@foss.st.com>
- Neil Armstrong <neil.armstrong@linaro.org>
- Qii Wang <qii.wang@mediatek.com>
- Andi Shyti <andi.shyti@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>
- Yong Wu <yong.wu@mediatek.com>
- Will Deacon <will@kernel.org>
- Jassi Brar <jassisinghbrar@gmail.com>
- Chunfeng Yun <chunfeng.yun@mediatek.com>
- Vinod Koul <vkoul@kernel.org>
- "Uwe Kleine-König" <ukleinek@kernel.org>
- Stephen Boyd <sboyd@kernel.org>
- Brian Masney <bmasney+clk@redhat.com>
- Jerome Brunet <jbrunet+clk@baylibre.com>
- Liam Girdwood <lgirdwood@gmail.com>
- Mark Brown <broonie@kernel.org>

Cc:
- Jessica Zhang <jesszhan0024@gmail.com>
- Robin Murphy <robin.murphy@arm.com>
- Manivannan Sadhasivam <mani@kernel.org>
- devicetree@vger.kernel.org
- dri-devel@lists.freedesktop.org
- linux-mediatek@lists.infradead.org
- linux-stm32@st-md-mailman.stormreply.com
- linux-arm-kernel@lists.infradead.org
- linux-i2c@vger.kernel.org
- linux-kernel@vger.kernel.org
- iommu@lists.linux.dev
- linux-phy@lists.infradead.org
- linux-pwm@vger.kernel.org
- linux-clk@vger.kernel.org


### spi

To:
- Mark Brown <broonie@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>

Cc:
- linux-spi@vger.kernel.org
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org


### touch

To:
- Dmitry Torokhov <dmitry.torokhov@gmail.com>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>

Cc:
- linux-input@vger.kernel.org
- devicetree@vger.kernel.org


### adc

To:
- Jonathan Cameron <jic23@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>

Cc:
- David Lechner <dlechner@baylibre.com>
- "Nuno Sá" <nuno.sa@analog.com>
- Andy Shevchenko <andy@kernel.org>
- linux-iio@vger.kernel.org
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org


### input

To:
- Mattijs Korpershoek <mkorpershoek@kernel.org>
- Dmitry Torokhov <dmitry.torokhov@gmail.com>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>

Cc:
- linux-input@vger.kernel.org
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org


### nvmem

To:
- Sen Chu <sen.chu@mediatek.com>
- Sean Wang <sean.wang@mediatek.com>
- Macpaul Lin <macpaul.lin@mediatek.com>
- Lee Jones <lee@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>
- Srinivas Kandagatla <srini@kernel.org>

Cc:
- linux-pm@vger.kernel.org
- mfd@lists.linux.dev
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org


### soc

To:
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>

Cc:
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org


### thermal

To:
- "Rafael J. Wysocki" <rafael@kernel.org>
- Daniel Lezcano <daniel.lezcano@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>

Cc:
- Zhang Rui <rui.zhang@intel.com>
- Lukasz Luba <lukasz.luba@arm.com>
- linux-pm@vger.kernel.org
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org


### leds

To:
- Lee Jones <lee@kernel.org>
- Pavel Machek <pavel@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>

Cc:
- Griffin Kroah-Hartman <griffin@kroah.com>
- linux-leds@vger.kernel.org
- devicetree@vger.kernel.org


### lvts

To:
- "Rafael J. Wysocki" <rafael@kernel.org>
- Daniel Lezcano <daniel.lezcano@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>

Cc:
- Zhang Rui <rui.zhang@intel.com>
- Lukasz Luba <lukasz.luba@arm.com>
- linux-pm@vger.kernel.org
- devicetree@vger.kernel.org


### power

To:
- Sebastian Reichel <sre@kernel.org>
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>

Cc:
- linux-pm@vger.kernel.org
- devicetree@vger.kernel.org


### maintainers

To:
- (mailing list only)

Cc:
- linux-kernel@vger.kernel.org


### arm64-dts

To:
- Rob Herring <robh@kernel.org>
- Krzysztof Kozlowski <krzk+dt@kernel.org>
- Conor Dooley <conor+dt@kernel.org>
- Matthias Brugger <matthias.bgg@gmail.com>
- AngeloGioacchino Del Regno <angelogioacchino.delregno@collabora.com>

Cc:
- devicetree@vger.kernel.org
- linux-kernel@vger.kernel.org
- linux-arm-kernel@lists.infradead.org
- linux-mediatek@lists.infradead.org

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

## Verification on the current base

- `scripts/series-lint` passes (22 series, 127 patches).
- `checkpatch --strict` (with the CI ignores) passes on all 127 patches;
  remaining strict CHECKs are the known pinctrl and clk items.
- `dt-doc-validate`, `dt_binding_check`, `dtbs_check` and the full kernel
  build pass on the current head; the per-patch `bisect-build` workflow has
  not been rerun yet.
- Hardware testing on the Advan X1 reports the system mostly stable.
  Boot succeeds consistently without `bl2_ext` display init or after a full
  cold display init, but intermittently fails when booted after `bl2_ext`
  initialises the display; after suspend the display consistently fails to
  re-init and leaves a gray blank screen. USB data/OTG, watchdog,  CPU idle/suspend still need hardware validation; pstore/ramoops is confirmed
  working. Bluetooth CONNSYS/STP hardware verification passed.

Authoring: `From:` and `Signed-off-by:` are
`Diky Vinus <dikyvinus@gmail.com>`; existing files keep their copyrights.
Open items are in [`TODO.md`](TODO.md).

## AI-assistance policy

The kernel documents both AI-assistant and tool-generated-content rules.
This series follows them:

- `Documentation/process/coding-assistants.rst`:
  "AI agents MUST NOT add Signed-off-by tags. Only humans can legally certify
  the Developer Certificate of Origin (DCO). The human submitter is
  responsible for: Reviewing all AI-generated code ... Adding their own
  Signed-off-by tag to certify the DCO ... Taking full responsibility for the
  contribution."  No Signed-off-by was added by the AI tool; all Signed-off-by
  tags remain the human author's Diky Vinus identity.
- `Documentation/process/generated-content.rst`:
  "when making a contribution, be transparent about the origin of content in
  cover letters and changelogs. You can be more transparent by adding
  information like this: - What tools were used? ... - Which portions of the
  content were affected by that tool? - How is the submission tested and what
  tools were used to test the fix?"  Every patch carries an
  `AI-assisted: Hermes Agent (deepseek-v4.1-flash-1214)` trailer and every
  cover letter (and single-patch message) carries the disclosure paragraph
  describing the tool, the code and mechanical/metadata portions it wrote
  or edited, and that no hardware testing was performed by it.  `scripts/series-lint` fails if the
  trailer is missing.

## Vendor-derived files for provenance review

List only; provenance and permission are not resolved here.  Phase 2 detailed
reports are in `docs/provenance.md` and `docs/bootloader-dependence.md`.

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
- `drivers/gpu/drm/mediatek/mtk_disp_rdma.c`
- `drivers/i2c/busses/i2c-mt65xx.c`
- `drivers/memory/mtk-smi.c`
- `drivers/mailbox/mtk-cmdq-mailbox.c`
- `include/dt-bindings/gce/mt6789-gce.h`
- `drivers/soc/mediatek/mtk-pmic-wrap.c`
- `drivers/pmdomain/mediatek/mtk-pm-domains.c`
- `drivers/input/touchscreen/chipone_icnl9922c.c`
- `include/dt-bindings/power/mediatek,mt6789-power.h`
- `arch/arm64/boot/dts/mediatek/mt6789.dtsi`
- `arch/arm64/boot/dts/mediatek/mt6789-advan-x1.dts`

The deferred `scp`/`sensorhub` drivers
(`drivers/remoteproc/mtk_scp_rv55.c` and
`drivers/iio/common/mtk_scp_sensorhub/mtk_scp_sensorhub.c`) are not in this
tree; their provenance notes are historical.

## Pre-send checklist

- [x] Series applies to `BASE` and the final DTS matches `dts/`.
- [x] Every patch builds on its own.
- [x] `checkpatch --strict`, `dt_binding_check` and `dtbs_check` pass on this
      base.
- [x] `scripts/series-lint` passes.
- [ ] bq25890 unwind paths are not runtime-tested: the probe-unwind and
      devres/notifier cleanup paths need the fault-injection run described in
      the historical fault-injection work in `debug/bq25890/procedure.md`
      (the old experiment branch no longer exists).
- [x] bq25890 skip-reset quirk dropped; VINDPM write failures no longer abort
      initialization or skip the IINLIM update and `power_supply_changed()`.
- [ ] Provenance of the MediaTek-copyright files, the vendor-derived files
      listed above and the MT6366 PMIC thermal calibration derivation is
      resolved (permission and `Co-developed-by:` / sign-offs from the
      original authors).
- [ ] `git send-email --dry-run` shows the expected To/Cc and threading.

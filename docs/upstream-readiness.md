# Upstream readiness audit (Phase 0)

Audit of `sysretq0/advan-x1-linux` `main` (`f1c29c6`) against the pinned
upstream base **Linux v7.4-rc6** (`292ac9b693fa0ccb541abb54c60a8507507ce364`).
No patch file was changed in this phase.  (Phase 1 supersedes the layout and
base-footer findings below; Phase 2 adds the provenance, bootloader and
suspend audits; Phase 3 adds quirk classification/test images, the test
protocol, CI hardening and the vendor provenance map; see `docs/submission.md`
for the current 22-series wave layout.) All upstream file:line citations below
are from v7.4-rc6 unless explicitly stated otherwise.

Method: parsed all 126 patches in 23 series, tested the complete series with
`git am` on a full-history v7.4-rc6 worktree, ran `checkpatch.pl --strict` on
every applied patch with full history (no ignores), and compared the applied
DTS with the `dts/` snapshot. Counts and lists below are machine-derived from
the tree.

## 1. Hypothesis re-verification (H1-H7)

### H1 - Identity

**Observed: 3 patches, not 4; one file has a CoreShift copyright line, not
several.** 123 of 126 patches use `Diky Vinus <dikyvinus@gmail.com>` in both
`From:` and `Signed-off-by:`.

CoreShift identity (`324514544+sysretq0@users.noreply.github.com`):

- `patches/arm64-dts/0003-arm64-dts-mediatek-add-MT6789-imp_iic_wrap-clock-controller-no.patch`
  - `From: CoreShift` at `:2`, `Signed-off-by: CoreShift` at `:12`.
- `patches/arm64-dts/0004-arm64-dts-mediatek-add-UART0-pinctrl-state-on-the-Advan-X1.patch`
  - `From: CoreShift` at `:2`, `Signed-off-by: CoreShift` at `:9`.
- `patches/pwrap/0001-soc-mediatek-pwrap-skip-watchdog-source-and-init-on-arbiter-So.patch`
  - `From: CoreShift` at `:2`, `Signed-off-by: CoreShift` at `:16`.

CoreShift copyright: exactly one added file line,
`patches/display/0018-dt-bindings-mailbox-mediatek-add-MT6789-GCE.patch` adds
`include/dt-bindings/gce/mt6789-gce.h:37`:
`Copyright (C) 2026 CoreShift <324514544+sysretq0@users.noreply.github.com>`.

The review's old numbering (arm64-dts 0011-0013) does not exist in current
`main`; current `arm64-dts` has 6 patches.

### H2 - Provenance

**Observed: 11 new files with MediaTek copyright (matches H2); the docs list
has 38 entries, not ~35, and omits 17 of the 38 new files while listing 17
modified existing files.**

MediaTek-copyright new files (exact 11):

- `include/dt-bindings/clock/mt6789-clk.h` (`clk/0001`)
- `include/dt-bindings/reset/mt6789-resets.h` (`clk/0001`)
- `include/dt-bindings/pinctrl/mediatek,mt6789-pinfunc.h` (`pinctrl/0001`)
- `drivers/clk/mediatek/clk-mt6789-apmixedsys.c` (`clk/0003`)
- `drivers/clk/mediatek/clk-mt6789-topckgen.c` (`clk/0004`)
- `drivers/clk/mediatek/clk-mt6789-infracfg_ao.c` (`clk/0005`)
- `drivers/clk/mediatek/clk-mt6789-imp_iic_wrap.c` (`clk/0006`)
- `drivers/clk/mediatek/clk-mt6789-mfgcfg.c` (`clk/0008`)
- `drivers/pinctrl/mediatek/pinctrl-mt6789.c` (`pinctrl/0002`)
- `drivers/pinctrl/mediatek/pinctrl-mtk-mt6789.h` (`pinctrl/0002`)
- `drivers/pmdomain/mediatek/mt6789-pm-domains.h` (`pmdomain/0003`)

`docs/submission.md:309-356` contains three lists: 11 MediaTek-copyright
files, 25 files whose messages/comments state vendor-derived register
data/tables/sequences (lines 326-350), and 2 firmware/register-protocol files
(lines 355-356), total **38 entries**.

Inventory mismatch (found on re-derivation):

- 17 of the 38 new files are not listed anywhere in that inventory:
  10 bindings under `Documentation/devicetree/bindings/`, `drivers/clk/mediatek/clk-mt6789-mm.c`,
  `drivers/iio/common/mtk_scp_sensorhub/Kconfig`,
  `drivers/iio/common/mtk_scp_sensorhub/Makefile`,
  `drivers/nvmem/mt6358-efuse.c`,
  `drivers/power/supply/cw2217_battery.c`,
  `drivers/soc/mediatek/mt6789-mmsys.h`,
  `include/dt-bindings/memory/mt6789-larb-port.h`.
- Conversely 17 listed paths are existing files modified by patches, not new
  files.
- The listed inventory names no vendor release/commit; messages refer only to
  "MediaTek's downstream kernel" / "the vendor BSP" / `mp01-kernel` without a
  release identifier (searched across `docs/`, `README.md`, and patches).

Firmware blobs: 3 tracked binary files exist under `initramfs/lib/firmware/`
(71,792 B `chipone/icnl9922c.bin`; 757,973 B
`mediatek/mt6789/scp_rv55.bin`; 274,496 B
`mediatek/mt6789/scp_rv55_dram.bin`). No patch contains a binary diff
(`GIT binary patch`/`Binary files` count = 0). Redistribution permission is
explicitly unresolved (`README.md:115-118`).

### H3 - Bootloader dependence

**Observed: "bootloader" appears 22 times in 13 patch files (23 times
including `patches/arm64-dts/0000-cover-letter.patch:9`).** `firmware-name`
appears in 6 patch files (12 occurrences), matching the ~6 claim if that is
what it meant.

Bootloader mentions by file (patch-file line):

- `clk/0005` :11, :15
- `display/0020` :64
- `display/0021` :10, :158
- `display/0027` :15, :184, :655, :726, :919
- `display/0029` :129
- `watchdog/0002` :7
- `arm64-dts/0004` :7; `0005` :6, :37; `0006` :7
- `power/0004` :7
- `ufs/0002` :36
- `pwrap/0001` :10, :26, :38; `pwrap/0003` :18

`firmware-name` patches: `scp/0001` (:63, :75, :94), `scp/0002` (:317,
:320, :321, :324), `scp/0003` (:72), `touch/0001` (:60, :90), `touch/0002`
(:800), `touch/0003` (:66).

Reserved-memory/bootloader-window patches: `arm64-dts/0005` (bootloader
ramoops window at 0x48090000, lines 6 and 37), `arm64-dts/0006` (8 no-map
regions for SPM/modem/CCCI), `scp/0003` (`scp_share_mem` 0x8f000000 and
`scp_mem` 0xbf800000), `sensorhub/0003` (references `scp_share_mem`).

The review's "~20 patch files" overstates the current file count (13); 22
matches the occurrence count in patch files.

### H4 - Display

**Observed: 35 patches, not 61; patches 0037-0061 no longer exist.** The
series still touches the listed maintainer trees, but is consolidated.

Patch count by tree/topic (35 total):

| Tree/topic | Patches | Count |
| :--- | :--- | :---: |
| clk | 0006 | 1 |
| soc mmsys | 0005, 0007 | 2 |
| soc mutex | 0001, 0008, 0009 | 3 |
| drm/mediatek | 0002, 0010, 0011, 0019-0027 | 12 |
| panel | 0012, 0028 | 2 |
| phy | 0013, 0029 | 2 |
| i2c | 0003, 0014, 0030 | 3 |
| pwm | 0015, 0031 | 2 |
| iommu | 0004, 0017, 0033 | 3 |
| smi | 0016, 0032 | 2 |
| mailbox | 0018, 0034 | 2 |
| dts | 0035 | 1 |

Quirks still present after consolidation:

- Shadow-register bypass: `display/0020`-`0027` (8 patches; `BYPASS_SHADOW`
  in 0020, 0021, 0022, 0023, 0024, 0026, 0027; shadow handling also in 0025).
- Relay mode: `display/0020`, `0021`, `0023`, `0024`, `0025`, `0026` (6).
- "Golden settings": `display/0021` (RDMA thresholds/GDRDY period) and
  `display/0022` (RDMA GMC golden-setting calculation) (2 patches).
- ULPS / idle / takeover: `display/0027` (takeover, ULPS submode calls,
  `DSI_INTSTA` idle/completion polling) and `display/0029` (ULPS isolate
  submode, locked-PLL handover, busy-wait) (2 patches).

**Review missed a bisectability break:** `display/0027` uses
`PHY_MIPI_DPHY_SUBMODE_PRE_OE_EN` (:588), `..._SW_CTL_RELEASE` (:596) and
`..._ULPS_ISOLATE` (:786), but those enum constants are only introduced by the
later `display/0029` at :420-432. The v7.4-rc6 header ends at
`include/linux/phy/phy-mipi-dphy.h:278-287` with no such enum, so compiling
the tree after `display/0027` but before `display/0029` fails.

### H5 - Structure

**Observed: all 23 series have a cover letter and `[PATCH n/N]` numbering;
numbering and `patches/series` match disk exactly (126 entries, 126 files,
no duplicates, no missing).** The review's H5 claims are therefore stale for
every concrete example:

- `adc`, `input`, `leds`, `nvmem`, `scp`, `sensorhub`, `spi`, `touch` all
  have `0000-cover-letter.patch` and numbered patches.
- `power` has 13 patches, cover `[PATCH 00/13]`, patches 0001-0013.
- `ufs` and `watchdog` each have 2 patches (not single-patch), with covers.
- `arm64-dts` has 6 patches, cover `[PATCH 00/06]`, patches 0001-0006.
- Single-patch series with cover letters are `cpufreq`, `maintainers`, `soc`.

**But DTS patches remain inside non-DTS series:** 26 DTS-modifying patches
across 19 series (review named only `sensorhub/0003` and `touch/0003`;
`display` has **1** DTS patch `0035`, not three):

- `adc`: 0004; `arm64-dts`: 0002-0006; `cpufreq`: 0001; `display`: 0035;
  `gpu`: 0003; `input`: 0004-0006; `leds`: 0003; `lvts`: 0008;
  `nvmem`: 0004-0005; `pmdomain`: 0006; `power`: 0013; `pwrap`: 0005;
  `scp`: 0003; `sensorhub`: 0003; `spi`: 0003; `thermal`: 0003;
  `touch`: 0003; `ufs`: 0002; `watchdog`: 0002.
- The 4 series without DTS patches are `clk`, `maintainers`, `pinctrl`, `soc`.

**H5 conflict edge cannot be satisfied as stated without resolving
`display/0035`:** `display/0035` modifies `arch/arm64/boot/dts/mediatek/mt6789.dtsi`
and `mt6789-advan-x1.dts`, which are created by `arm64-dts/0002`. If
`arm64-dts` (including 0002) moves to the very end of `patches/series`, and
`display/0035` remains in `display` before it, `display/0035` has no files to
patch. Keeping `display/0035` earlier also relies on headers added by
`clk/0001`, `pinctrl/0001`, `pmdomain/0001` (and the include line added by
`pmdomain/0006`), `display/0017-0018`, and `lvts/0001`. This is an
unsatisfiable ordering edge, not a silent reorder: either `display/0035` must
also move (with the other DTS patches) or `arm64-dts/0002` cannot move last.

DTS dependency inventory derived from includes/symbols (all currently resolved
under the existing apply order):

- `arm64-dts/0002` includes `dt-bindings/clock/mt6789-clk.h` -> `clk/0001`.
- `arm64-dts/0004` includes `dt-bindings/pinctrl/mediatek,mt6789-pinfunc.h`
  -> `pinctrl/0001`.
- `pmdomain/0006` includes `dt-bindings/power/mediatek,mt6789-power.h`
  -> `pmdomain/0001`; adds that include to `mt6789.dtsi`.
- `display/0035` includes `dt-bindings/gce/mt6789-gce.h` -> `display/0018`,
  `dt-bindings/memory/mt6789-larb-port.h` -> `display/0017`,
  `dt-bindings/pinctrl/mediatek,mt6789-pinfunc.h` -> `pinctrl/0001`; uses
  `MT6789_POWER_DOMAIN_*` from `pmdomain/0001` (include added in
  `pmdomain/0006`) and `MT6789_LVTS_*` from `lvts/0001`.
- `ufs/0002` includes `dt-bindings/reset/mt6789-resets.h` -> `clk/0001`.
- `lvts/0008` includes `dt-bindings/thermal/mediatek,lvts-thermal.h` (file
  exists in base, but `MT6789_*` constants are added by `lvts/0001` at
  patch lines 43-55) and `dt-bindings/thermal/thermal.h` (in base).
- Other DTS includes (`arm-gic.h`, `irq.h`, `gpio.h`, `input.h`, `common.h`,
  `usb/pd.h`, `mediatek,mt6397-regulator.h`, `mediatek,mt6358-auxadc.h`)
  exist in v7.4-rc6.

### H6 - Messages, length, SPDX

**Observed:** the current tree is much shorter/cleaner than the review's
counts, but thin behavior messages and 3 deprecated SPDX IDs remain.

- **Line length:** one stripped subject >75 columns:
  `patches/power/0013-arm64-dts-mediatek-mt6789-advan-x1-add-battery-charger-TCPC-an.patch` at 80 columns (`Subject:` at :4-5 folds it).
  The named old examples `arm64-dts` 0015/0023 do not exist (only 6 patches).
  Exactly one body line >75 columns: `patches/adc/0003-iio-adc-mt6359-auxadc-fix-MT6358-VCDT-request-bit-shift.patch` `Fixes:` line
  at :12 (83 columns); `checkpatch --strict` did not report it.
- **Deprecated SPDX:** exactly 3 new files use `GPL-2.0` instead of
  `GPL-2.0-only`: `drivers/phy/mediatek/phy-mtk-mipi-dsi-mt6789.c` (in
  `display/0029` :39), `drivers/pinctrl/mediatek/pinctrl-mt6789.c`
  (`pinctrl/0002` :73), `drivers/pinctrl/mediatek/pinctrl-mtk-mt6789.h`
  (`pinctrl/0002`; header).
- **Thin behavior-changing messages:** patches touching driver code with
  <=2 non-trailer body lines are `display/0026` (:6-7), `pmdomain/0005`
  (:6-7), `soc/0001` (:6-7), `spi/0002` (:6-7). With <=4 lines the
  behavior/quirks list also includes `display/0023` (:6-8), `display/0024`
  (:6-8), `display/0025` (:6-9), `display/0029`, `display/0030`, `display/0031`,
  `display/0034` (:6-9), `lvts/0002`, `lvts/0006`, `pmdomain/0004`,
  `power/0003`, `power/0005`, `power/0006`, `power/0012`, `gpu/0002`,
  `leds/0002`, `nvmem/0003`, `scp/0002`, `sensorhub/0002`.
  The review's old examples (`display` 0013/0014/0016/0043/0045,
  `arm64-dts` 0011) do not map to current files; `pmdomain/0005` does still
  exist and is 2 lines with no "what breaks without".
  Current quirk patches whose longer messages still omit a symptom/evidence:
  `display/0021`, `0022`, `0027`, `0029`, `power/0009`, `pmdomain/0004`.

### H7 - power/bq25890

**Observed: all three items confirmed.**

1. **skip-reset has no justification:** `patches/power/0009-power-supply-bq25890-add-SC89601A-skip-reset-quirk.patch` :6-10
   says the failure without skipping reset "is not documented in the series
   or datasheet material"; it enables `skip_reset` in SC89601A chip data
   (`power/0010` :64; patch also handles the legacy `linux,skip-reset`
   property at :33-36). No board evidence.
2. **TCPM/VINDPM early return:** `patches/power/0008-power-supply-bq25890-track-parent-power-supply-changes-on-SC89.patch` adds
   `bq25890_psy_work`; after `bq25890_set_absolute_vindpm()` it returns at
   :109-110 on error, before the `F_IINLIM` write at :113 and
   `power_supply_changed()` at :117. The pre-rework `main` patch ignored the
   VINDPM write errors and still programmed IINLIM, so this is a behavior
   change; upstream v7.4-rc6 has only `linux,skip-reset`
   (`drivers/power/supply/bq25890_charger.c:1433`) and no TCPM work to compare
   with.
3. **Unwind paths runtime-untested:** no test result exists in `main`;
   `README.md`/`docs/submission.md` list charger/Type-C hardware checks but no
   probe-unwind/fault-injection run. The only procedure is on the unmerged
   branch `origin/debug/bq25890-unwind` (`cb1cbf0`, file
   `debug/bq25890/procedure.md`), not in this tree and with no results.

## 2. Additional checks

### Thermal/LVTS follow-ups in current main

- **Fixes SHAs verified in v7.4-rc6:**
  `adc/0003` `Fixes: 3587914bf61d` matches `3587914bf61d...` ("iio: adc: Add
  support for MediaTek MT6357/8/9 Auxiliary ADC"), ancestor of v7.4-rc6; the
  buggy VCDT request bit is at v7.4-rc6
  `drivers/iio/adc/mt6359-auxadc.c:274`. `input/0003`
  `Fixes: 994673dc6657` matches `994673dc6657...` ("Input: mtk-pmic-keys - add
  support for MT6358"), ancestor of v7.4-rc6; the generic MT6358 register
  masks/positions are at `drivers/input/keyboard/mtk-pmic-keys.c:24-30,
  109-121`. Both carry `Cc: stable@vger.kernel.org`; no other patch has
  `Fixes:`/`Cc:` trailers.
- **CALSCALE:** `lvts/0002` adds an optional per-SoC `calscale` field and
  programs it only when non-zero; v7.4-rc6 computed `value = 0x300; value =
  LVTS_CALSCALE_CONF;` and never wrote it (`lvts_thermal.c:40,72,1197-1201`;
  `struct lvts_data` at :150-163 has no field). MT6789 sets
  `.calscale = LVTS_CALSCALE_CONF` (`lvts/0007` :115), so existing SoCs are
  unchanged. The value is documented only as the vendor/downstream ADC scale
  (`lvts/0002` :6-10; `lvts/0007` :8-14), not justified from a datasheet;
  provenance wording still needs the vendor source release.
- **LVTS compatible placement / split:** PMIC thermal and LVTS are separate
  series (`thermal/` 3 patches, `lvts/` 8 patches). Within `lvts`, the
  binding compatible is first (`lvts/0001`), optional infrastructure is
  0002-0006, and the MT6789 controller data + OF match is last (`lvts/0007`);
  DTS is 0008. That matches the "final controller data/OF match last" intent.
- **New-file omissions:** the thermal/LVTS provenance inventory still does not
  name a vendor release (see H2).

### Firmware binaries / blobs

Tracked binaries (all outside patches, all NUL-containing):
`initramfs/lib/firmware/chipone/icnl9922c.bin` (71,792 B),
`initramfs/lib/firmware/mediatek/mt6789/scp_rv55.bin` (757,973 B),
`initramfs/lib/firmware/mediatek/mt6789/scp_rv55_dram.bin` (274,496 B).
Patches only reference names via `firmware-name`; no binary patches.

### Copyright lines naming non-people

- `MediaTek Inc.` in the 11 files listed under H2.
- `CoreShift <324514544+sysretq0@users.noreply.github.com>` in
  `include/dt-bindings/gce/mt6789-gce.h:37`.
- `touch/0002` adds an attribution comment "Based on the Chipone/Motorola
  driver by Miao Defang <dfmiao@chiponeic.com>" (:74) without
  `Co-developed-by:`/SOB from that author; provenance review needed.
- All other copyright lines name `Diky Vinus` (person) or `Cadence Design
  Systems Inc.`/existing upstream holders in modified files.

### Fixes / Cc: stable usage

Only the two fixes above (`adc/0003`, `input/0003`) have `Fixes:` + `Cc:
stable`; both SHAs resolve in v7.4-rc6. The four generic display prep fixes
have no `Fixes:` tag even though they fix defects present in v7.4-rc6:
`display/0001` (NULL drvdata at `mtk-mutex.c:848-859`), `display/0002`
(`mtk_drm_drv.c:622-634, 1140-1149`), `display/0003`
(`i2c-mt65xx.c:1418-1424`), `display/0004`
(`mtk_iommu.c:1497, 1532-1533`). Phase 4 requires proven `Fixes:` tags before
sending them standalone.

### Phase 3 CI stall on rework/phase2-audit

CI run `50885147748` (kernel, head `40403e1`) failed because step 13
`Prepare kernel tree` timed out after 10 minutes (19:52:51Z to 20:03:03Z;
HTML step shows "The action 'Prepare kernel tree' has timed out after 10
minutes"). Job logs were not downloadable without admin rights (GitHub API
returned 403 "Must have admin rights to Repository", step log URL 404), so
the exact command inside the step cannot be quoted. `build/prepare-kernel.sh`
already uses `git clone --depth 1 --single-branch --branch "$LINUX_REF"`
(default `v7.4-rc6`), i.e. a shallow fetch of the pinned tag, not full
history; no kernel-job change was made. The checks run `50885147788` passed.
The separate `bisect-build.yml` workflow applies one patch at a time and
compiles affected directories; it complements the existing per-series CI
without changing `kernel.yml` behavior.

### Bisectability / apply / checkpatch / snapshot

- `git am` of all 126 patches in `patches/series` order on v7.4-rc6 succeeds
  cleanly (126/126).
- `checkpatch.pl --strict` on all 126 patches with full history: **0 errors,
  31 warnings, 193 checks**. All 31 warnings are `FILE_PATH_CHANGES` ("added,
  moved or deleted file(s), does MAINTAINERS need updating?"); the CI ignore
  list includes it (`checks.yml:83-84`) and `UNKNOWN_COMMIT_ID` is not needed
  because full history resolves the two `Fixes:` tags. Checks: 188
  "Lines should not end with a '('" (pinctrl tables), 3 alignment, 1
  `usleep_range` preference (intentional IRQ-disabled path), 1 blank line.
- `dts/mt6789.dtsi` and `dts/mt6789-advan-x1.dts` are byte-identical to the
  applied v7.4-rc6 tree (both diffs empty).
- **Base drift found:** all 23 cover-letter footers and all docs/CI/build
  defaults target `master` at `64d0b2eb8742862beb59c400a33fafcf924f1165`
  (`v7.4-769-g64d0b2eb8742`, 769 commits after v7.4), not pinned v7.4-rc6
  `292ac9b693fa`. Evidence: `README.md:7-8`, `docs/submission.md:6-7,
  272-274, 360-361`, `docs/kernel.md:3-4`, `docs/building.md:32`,
  `docs/ci.md:44`, `.github/workflows/checks.yml:19,29,54`,
  `.github/workflows/kernel.yml:31,159`, `build/prepare-kernel.sh:11,16`, and
  every `patches/*/0000-cover-letter.patch` `base-commit:` footer. Only two
  touched files differ between the two bases: `MAINTAINERS` and
  `drivers/i2c/busses/i2c-mt65xx.c` (v7.4-rc6 lines 1204-1237 place the
  timeout/ACK checks after the DMA buffer put; master commit `a73c61c59bf9`
  moved them before it). The series still applies to v7.4-rc6, but the
  recorded base and `Fixes:`/context expectations are against the newer tree.

## 3. Problem register

Severity: **blocker** = fixes the phase goal or blocks sending/CI; **major** =
maintainer would require rework; **minor** = mechanical/editorial.

| ID | Sev | Problem | Evidence | Fix phase |
| :--- | :---: | :--- | :--- | :---: |
| P0-01 | blocker | Series/docs/CI record a different base (`master`, `64d0b2`, v7.4-769) than the pinned v7.4-rc6 `292ac9b`; cover footers all wrong | see Base drift above; `README.md:7-8`, `docs/submission.md:6-7`, all cover `base-commit:` lines; base diff `drivers/i2c/busses/i2c-mt65xx.c:1204-1237` | 1 (metadata) |
| P0-02 | minor | Cover letters lack explicit `Depends on`/tested-on-hardware statements required before sending | all 23 `0000-cover-letter.patch`; only lvts/pinctrl/pwrap bodies mention hardware; no Depends lines | 1 |
| P1-01 | major | 3 patches use CoreShift identity in From/SOB instead of canonical Diky Vinus | `arm64-dts/0003:2,12`, `arm64-dts/0004:2,9`, `pwrap/0001:2,16` | 1 |
| P1-02 | minor | CoreShift copyright line in new header (do not change without owner decision) | `display/0018` adds `include/dt-bindings/gce/mt6789-gce.h:37` | 1 list/decision |
| P1-03 | minor | Non-person copyright holders + unattributed touch attribution | 11 MediaTek files; CoreShift line above; `touch/0002:74` "Based on ... Miao Defang" without Co-developed-by/SOB | 2 |
| P2-01 | major | 11 MediaTek-copyright files have no permission/Co-developed-by; docs inventory only | H2 list; `docs/submission.md:309-321`; `docs/submission.md:388-391` checklist open | 2 |
| P2-02 | major | Provenance inventory is incomplete/inconsistent and names no vendor release | 38 entries vs 38 new files: 17 new omitted, 17 existing listed; `docs/submission.md:305-356`; messages say "downstream/vendor BSP/`mp01-kernel`" | 2 |
| P2-03 | major | 3 firmware binaries tracked with unresolved redistribution/license | `initramfs/lib/firmware/{chipone/icnl9922c.bin,mediatek/mt6789/scp_rv55.bin,mediatek/mt6789/scp_rv55_dram.bin}`; `README.md:115-118` | 2 |
| P3-01 | major | Bootloader-state/dependence inventory missing; assumptions spread over 13 patches | 22 mentions in 13 files (H3 list); e.g. `display/0021:158`, `0027:655`, `0029:129`, `pwrap/0001:26,38`, `ufs/0002:36` | 2 |
| P3-02 | major | SCP firmware handover description conflicts with DT/driver | `README.md:64-67` says SCP firmware loaded by Loki-U-Boot; `scp/0002` requests/loads firmware via remoteproc; `scp/0003:48-54` reserves `scp_mem`; `sensorhub/0003` shares it | 2 |
| P4-01 | blocker | Display is not bisectable: `0027` references PHY submodes introduced by later `0029` | `display/0027:588,596,786`; `display/0029:420-432`; v7.4-rc6 `include/linux/phy/phy-mipi-dphy.h:278-287` has no enum | 4 |
| P4-02 | major | Display still monolithic across 11 trees; H4's 61-patch/0037-0061 description stale | 35 patches table; quirks in 0020-0027, 0029 | 3/4 |
| P4-03 | major | Display quirks lack symptom/evidence; several "vendor/golden/bootloader" justifications | `display/0021:10,158`, `0022:6-10`, `0023-0026:6-9`, `0027:6-24,655-666`, `0029:6-11,129` | 3/4 |
| P4-04 | major | Generic display fixes 0001-0004 lack proven `Fixes:`; bundled in display series | `display/0001-0004` messages; base lines `mtk-mutex.c:848-859`, `mtk_drm_drv.c:622-634`, `i2c-mt65xx.c:1418-1424`, `mtk_iommu.c:1497,1532-1533` | 4 |
| P5-01 | blocker | H5 DTS relocation ordering conflict: keeping `display/0035` in display while moving `arm64-dts` last leaves no base DTS file | `display/0035` hunks `arch/arm64/boot/dts/mediatek/mt6789{,-advan-x1}.dts{i,}`; created by `arm64-dts/0002`; current list arm64-dts idx 3, display idx 9 | 1 decision |
| P5-02 | major | 26 DTS patches live in 19 series; review named only sensorhub/touch; display has 1 not 3 | H5 list; `patches/series` order | 1 |
| P5-03 | major | DTS header/symbol dependency edges must be linted; all currently resolve, but lint must check symbols (`lvts/0001` modifies an existing header) | H5 dependency inventory; `lvts/0001` patch lines 43-55 (hunk `@@ -109,4 +109,18 @@`); `pmdomain/0006` adds include | 1 |
| P5-04 | minor | Single-patch series with covers are `cpufreq`, `maintainers`, `soc`; H5 claimed ufs/watchdog single | covers list; `ufs`/`watchdog` are 2 patches each | 1 |
| P6-01 | major | Thin behavior-changing messages without "what breaks without" | H6 list: `display/0023-0026,0028,0030,0031,0034`, `pmdomain/0005`, `lvts/0002,0006`, etc.; `arm64-dts` examples stale | 1 (add only repo evidence) |
| P6-02 | minor | One subject >75 cols (`power/0013` 80); one body line >75 (`adc/0003:12` Fixes 83); review's ~17/2 counts stale | H6 line list; `checkpatch --strict` 0 errors | 1 |
| P6-03 | minor | 3 new files use deprecated `GPL-2.0` instead of `GPL-2.0-only` | `display/0029:39`, `pinctrl/0002:73` (both files) | 1 |
| P7-01 | major | bq25890 skip-reset has no justification and is enabled for SC89601A | `power/0009:6-10`, `power/0009:33-36`, `power/0010:64` | 1 checklist / board test |
| P7-02 | major | bq25890 TCPM work returns early when VINDPM write fails, skipping IINLIM update and `power_supply_changed()`; changed from previous main | `power/0008:104-117`; old version in `39a5d62^:patches/power/0002...` ignored VINDPM errors; upstream v7.4-rc6 only `bq25890_charger.c:1433` | 1 checklist; driver fix deferred |
| P7-03 | major | bq25890 probe-unwind/devres paths not runtime-tested; fault-injection procedure only on unmerged debug branch | `origin/debug/bq25890-unwind` `cb1cbf0:debug/bq25890/procedure.md`; no result in `main` | 1 checklist / board boot |
| P8-01 | minor | `lvts/0002` CALSCALE rationale is vendor/downstream, no datasheet/board citation | `lvts/0002:6-10`; base v7.4-rc6 `lvts_thermal.c:40,72,1197-1201` (dead assignment) | 2 (provenance) |
| P8-02 | minor | `docs/submission.md` pre-send checklist is stale for base/hardware claims | `docs/submission.md:360-361` points to `master`/`64d0b2`; `docs/kernel.md:3-4` | 1/2 |

### Phase 2 problem-register status

| ID | Status |
| :--- | :--- |
| P0-01 | fixed Phase 1: BASE/docs/scripts/CI pinned to v7.4-rc6 (`292ac9b693fa...`) |
| P0-02 | fixed Phase 1: covers have base-commit, Depends on and documented Tested lines |
| P1-01 | fixed Phase 1: From/SOB canonical Diky Vinus on arm64-dts/0003,0004 and pwrap/0001 |
| P1-02 | fixed Phase 2 A: display/0018 now `Copyright (C) 2026 Diky Vinus <dikyvinus@gmail.com>`; no CoreShift/noreply left in patches/dts |
| P1-03 | open / flagged in Phase 2: 11 MediaTek-copyright files listed in docs/provenance.md; touch/0002 attribution has no permission statement; no legality decision made |
| P2-01 | open: documented in docs/provenance.md; MediaTek permission/sign-offs still unresolved |
| P2-02 | audited Phase 2: docs/provenance.md gives all 59 C/H rows, 47 bindings and 2 DTS; vendor release/source files are not in repo (UNKNOWN) |
| P2-03 | open: docs/provenance.md lists 3 tracked firmware blobs and all firmware-name refs; redistribution/license unresolved |
| P3-01 | fixed Phase 2: docs/bootloader-dependence.md inventories bootloader/firmware-state assumptions and owners |
| P3-02 | open: bootloader vs SCP remoteproc handover conflict documented in docs/bootloader-dependence.md (#15); needs design decision |
| P4-01 | fixed Phase 2 B: provider display/0027 (phy) ordered before user display/0029 (dsi); final tree byte-identical; no local compile (CI per instruction) |
| P4-02 | open: display restructuring is Phase 4 |
| P4-03 | open: Phase 3 quirk classification / Phase 4; Phase 2 suspend inventory adds power-transition evidence/suspected tags |
| P4-04 | open: Phase 4 (generic fixes standalone with proven Fixes:) |
| P5-01 | fixed Phase 1: display DTS moved to arm64-dts; arm64-dts applied last |
| P5-02 | fixed Phase 1: all 26 DTS patches consolidated in arm64-dts (27 entries including base) |
| P5-03 | fixed Phase 1: scripts/series-lint checks DTS headers/compatibles against base manifests and earlier providers |
| P5-04 | fixed Phase 1: single-patch covers dropped; cpufreq DTS-only series folded into arm64-dts |
| P6-01 | partially fixed Phase 1: display/0025 and 0029 evidence added; remaining thin messages listed as UNKNOWN in Phase 1 report |
| P6-02 | fixed Phase 1: subject/body widths wrapped/shortened; lint checks 75 columns |
| P6-03 | fixed Phase 1: three new files changed to GPL-2.0-only |
| P7-01 | open: pre-send checklist in docs/submission.md added skip-reset unjustified item |
| P7-02 | open: pre-send checklist added VINDPM early-return behavior-change item |
| P7-03 | open: pre-send checklist added unwind paths not runtime-tested item |
| P8-01 | audited Phase 2 in docs/provenance.md; CALSCALE remains vendor/downstream with no datasheet/board citation |
| P8-02 | fixed Phase 1: docs/submission.md and docs/kernel.md pinned to v7.4-rc6 |

### Phase 3 problem-register status

| ID | Status |
| :--- | :--- |
| P1-03 | open / flagged: docs/provenance-vendor-map.md measures all 59 source rows against `mp01-kernel` 5.10.233 and Motorola chipone `v3.4.3`; no legality decision |
| P2-01 | open: MediaTek permission/sign-offs still unresolved; vendor map provides evidence only |
| P2-02 | audited Phase 3: vendor releases named (Linux 5.10.233 commit `6ca3cc4`; Motorola chipone v3.4.3 commit `df9767e`); all 59 source rows mapped with normalized overlap, Jaccard and vendor function evidence in docs/provenance-vendor-map.md |
| P2-03 | open: 3 tracked firmware blobs and firmware-name refs remain; redistribution/license unresolved |
| P3-01 | fixed Phase 2: docs/bootloader-dependence.md inventory; Phase 3 links each bootloader-dependent display quirk to its row |
| P3-02 | open: bootloader vs SCP remoteproc handover conflict remains documented in docs/bootloader-dependence.md (#15); needs design decision |
| P4-01 | fixed Phase 2 B: provider display/0027 precedes user display/0029; final tree unchanged |
| P4-02 | open: display restructuring is Phase 4; quirks now classified in docs/display-quirks.md |
| P4-03 | classified Phase 3: 14 separable quirk groups (Q01-Q14) with evidence/UNKNOWN symptoms, bootloader links, power-transition tags and pinned-base mainline comparisons; 14 reverse patches + Q-ALL + control = 16 test images; all `git apply --check` proven |
| P4-04 | open: Phase 4 (generic fixes standalone with proven Fixes:) |
| P6-01 | partially fixed: quirk table records only repo evidence or UNKNOWN - needs board test; remaining thin messages unchanged |

Phase 3 additions: `docs/display-quirks.md`, `tests/quirk-reverts/` (14 Q
patches + Q-ALL), `docs/display-test-protocol.md`,
`tests/results-template.md`, `config/pm-test.configfrag` (inactive by
default), `.github/workflows/quirk-images.yml`,
`.github/workflows/bisect-build.yml`, and `docs/provenance-vendor-map.md`.
`patches/` and `patches/series` are unchanged.

## 4. Series ranking

Ranks describe content readiness after the Phase 1 mechanical fixes (identity,
covers, base footer, DTS relocation, SPDX, lint) unless a reason states a
substantive blocker.

| Series | Patches | Rank | Reason |
| :--- | :---: | :--- | :--- |
| `soc` | 1 | send-ready | One-line table entry, hardware-verified, no new files/provenance; drop single cover per Phase 1. |
| `cpufreq` | 1 | send-ready | DTS-only use of existing `mediatek,cpufreq-hw`; hardware-verified; DTS moves per H5. |
| `watchdog` | 2 | send-ready | Binding + DTS only; message states what breaks (watchdog resets board); DTS moves. |
| `ufs` | 2 | send-ready | Binding + DTS; clock-table/MCQ rationale documented; DTS moves. |
| `adc` | 4 | send-ready | Fixes SHA/Cc stable verified; no new vendor files; DTS moves; bindings thin but adequate. |
| `input` | 6 | send-ready | Fixes SHA/Cc stable verified; existing drivers; DTS patches move. |
| `spi` | 3 | send-ready | Binding + existing driver data; hardware-verified via touch; DTS moves. |
| `leds` | 3 | send-ready | Small existing-driver compatible/optional-supply change; hardware-verified; DTS moves. |
| `maintainers` | 1 | send-ready | Bookkeeping only; drop single cover; depends on final file list. |
| `arm64-dts` | 6 | needs-rework | 2 CoreShift-identity patches; must absorb all DTS and resolve `display/0035` ordering; bootloader carveouts/ramoops inventory pending Phase 2. |
| `pmdomain` | 6 | needs-rework | `mt6789-pm-domains.h` MediaTek copyright/provenance; thin behavior messages (0004/0005); DTS moves. |
| `pwrap` | 5 | needs-rework | `pwrap/0001` CoreShift identity; bootloader-skip/PMIC-init assumptions need Phase 2 inventory; DTS moves. |
| `clk` | 8 | needs-rework | 6 new MediaTek-copyright driver/header files; vendor-derived PLL/mux tables need Phase 2; bootloader clock assumptions. |
| `pinctrl` | 2 | needs-rework | 3 new MediaTek-copyright files (two GPL-2.0 SPDX); vendor pin table provenance. |
| `gpu` | 3 | needs-rework | No documented hardware validation for Panfrost/MFG path in README/docs; DTS moves; provenance/data review pending. |
| `nvmem` | 5 | needs-rework | New `mt6358-efuse.c` omitted from provenance inventory; vendor OTP sequence needs Phase 2; DTS moves. |
| `thermal` | 3 | needs-rework | New `mt6366_thermal.c` explicitly derived from downstream pmic_temp.c; calibration provenance unresolved; DTS moves. |
| `lvts` | 8 | needs-rework | Downstream-derived controller/calibration data in `lvts_thermal.c`; CALSCALE rationale vendor-only; DTS moves. |
| `power` | 13 | needs-rework | skip-reset unjustified, VINDPM early-return behavior bug, unwind untested; CW2217 provenance inventory gap; DTS moves. |
| `touch` | 3 | needs-rework | Firmware blob redistribution unresolved; driver attribution to Miao Defang lacks Co-developed-by/SOB; DTS moves. |
| `display` | 35 | hold/RFC | Provider/user ordering fixed Phase 2; 35 patches across 11 trees. Phase 3 classifies quirks (14 groups, 16 test images) and defines the board matrix; still requires the board test results and Phase 4 rebuild. |
| `scp` | 3 | hold/RFC | Out of scope per task; bootloader handover/inventory conflict; firmware blobs/provenance; DTS inside series. |
| `sensorhub` | 3 | hold/RFC | Out of scope per task; SCP/sensorhub design cleanup and bootloader/shared-memory reconciliation pending; DTS inside series. |

## 5. What needs a board boot / cannot be established here

- No board is available; none of the hardware claims above were re-validated.
  Boot testing needed for: every display quirk (Phase 3 matrix), display
  series bisectability/final picture, GPIO/pinctrl, PMIC/LVTS/thermal zones,
  CPU DVFS, UFS, GPU/Panfrost, charger/TCPM/SCP/sensorhub.
- Board tests needed specifically for H7: trigger bq25890 probe unwinds
  (debug fault-injection branch), verify whether SC89601A actually fails
  without skip-reset, and test VINDPM write-failure handling.
- Provenance/permission for MediaTek-copyright files, firmware binaries, and
  vendor-derived tables cannot be established from this tree. Phase 3 vendor
  map now records the available vendor releases and similarity evidence
  (`mp01-kernel` 5.10.233, Motorola chipone v3.4.3); no permission or legal
  conclusion is made, and the panel chipone driver/MT6789 reset binding have
  no vendor match in those trees.
- Phase 3 display quirk matrix: 16 images (control + Q01-Q14 + Q-ALL), with
  bootloader handed-over/off states, cold-boot, DPMS x10, idle, power-key and
  touch blank/unblank, and `pm_test=devices` x3 steps; failures in drivers
  without suspend callbacks are data, not regressions. No board result exists
  yet.
- Bootloader responsibilities cannot be split kernel-vs-U-Boot without the
  Phase 2 inventory and board tests; do not assume the kernel must compensate
  for LK/Loki state.
- The H5 `display/0035` ordering edge needs an owner decision before Phase 1
  moves DTS patches and/or `arm64-dts` to the end.

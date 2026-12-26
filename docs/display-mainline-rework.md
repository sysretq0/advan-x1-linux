# Display series mainline rework list

No code changes in this document; it is the rework plan for the display
series plus the display DT patch in `patches/arm64-dts/` and the display
power-domain gap in `patches/pmdomain/`. The patch numbers below refer to
the pre-rework 41-patch series; see "Execution status" for the current
34-patch numbering and what has been applied.

## Execution status

- **Step 1 (build break): done.** Moved the `mtk_dsi_get_dsc()` prototype,
  implementation and DDP registration into the DSI patch (current
  `display/0028`); `display/0023` no longer references it.
- **Step 2 (mainline rebase): done, compile-verified.** Rebased the whole
  series onto `a79543c10b2022bbe6bc557a4c2f945f3b959e9e`; dropped the
  duplicate CW2217 driver patch because mainline now has that driver; kept
  the CW2217 binding patch. Added `CONFIG_CRYPTO_DRBG` to the config
  fragment because mainline makes `CRYPTO_USER_API_RNG` depend on it.
  Kernel/DTB CI build passes on the rebased tree.
- **Step 3 (DISP bus protection): done, source-verified.** Added
  `pmdomain/0005` with the `MM_DISP` and `DISP` masks and
  `MM_SET/CLR/STA1` offsets checked against the vendor `scpsys.h` and
  `mtk-scpsys-mt6789.c` tables. Hardware behaviour is still untested.
- **Step 4 (fallback compatibles): done, source-verified.** Display series
  shrank from 41 to 34 patches. OVL, COLOR, CCORR, GAMMA, AAL, PWM and I2C
  now use documented fallback pairs (`mt8192`/`mt8173`/`mt8192`/`mt8195`/
  `mt8183`/`mt8183`/`mt8188`) and their driver patches were dropped.
  Bindings, `arm64-dts/0012` and the I2C nodes added by `arm64-dts/0027`
  were updated. RDMA keeps its dedicated driver data (`fifo_size=48992`).
- **Step 5 (PHY): cleanup and deterministic cold start done; handover
  removal pending.** Current `display/0026` names the MT6789 PLL/lane
  constants and drops the bring-up register dumps; current `display/0027`
  tracks whether the PLL prepare path inherited a locked PLL and uses that
  state in `power_on_signal` so cold starts always release the SW-isolated
  lanes while a live handover leaves bootloader state alone. The locked-PLL
  early return is still in place; removing it and the handover condition
  waits for `bl2_ext` display-init on/off testing. Static TV issue is
  unchanged.

## Comparison points

Checked on 2026-12-26:

- **Mainline:** `torvalds/linux` `master` =
  `a79543c10b2022bbe6bc557a4c2f945f3b959e9e` (2026-12-24). This includes
  `drm-next` merge `361e242db29` (`drm-mediatek-next` `3ad518695e1`) and
  the v7.5 clk/soc/IOMMU/memory/mailbox merges.
- **MediaTek SoC maintainer tree:** `mediatek/linux.git` `for-next` =
  `50bd86fad1ac2c607468a829e922762c40fb3857` (2026-12-15, merge of
  `v7.4-next/clk`, `v7.4-next/soc`, `v7.4-next/dts64`).
- **MediaTek DRM maintainer tree:** `chunkuang.hu/linux.git`
  `mediatek-drm-next` =
  `c8c606d4a05a341c85e006667ce64d7600fc08b9` (2026-09-24; mainline has
  newer `drm-next` changes).

Neither upstream tree contains any MT6789 display/PHY/binding support:
`git grep -l mt6789` over the relevant upstream paths returned nothing.
The MediaTek trees are not a substitute for mainline: mainline is newer
and carries the display changes this series must be rebased over.

Mainline changes that must be absorbed during the rebase, not carried as
MT6789 fixes:

- `drm_mode_config_create_initial_state()` replaces
  `drm_mode_config_reset()` in `mtk_drm_drv.c`.
- `12a1df6c091 drm/mediatek: dsi: Force command mode in mtk_dsi_poweron()`.
- `dfadc8ba7d2 memory: mtk-smi: fail larb runtime resume until component bind`
  is present in mainline (it was absent from the v7.4-rc6 base).
- `09a983166b9 memory: mtk-smi: mt8188: Add SMI reset and clamp` adds the
  `clamp_port`/reset notifier path to `mtk-smi`.
- `72665ab574a memory: mtk-smi: add mt6797 SMI common support` and its
  binding update.
- `51dba4c52a1 mailbox: mtk-cmdq: add mt6572 support`; `gce_plat` now has
  `mminfra_offset`, `sw_ddr_en`, `gce_vm`, and `legacy_isa` fields.
- Mainline clk changes (`mtk_clk_pdev_probe`/`remove` common helpers, PLL
  helpers and BAR reset support, mt8167-dpi in `mtk_drm_drv.c`).
- Mainline `mtk-mmsys` driver data uses `rst_tb`/`num_resets` for newer
  SoCs; MT6789 should follow the current struct definition.

## Verification levels

- **Source-verified:** checked by reading the current mainline / MediaTek
  tree, the patch text, and upstream commit messages. It does **not** mean
  tested on the Advan X1.
- **Hardware-tested:** explicitly supported by a board test.
- **Guess (hardware untested):** needs a test on hardware; keep out of
  upstream patches until confirmed.

The board tests listed below are the required evidence, not results
already obtained.

## Priority / execution order

Dependency order is kept below for the per-subsystem tables, but the
intended execution order is:

1. **Fix the `0023`/`0033` build break.** Move `mtk_dsi_get_dsc`/its users
   or reorder the patches so every patch builds alone.
2. **Rebase on mainline and retest.** Absorb `12a1df6c091` and the other
   mainline changes listed above before any MT6789 rework. Re-run the
   `sysrq` test for the recorded `bl2_ext` issue after this rebase.
3. **Add DISP bus protection, after checking the bits against vendor
   source.** Do not assume it changes behaviour.
4. **Switch to fallback compatibles** (`mt6789` + older compatible) and
   drop the corresponding driver patches where the hardware/data match
   (`pwm`, `color`, `gamma`, `aal`, likely `i2c`; also check `ovl`/`ccorr`
   against mt8192).
5. **Change the PHY last, in separate commits**, tested with `bl2_ext`
   display init both on and off. Removing the locked-PLL early return
   drops the handover that got fbcon working; do not remove it until the
   no-handover test passes.

## Fallback-compatible candidates (shrink the series)

Use documented DT/binding fallback pairs (`mediatek,mt6789-...` first, older
compatible second) and drop the corresponding driver patch where the
hardware and data match; bindings still need the fallback compatible
documented.  Check hardware/register equivalence before dropping each:

- **PWM (0018/0036):** `"mediatek,mt6789-disp-pwm", "mediatek,mt8183-disp-pwm"` -> drop driver patch 0036.
- **color (0026):** `"mediatek,mt6789-disp-color", "mediatek,mt8173-disp-color"` -> drop 0026.
- **gamma (0028):** `"mediatek,mt6789-disp-gamma", "mediatek,mt8195-disp-gamma"` -> drop 0028.
- **AAL (0029):** `"mediatek,mt6789-disp-aal", "mediatek,mt8183-disp-aal"` -> drop 0029.
- **I2C (0017/0035, likely):** `"mediatek,mt6789-i2c", "mediatek,mt8188-i2c"` -> drop 0035 if no hardware difference.
- **OVL (0024) and CCORR (0027), source candidates:** data matches mainline
  `mt8192` OVL/CCORR data; check hardware, then fall back to
  `mediatek,mt8192-disp-ovl` / `mediatek,mt8192-disp-ccorr` and drop the
  corresponding driver patch.
- **RDMA (0025) cannot use a fallback:** `fifo_size=48992` differs from all
  existing mainline data; keep driver data.

## Authoring convention for every patch

- `From:` and `Signed-off-by:` are `Diky Vinus <dikyvinus@gmail.com>`.
  All 41 existing display patches already have that From.
- Add `Copyright (c) 2026 Diky Vinus <dikyvinus@gmail.com>` to new files
  that do not have it: `clk-mt6789-mm.c` has no copyright line and
  `phy-mtk-mipi-dsi-mt6789.c` currently carries only the MediaTek 2019
  attribution. Existing files retain their original copyrights.
- Keep the AI disclosure. The kernel's `generated-content.rst` asks
  contributors to say in changelogs or cover letters where tools wrote
  meaningful content; keep accurate `AI-assisted:` trailers/disclosure in
  the patches and cover letter. Fix stale/incorrect commit-message claims
  (notably 0030), but do not strip the disclosure.
- Every split patch must build and pass the current `series-lint`; patch
  0023 currently references `mtk_dsi_get_dsc`, defined only in 0033, so
  the build order needs fixing in the rework.

## Proposed series order (dependency order, grouped by maintainer)

The numbered list is dependency order for reading/submission grouping;
apply the priority order above when doing the work.

1. **i2c: mt65xx** — generic prep fix, MT6789 binding, MT6789 data.
2. **iommu: mediatek** — generic prep fix, MT6789 binding/port header,
   MT6789 IOMMU data.
3. **soc: mediatek** — mutex prep fix, mmsys/mutex bindings, mmsys/mutex
   data and restore quirks.
4. **clk: mediatek** — MT6789 mmsys clock driver (after the clk series
   provides `mt6789-clk.h`).
5. **pmdomain: mediatek** — MT6789 DISP bus protection (gap in the
   prereq `pmdomain/` series).
6. **memory: mtk-smi** — MT6789 compatible binding, common/larb data,
   2x1 sub-common support and init restore.
7. **mailbox: mediatek** — MT6789 GCE binding/header and platform data.
8. **pwm: mediatek-disp** — MT6789 binding and match data.
9. **regulator: tps65132** — cold-boot GPIO sync / I2C wake fix.
10. **phy: mediatek** — MT6789 MIPI-TX binding and PHY driver.
11. **drm: mediatek / panel** — prep fixes, bindings, generic DSC/DSI
    support, MT6789 DDP/DSI data, panel driver.
12. **arm64: dts: mediatek** — display nodes and board display properties.
13. **Bring-up leftovers** — capture script, docs, debug config, quirk
    test images, stale messages; not upstream submissions.

---

## 1. i2c: mt65xx

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0003 | `drivers/i2c/busses/i2c-mt65xx.c` | Looks up optional `vbus` only when the controller node itself has `vbus-supply`; uses `dev_err_probe()`; avoids a child client's `vbus-supply` making the controller defer on its own child. | Mainline a795 still calls `devm_regulator_get_optional(&pdev->dev, "vbus")` unconditionally; no MT6789 in either tree. | Keep as an independent generic `i2c: mt65xx` fix (own series, first patch); add the `Fixes:` tag after checking history; do not mix with MT6789 data. | Boot with a child node carrying `vbus-supply` on an i2c controller; controller must probe and not defer indefinitely; run I2C probe tests. | **Source-verified** source diff vs a795; fix effect verified from probe code. |
| 0017 | `Documentation/devicetree/bindings/i2c/i2c-mt65xx.yaml` | Adds `mediatek,mt6789-i2c` to the compatible enum. | Mainline binding lacks mt6789; `mediatek,mt8188-i2c` is already documented and matched by `mt8188_compat` in mainline a795 (same data values as the MT6789 patch). | Rebase and add a fallback compatible pair: `"mediatek,mt6789-i2c", "mediatek,mt8188-i2c"`; update the DTS node and binding accordingly; do not add driver patch 0035 unless a hardware difference is confirmed. | `make dt_binding_check DT_SCHEMA_FILES=i2c-mt65xx.yaml`; `dtbs_check`; probe i2c6 + TPS65132; read PMIC slave register. | **Source-verified** binding/fallback exists; **guess (hardware untested)** that MT6789 matches mt8188 data in all cases. |
| 0035 | `drivers/i2c/busses/i2c-mt65xx.c` | Adds `mt6789_compat` with the same field values as `mt8188_compat` (`mt_i2c_regs_v3`, `auto_restart=1`, `aux_len_reg=1`, `timing_adjust=1`, `dma_sync=0`, `ltiming_adjust=1`, `apdma_sync=1`, `max_dma_support=36`). | Mainline a795 already has `mt8188_compat` with those identical values and matches `mediatek,mt8188-i2c`; no MT6789 entry. | Prefer the I2C fallback plan and drop this driver patch: use `"mediatek,mt6789-i2c", "mediatek,mt8188-i2c"`. Only keep a driver patch if a live register/behavior difference is confirmed; keep `dma_sync=0` documented. | Probe i2c6 + TPS65132 on cold/warm boots; PMIC read; resume; check no ENXIO/timeouts. | **Source-verified** data match with mainline mt8188; **guess (hardware untested)** that no hidden MT6789 difference exists. |

## 2. iommu: mediatek

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0004 | `drivers/iommu/mtk_iommu.c` | Replaces the `if (!reg->wr_len_ctrl)` first-resume check with `reg->saved` set when a bank has an `m4u_dom`, so runtime resume restores PT base/control/IRQ registers when `WR_LEN_CTRL` stays 0 with `WR_THROT_EN`. | Mainline a795 still has the `wr_len_ctrl` check; no MT6789 in either tree. | Keep as a standalone generic `iommu/mediatek` prep fix (before MT6789 IOMMU data), with a clear `Fixes:` reference after confirming the introducing commit. | Boot display + run s2idle/`pm_test=devices` while IOMMU active; verify no `mtk-iommu` faults; check resume registers/`/sys/kernel/debug` if available. | **Source-verified** code diff; **guess** on exact upstream Fixes tag. |
| 0020 | `Documentation/devicetree/bindings/iommu/mediatek,iommu.yaml`, `include/dt-bindings/memory/mt6789-larb-port.h` | Adds `mediatek,mt6789-disp-iommu` and the MT6789 larb port constants. | Mainline binding has no mt6789; new header copyright already Diky Vinus. | Rebase enum/additions on a795; keep the header separate or with the binding; verify port IDs against hardware/v2 reference. | `dt_binding_check`; `dtbs_check`; compile display DTS with `mediatek,larbs`. | **Source-verified** absent upstream. |
| 0039 | `drivers/iommu/mtk_iommu.c` | Adds `mt6789_data_disp` (`M4U_MT8188`, `HAS_BCLK`, `HAS_SUB_COMM_2BITS`, `OUT_ORDER_WR_EN`, `WR_THROT_EN`, `IOVA_34_EN`, `SHARE_PGTABLE`, `MTK_IOMMU_TYPE_MM`), 3 IOVA regions (display, vcodec, cam/MDP), larb masks, and DT match. | Mainline a795 has the same `mtk_iommu_plat_data` shape and region/mask pattern; no MT6789 entry. | Rebase onto a795, sort the match table, verify flags against MT8188 data, and add the `mtk_iommu_of_ids` entry only with the binding; keep the IOVA region split documented. | Display/DRM boot; check no new fatal IOMMU faults; s2idle resume; `iommu` debugfs groups. | **Source-verified** pattern/fields; **guess (hardware untested)** that the 3-region IOVA layout matches MT6789 silicon; verify against hardware/vendor source. |

## 3. soc: mediatek (mmsys + mutex)

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0001 | `drivers/soc/mediatek/mtk-mutex.c` | Returns `ERR_PTR(-EPROBE_DEFER)` from `mtk_mutex_get()` when `dev_get_drvdata(dev)` is still NULL. | Mainline a795 still dereferences `mtx` without a NULL check; no MT6789. | Keep as a generic prep fix in the `soc: mediatek` series, before the mutex data; confirm callers propagate `-EPROBE_DEFER`. | Force a mutex probe deferral (e.g. regulator/power-domain probe order), ensure DRM defers cleanly and no NULL dereference. | **Source-verified** source diff. |
| 0006 | `Documentation/devicetree/bindings/arm/mediatek/mediatek,mmsys.yaml` | Adds `mediatek,mt6789-mmsys` to the enum. | Mainline binding lacks mt6789. | Rebase one-line binding addition; keep sorted order. | `dt_binding_check`/`dtbs_check`. | **Source-verified** absent. |
| 0008 | `drivers/soc/mediatek/mt6789-mmsys.h`, `drivers/soc/mediatek/mtk-mmsys.c` | Adds MT6789 route table and driver data; includes OVL0 main path, OVL0_2L, RDMA→DSI direct, DITHER→DSI direct, WDMA writeback paths, and reset bank at 0x160. **Rework:** mainline mmsys still has the same route table mechanism, no MT6789. | Mainline has no mt6789; route masks in mainline drivers are exact field-width masks. Upstream should not include unused routes/macros. | Remove routes not used by the DT pipeline (`OVL0_2L` paths, RDMA→DSI direct, DITHER→DSI direct, all WDMA/DSC→WDMA paths) unless a supported use case needs them; drop unused macros (`MT6789_DISP_REG_CONFIG_DISP_RDMA2_RSZ0_RSZ1_SOUT_SEL`, `MT6789_DISP_RSZ0_SEL_IN`, `MT6789_OVL0_MOUT_TO_RSZ0`, etc.); widen masks to full field widths (`OVL0_MOUT_EN`/`OVL0_2L_MOUT_EN`/`DITHER0_MOUT_EN`/`DSC_WRAP0_MOUT_EN`/`RDMA0_SEL_IN`/`DSI0_SEL_IN`/`WDMA0_SEL_IN`/`OVL_CON` masks as appropriate, matching the v2 hardware reference and mainline style); add Diky copyright to the new header; keep only the main path and reset offset used by the board. | Boot display with route register dump via capture script; verify OVL0→RDMA0→COLOR0→CCORR0→AAL0→GAMMA0→POSTMASK0→DITHER0→DSC0→DSI0; test no-WDMA/no-OVL2L pipeline; s2idle resume. | **Source-verified** diff vs v2 and mainline; **guess** that unused routes/masks have no side effect on the current board. |
| 0009 | `drivers/soc/mediatek/mt6789-mmsys.h` | Adds `OVL_RDMA_ULTRA_SEL`, `SODI_REQ_MASK`, `EMI_REQ_CTL` writes to the `OVL→RDMA` route so they are reapplied whenever that path is connected. | Mainline has no MT6789 and no equivalent non-routing restore hook; route tables are only routing. | Move non-routing SODI/EMI restore out of the route table into a dedicated MMSYS power/resume restore path (or document as a hardware quirk if mmsys has no reset callback); add a comment explaining the s2idle DISP power reset; keep the values verified against v2. | s2idle suspend/resume with display active; compare SODI/EMI/MISC register dumps before/after; check vblank/panel resumes; cold boot. | **Source-verified** workaround exists and mainline has no equivalent; **guess** that MMSYS reset/restore hook is accepted and required. |
| 0010 | `Documentation/devicetree/bindings/soc/mediatek/mediatek,mutex.yaml` | Adds `mediatek,mt6789-disp-mutex` to the enum. | Mainline binding lacks mt6789. | Rebase one-line addition. | `dt_binding_check`/`dtbs_check`. | **Source-verified** absent. |
| 0011 | `drivers/soc/mediatek/mtk-mutex.c` | Adds MT6789 mod/sof tables and driver data: mod reg 0x30, sof reg 0x2c, values matching live MOD0=0x167b7/SOF0=0x41; mod entries include OVL0, OVL0_2L, RDMA0, COLOR0, CCORR0, AAL0, GAMMA0, POSTMASK0, DITHER0, DSC_WRAP0_CORE0, DSI0, WDMA0, PWM0. | Mainline a795 has no MT6789; its mutex data **always sets `.mutex_mod1_reg`** (e.g. MT8183_MUTEX0_MOD1) and `DISP_REG_MUTEX_MOD()` selects it when mod ID ≥ 32. MTK `for-next` has none. | Add `.mutex_mod1_reg = MT8183_MUTEX0_MOD1` (0x34) to `mt6789_mutex_driver_data`; consider reusing mainline MT8186 constants for the shared values and keeping only MT6789-specific entries; remove unused WDMA0/PWM0 entries unless the DRM pipeline attaches them; keep SOF DSI0 value; add comments for the verified register offsets. | Boot display; read `DISP_MUTEX0_MOD0`/`SOF0` via capture script; s2idle resume; confirm MOD0 bit14 and SOF0=0x41; run all modes. | **Source-verified** values vs mainline/v2 and missing `mutex_mod1_reg`; **guess** that adding mod1_reg has no current runtime effect because active mod IDs are <32. |
| 0012 | `drivers/soc/mediatek/mtk-mutex.c` | Adds `.need_dsi_mod` and explicitly sets/clears `BIT(14)` in `MOD0` for DSI0 during `mtk_mutex_add_comp`/`remove_comp`, because DISP power-off zeroes the bootloader bit. | Mainline has no equivalent; mainline treats DSI0 as SOF-only in `mtk_mutex_add_comp()`. | Keep as an MT6789 hardware quirk after splitting from generic DSI0 handling; document why the MOD bit is required; alternatively refactor generic DSI0 add/remove to program `mutex_mod[DDP_COMPONENT_DSI0]` when nonzero, but test all existing SoCs. | s2idle resume with display active; capture `DISP_MUTEX0_MOD0` after add/remove; check panel wakes; DPMS off/on. | **Source-verified** no mainline equivalent; **guess** whether mainline accepts the bool quirk vs a generic refactor. |

## 4. clk: mediatek

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0007 | `drivers/clk/mediatek/Kconfig`, `Makefile`, `clk-mt6789-mm.c` | Adds MT6789 MM0/MM1 gate driver with `mtk_clk_pdev_probe`/`remove`; all gates currently use parent `disp_ck` (MM1 DSI domain uses `dsi_occ_ck`); includes bring-up verification comment. | Mainline has no MT6789 clock driver; mainline `clk-mt8186-mm.c` uses the same gate infrastructure and sets `CLK_MM_DISP_26M` parent to its display clock (`top_disp`), while the v2 MT6789 hardware reference uses `clk26m` for `CLK_MM_DISP_26M`. | Add Diky copyright; move the live gate verification text to the commit message; keep separate driver (matches mainline per-SoC MM drivers); change `CLK_MM_DISP_26M` parent from `disp_ck` to `clk26m` (verify against `clk_summary` and hardware); ensure clk IDs come from the prerequisite `clk/0001` header; run `mk_clk_pdev` style checks. | `clk_summary`: display clocks enabled when pipeline active; check `mm_disp_26m_ck` parent/rate; boot display, modes, suspend/resume; compile with `COMMON_CLK_MT6789_MMSYS=y`. | **Source-verified** parent difference and missing copyright; **guess** on 26M runtime impact (no current DT consumer found). |

## 5. pmdomain: mediatek (gap outside display series)

| Item | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| New patch (extends `patches/pmdomain/0003`/`0004`) | `drivers/pmdomain/mediatek/mt6789-pm-domains.h` | `MT6789_POWER_DOMAIN_DISP` has only status/control/SRAM fields; no `.bp_cfg`. `pmdomain/0004` only adds an INFRA block list and MFG1 bus protection. | Mainline `mtk-pm-domains.h` supports `.bp_cfg` with `BUS_PROT_WR_IGN(INFRA, ...)`; no MT6789 in either upstream tree. v2 hardware reference has DISP bus protection: `MM_DISP` bits bit 10 and bit 12 (`BIT(10)`, `BIT(12)`) using `MT6789_TOP_AXI_PROT_EN_MM_SET/CLR/STA1` at `0x2d4/0x2d8/0x2ec`, and `DISP` bits bit 6 and bit 23 (`BIT(6)`, `BIT(23)`) using `MT6789_TOP_AXI_PROT_EN_SET/CLR/STA1` at `0x2a0/0x2a4/0x228`. | Add the `MM_SET/CLR/STA1` and `MM_DISP`/`DISP` bit macros and the two `BUS_PROT_WR_IGN(INFRA, ...)` entries to the DISP domain `.bp_cfg`; keep the INFRA block list from `pmdomain/0004`; put this in the pmdomain series before DRM display enablement. Check the bit definitions against vendor source before adding. | Boot display, then s2idle suspend/resume and runtime PM of DISP domain; read bus protection set/clr/sts registers via debug capture; check no display stall; compare good/bad captures. | **Source-verified** missing entries vs v2 and mainline framework support; **guess (hardware untested)** that DISP bus protection changes any behaviour; test after vendor-source check. |

## 6. memory: mtk-smi

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0019 | `Documentation/devicetree/bindings/memory-controllers/mediatek,smi-common.yaml`, `smi-larb.yaml` | Adds `mediatek,mt6789-smi-common`, `-smi-sub-common`, `-smi-larb`; changes `mediatek,smi` from single phandle to phandle-array `minItems:1 maxItems:2`; uses 4-clock gals layout. | Mainline a795 binding adds mt6797 and still has single phandle `mediatek,smi`; no MT6789. MTK `for-next` none. | Rebase onto a795 (preserve mt6797), then refine the schema: allow phandle array **only** for `mediatek,mt6789-smi-common`; do not weaken `mediatek,smi` requirement for existing sub-common types; clarify MT6789 sub-common `mediatek,smi` and `gals1` clock requirements (driver treats gals1 optional; DT has 4 clocks); test the schema with dtbs. | `dt_binding_check DT_SCHEMA_FILES=mediatek,smi-common.yaml`; `dtbs_check` on MT6789 DTS; validate both 1-phandle legacy and 2-phandle MT6789 examples. | **Source-verified** schema differences/risk; **guess** final schema shape. |
| 0037 | `drivers/memory/mtk-smi.c` | Adds MT6789 `ostd` table, larb gen with `THRT_UPDATE`/`SW_FLAG`/`SLEEP_CTL`, common gen2 data with GALS and MMU1 bus-select mask. | Mainline a795 has `dfadc8ba7d2` (larb runtime resume waits for component bind), mt6797 common support, and new larb `clamp_port`/reset fields; no MT6789. | Rebase onto a795; add entries in sorted order; keep designated initializers so new `clamp_port` defaults; keep `SLEEP_CTL` now that mainline has the `bound` guard; verify `cmd_thrt_con` handling with mainline code; test larb0/larb1 probe and suspend. | Boot display; check `mtk-smi` probes, larb resume, no sleep-ctl timeout; s2idle; display vblank. | **Source-verified** data vs downstream/v2 and mainline base differences; **guess** on any new mainline field interaction. |
| 0038 | `drivers/memory/mtk-smi.c` | Adds `mediatek,mt6789-smi-sub-common`, 2x1 sub-common topology, array of up to two upstream `mediatek,smi` links, sub-common resume `init` table (`L1LEN=0xa`, `PREULTRA_MASK1=0x2105`, `DCM=0x4f1`, `DUMMY=0x1`), optional gals1 clock, and `cmd_thrt_con=0x370256` restore. | Mainline a795 still has one `smi_common_dev` link and no MT6789; mainline recently added larb clamp/reset and mt6797. | Split into: (a) generic `memory: mtk-smi` support for multiple upstream sub-common links/restore, and (b) MT6789 sub-common platform/init data; avoid changing existing single-phandle behavior; keep `mtk_smi_common_resume()` restore on the right type; document magic `cmd_thrt_con`/init values; rebase over mainline bound guard. | Boot display; s2idle resume; capture SMI common/sub-common/LARB registers before/after; ensure OVL/RDMA reads don't stall; compare good/bad capture. | **Source-verified** mainline lacks support; **guess** whether generic split is accepted upstream before MT6789 data. |

## 7. mailbox: mediatek

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0021 | `Documentation/devicetree/bindings/mailbox/mediatek,gce-mailbox.yaml`, `include/dt-bindings/gce/mt6789-gce.h` | Adds `mediatek,mt6789-gce` and MT6789 GCE subsystem/event IDs. | Mainline a795 has no mt6789; binding/header absent; header copyright already Diky. | Rebase enum addition and header; verify IDs used by display DTS against hardware/v2; keep header separate if useful for DTS. | `dt_binding_check`; build DTS with `SUBSYS_1400XXXX` etc. | **Source-verified** absent upstream. |
| 0041 | `drivers/mailbox/mtk-cmdq-mailbox.c` | Adds `gce_plat_mt6789` with `thread_nr=24`, `shift=3`, `control_by_sw=false`, `gce_num=1` and DT match. | Mainline a795 has `gce_plat` fields `mminfra_offset`, `sw_ddr_en`, `gce_vm`, `legacy_isa` (new mt6572 uses `legacy_isa`) and no mt6789. | Rebase onto a795; keep only nonzero MT6789 fields; confirm `shift=3`, 24 threads, `control_by_sw=false` from downstream; add match in sorted order; test CMDQ display path. | Boot display (GCE/CMDQ commands); check `mtk-cmdq` probe and DRM commit; suspend/resume. | **Source-verified** field defaults compatible/mainline changes; **guess** no hidden MT6789 GCE quirk (e.g. `legacy_isa`). |

## 8. pwm: mediatek-disp

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0018 | `Documentation/devicetree/bindings/pwm/mediatek,pwm-disp.yaml` | Adds `mediatek,mt6789-disp-pwm`. | Mainline binding already has the mt8183 fallback-compatible group (`mediatek,mt8183-disp-pwm`); no mt6789. | Change to a documented fallback pair: `"mediatek,mt6789-disp-pwm", "mediatek,mt8183-disp-pwm"`; add mt6789 to the binding fallback item list; drop driver patch 0036. | `dt_binding_check`/`dtbs_check`; brightness and s2idle resume. | **Source-verified** binding pattern; **guess (hardware untested)** that MT6789 matches mt8183 data. |
| 0036 | `drivers/pwm/pwm-mtk-disp.c` | Adds a match using `mt8183_pwm_data` (`con0=0x18`, `con1=0x1c`, `bls_debug=0x80`, `has_commit=false`) so double buffering/commit is bypassed, fixing resume duty stuck at 0 when DISP resets MUTEX0. | Mainline a795 has the same `mt8183_pwm_data` and already matches `mediatek,mt8183-disp-pwm`; no mt6789 entry; DRM does not attach DISP_PWM0 to MUTEX0. | Drop this driver patch under the fallback-compatible plan; record the hardware/DT rationale (`mt8183_pwm_data` disables double buffering via `bls_debug`) in the DT/binding commit or cover letter; remove the unused mutex PWM0 table entry if it stays unused. | Brightness at 60/90/120Hz; s2idle resume with backlight on; PWM register capture. | **Source-verified** data match; **guess (hardware untested)** fallback works; revisit only if mainline later attaches PWM0 to MUTEX0. |

## 9. regulator: tps65132

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0040 | `drivers/regulator/tps65132-regulator.c` | Adds unconditional 10–12 ms sleep at probe, reads enable GPIO level in `of_parse_cb`, drives boot-on/always-on rails high, and polls VPOS regmap read up to 5× on `-ENXIO/-ETIMEDOUT`; logs `dev_info`/`dev_err`. | Mainline a795 has none of these changes; no MT6789. | Split into reviewable fixes: (a) sync `ena_gpio_state` from hardware; (b) handle boot-on/always-on wake with a delay only after asserting the GPIO; (c) retry I2C read only for wake-up errors; remove the unconditional probe delay for boards without enable GPIOs; replace `dev_info` with `dev_dbg`; handle negative `gpiod_get_value_cansleep`; add Diky author conventions. | Cold boot with bias enable GPIOs low/pinctrl asserted; TPS65132 probe and `outp`/`outn` enable; panel prepare; s2idle resume; no -ENXIO in dmesg. | **Source-verified** mainline lacks all; **guess** exact split/accepted delay policy. |

## 10. phy: mediatek (MIPI-TX)

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0016 | `Documentation/devicetree/bindings/phy/mediatek,dsi-phy.yaml` | Adds `mediatek,mt6789-mipi-tx` as a standalone compatible. | Mainline binding has no mt6789; binding supports fallback items (`mt8183` fallback etc.) and standalone `mt8196` compatible. MTK tree none. | If MT6789 keeps its own PHY data/file (recommended; see 0030), keep the standalone compatible and binding entry. If the PHY is folded into `mt8183`, change DT/binding to `"mediatek,mt6789-mipi-tx", "mediatek,mt8183-mipi-tx"` and add to the mt8183 fallback enum. | `dt_binding_check`; `dtbs_check`; check `mipi_tx0` node resolves and driver binds. | **Source-verified** upstream absent and fallback pattern; **guess** whether maintainers prefer shared driver/fallback. |
| 0030 | `drivers/phy/mediatek/phy-mtk-mipi-dsi-mt6789.c`, `phy-mtk-mipi-dsi.c`, `.h`, `Makefile` | Adds separate MT6789 PHY file: clk `.prepare/.unprepare` ops with `usleep_range` delays; early return if `PLL_CON1 & RG_DSI_PLL_EN` (bootloader-locked PLL handover); cold-start PLL sequence; `power_on_signal` only toggles `*_SW_LPTX_PRE_OE`/`SW_CTL_EN` if `D0_SW_CTL_EN & DSI_SW_CTL_EN` was already set; power-off clears PRE_OE and sets SW_CTL_EN; `dev_dbg` register dumps. | Mainline a795 has separate `mt8173`/`mt8183`/`mt8196` per-SoC files using `.enable/.disable` `clk_ops` and `udelay`; no MT6789; no bootloader handover path. | Keep a separate MT6789 file (register layout/PRE_OE/SW_CTRL_CON4 and PLL sequence differ from mt8183), but change it **last and in separate commits**: (1) cleanup magic constants, `dev_dbg` register dumps and stale commit message, add Diky copyright; (2) make the non-handover/cold-start path deterministic, **keeping the locked-PLL early return in place**; (3) only remove the early return and the `D0_SW_CTL_EN`-dependent PRE_OE condition in a separate commit after tests with `bl2_ext` display init both on and off pass. Removing the early return drops the handover that got fbcon working; do not do it first. Align clock ops/delays or document why `.prepare/.unprepare` is needed. | Cold/warm tests with `bl2_ext` display init both **on and off**; s2idle resume; run capture script good/bad; check `mtk_mipi_tx` probe, no scheduling-while-atomic, display reaches Plasma in both boot paths. | **Source-verified** handover/state dependence and mainline diffs; **guess (hardware untested)** that unconditional cold init works on every boot path; removing handover must be proven by both boot paths. |

## 11. drm: mediatek + panel

| Patch | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0002 | `drivers/gpu/drm/mediatek/mtk_drm_drv.c` | `mtk_drm_bind()` checks `dev_get_drvdata()` on disp-mutex platform device and `mtk_drm_probe()` defers until mutex bound; avoids NULL deref in `mtk_mutex_get()`. | Mainline a795 still only checks `of_find_device_by_node()` for mutex; no MT6789. | Keep as generic prep fix in DRM series; rebase around mainline probe code and ensure `put_device`/`of_node_put` reference handling; combine with 0001 as a pair if desired. | Boot with mutex probe deferred; no crash; DRM binds after mutex; `EPROBE_DEFER` logs clean. | **Source-verified** mainline diff. |
| 0005 | `drivers/gpu/drm/mediatek/mtk_crtc.c` | Programs bgclr explicitly: `bgclr_in_off` for component 0, `bgclr_in_on` for later components, instead of only `i==1` on. | Mainline a795 still calls `bgclr_in_on` only for `i==1` in `mtk_crtc_ddp_hw_init()`; no MT6789. | Keep as generic DRM fix; also check `hw_uninit()` symmetry (`bgclr_in_off` only on i==1) and program head off consistently if needed; explain bootloader/reset-state rationale; test pipelines. | Boot display; vblank/timeouts absent; DPMS off/on; capture `BGCLR` registers; compare with bootloader splash active/inactive. | **Source-verified** mainline diff; **guess** whether uninit also needs symmetric change. |
| 0013 | `Documentation/devicetree/bindings/display/mediatek/mediatek,{aal,ccorr,color,dither,dsc,gamma,ovl,postmask,rdma}.yaml` | Adds nine `mediatek,mt6789-disp-*` compatibles; adds `iommus` to postmask. | Mainline bindings lack all mt6789 entries; postmask binding unchanged. | Rebase each binding addition; split per binding subsystem if maintainers ask; keep postmask `iommus` property properly constrained; run schema checks. | `dt_binding_check` for all modified YAML; `dtbs_check` display nodes. | **Source-verified** absent upstream. |
| 0014 | `Documentation/devicetree/bindings/display/mediatek/mediatek,dsi.yaml` | Adds `mediatek,mt6789-dsi` to enum. | Mainline binding lacks mt6789. | Rebase enum addition; check oneOf/order. | `dt_binding_check`/`dtbs_check`. | **Source-verified** absent. |
| 0015 | `Documentation/devicetree/bindings/display/panel/chipone,icnl9922c.yaml` | New panel binding: compatible, reg, vsp/vsn supplies, `ldo18-gpios`, reset, backlight, port. | Mainline has no panel binding; `chipone` vendor prefix exists in mainline vendor-prefixes.yaml; panel-common.yaml exists. | Rework to mainline panel conventions: prefer standard supply/regulator names (or justify `vsp`/`vsn`), replace custom `ldo18-gpios` with a regulator supply or `enable-gpios`/documented GPIO property, keep required properties matching driver, add port; run schema checks. | `dt_binding_check`; `dtbs_check`; compare board DTS properties to driver requests. | **Source-verified** no upstream binding/vendor prefix exists; **guess** naming convention maintainers prefer. |
| 0022 | `drivers/gpu/drm/mediatek/mtk_drm_drv.c` | Adds MT6789 mmsys data (only `.mmsys_dev_num = 1`), mmsys compatible, DDP component DT ids (including mutex/PWM/DSI), relies on OF graph path build. | Mainline a795 supports OF graph path building (`of_graph_is_present` -> `mtk_drm_of_ddp_path_build`), has `mt8167-dpi` and `drm_mode_config_create_initial_state`; no MT6789. | Rebase over mainline drv changes; check match entries ordering and whether MTK_DISP_PWM should be in component match; ensure OF graph path build matches board graph; split mt6789 mmsys data from component ID table if preferred; test probe and all components bound. | Boot display; `drm` debugfs state; check all DT compatibles bind; `modetest`/Plasma. | **Source-verified** mainline base differences and OF graph support; **guess** no component table side effects. |
| 0023 | `drivers/gpu/drm/mediatek/mtk_ddp_comp.c`, `.h`, `mtk_crtc.c`, `mtk_disp_drv.h` | Adds full DSC encoder support (new registers, `mtk_dsc_set_dsc`, PPS writes) and `get_dsc`/`set_dsc` callbacks; crtc hands panel DSC config to DSC block. **Build-order bug:** references `mtk_dsi_get_dsc` defined in 0033. | Mainline a795 `mtk_ddp_comp.c` only supports DSC bypass (`mtk_dsc_config` sets bypass/UFOE/dual; `mtk_dsc_start` enables DSC), and has no `get_dsc`/`set_dsc` callback plumbing. No DSC encoder support in mainline. | Split into generic `drm/mediatek: add DSC encoder programming` (use mainline padding/command writes; evaluate `drm_dsc_pps_payload_pack()` instead of hand-packed PPS words; avoid vendor-style comments; handle `dsc_version_minor`), then MT6789 DDP component data; move `mtk_dsi_get_dsc` definition or reorder patches so 0023 builds alone; verify DSC CRTC plumbing with panel DSC. | Build each patch individually; modes 60/90/120Hz with panel DSC; read PPS registers and compare to `drm_dsc_pps_payload_pack`; visual check for corruption; suspend/resume. | **Source-verified** mainline only bypass and build-order dependency; **guess** mainline preferred PPS helper/API shape. |
| 0024 | `drivers/gpu/drm/mediatek/mtk_disp_ovl.c` | Adds MT6789 OVL data: 4 layers, 10-bit GMC, RGB565 format 0, SMI ID enable, MT8173 register layout/formats. | Mainline a795 `mt8192_ovl_driver_data` has the same values (addr MT8173, `gmc_bits=10`, `layer_nr=4`, `fmt_rgb565_is_0`, `smi_id_en`, three blend modes, mt8173 formats); new fields `supports_afbc`/`supports_clrfmt_ext` default false; no mt6789. | Prefer fallback compatible `"mediatek,mt6789-disp-ovl", "mediatek,mt8192-disp-ovl"` and drop this driver patch if hardware/register match is confirmed; otherwise rebase the initializer with mainline fields. | `dt_binding_check`/`dtbs_check`; Plasma, layer/alpha/RGB565 tests. | **Source-verified** data match with mt8192; **guess (hardware untested)** fallback works. |
| 0025 | `drivers/gpu/drm/mediatek/mtk_disp_rdma.c` | Adds MT6789 RDMA data: `fifo_size=48992`, mt8173 formats. | Mainline has same `mtk_disp_rdma_data` shape; no MT6789. | Keep distinct data because FIFO size is hardware-specific; document `48992` source (live FIFO_CON pseudo-size) and verify against datasheet; reuse mainline `mt8173_formats`; test RDMA underrun. | High-bandwidth mode (120Hz), layer changes; capture RDMA registers; check no timeout/underrun. | **Source-verified** data/mainline struct; **guess** FIFO size/format set completeness. |
| 0026 | `drivers/gpu/drm/mediatek/mtk_disp_color.c` | Adds MT6789 compatible using `mt8173_color_driver_data`. | Mainline a795 already matches `mediatek,mt8173-disp-color` with the same data; no mt6789. | Drop the driver patch; use fallback compatible `"mediatek,mt6789-disp-color", "mediatek,mt8173-disp-color"` in DT and binding; verify `color_offset` matches hardware. | `dt_binding_check`/`dtbs_check`; boot color output test. | **Source-verified** data match; **guess (hardware untested)** fallback works. |
| 0027 | `drivers/gpu/drm/mediatek/mtk_disp_ccorr.c` | Adds MT6789 CCORR data with `matrix_bits=11`. | Mainline a795 `mt8192_ccorr_driver_data` also uses `matrix_bits=11`, so the MT6789 data matches mt8192; no mt6789. | Prefer fallback compatible `"mediatek,mt6789-disp-ccorr", "mediatek,mt8192-disp-ccorr"` and drop the driver patch if hardware confirms an 11-bit matrix; otherwise keep minimal data with a comment. | `dt_binding_check`/`dtbs_check`; CTM/color tests; verify live identity 0x800. | **Source-verified** data match with mt8192; **guess (hardware untested)** matrix precision/fallback. |
| 0028 | `drivers/gpu/drm/mediatek/mtk_disp_gamma.c` | Adds MT6789 gamma compatible using `mt8195_gamma_driver_data` (1024-entry 12-bit LUT). | Mainline a795 already matches `mediatek,mt8195-disp-gamma` with the same 1024-entry/12-bit `lut_diff` data; no mt6789. | Drop the driver patch; use fallback compatible `"mediatek,mt6789-disp-gamma", "mediatek,mt8195-disp-gamma"` in DT/binding; verify LUT size. | `dt_binding_check`/`dtbs_check`; Plasma colors/gamma test. | **Source-verified** data match; **guess (hardware untested)** fallback works. |
| 0029 | `drivers/gpu/drm/mediatek/mtk_disp_aal.c` | Adds MT6789 AAL compatible with default (no explicit data). | Mainline a795 already supports `mediatek,mt8183-disp-aal` with no data; no mt6789. | Drop the driver patch; use fallback compatible `"mediatek,mt6789-disp-aal", "mediatek,mt8183-disp-aal"` in DT/binding; verify default `has_gamma` matches. | `dt_binding_check`/`dtbs_check`; boot/AAL display test. | **Source-verified** mainline pattern; **guess (hardware untested)** default matches. |
| 0031 | `drivers/gpu/drm/panel/panel-chipone-icnl9922c.c`, `Kconfig`, `Makefile` | Adds 582-line panel driver with DSC config, 3 modes, init sequence, TPS65132 supplies, reset/ldo18 GPIOs, backlight, `prepare_prev_first`, `dsi->hs_rate=852000000`, `dsi->dsc=&icnl9922c_dsc`; Diky copyright already present. | Mainline a795 has `devm_drm_panel_alloc`, `prepare_prev_first`, `dsi->dsc`, `dsi->hs_rate`, `mipi_dsi_dcs_write_seq_multi`; no driver. | Rebase/cleanup: align property names with rewritten binding (regulator for 1.8V or standard GPIO), replace raw register magic where standard `MIPI_DCS_*` exists, keep panel init sequence as data/comment, review `dsc` const/static lifetime, ensure `prepare/unprepare` error paths, add `remove`/API checks, keep Q14 timing documented; test all modes and panel power sequences. | Boot to Plasma; 60/90/120Hz; brightness; DPMS off/on; s2idle; panel probe/unprepare; capture panel DSI traffic if available. | **Source-verified** mainline API compatibility and no driver upstream; **guess** property/schema and timing acceptance. |
| 0032 | `drivers/gpu/drm/panel/panel-chipone-icnl9922c.c` | Sends `0xac 0x0a 0x00` exit command before display off in `unprepare` to avoid dropped display-off/sleep-in/resume sequence. | Mainline has no ICNL9922C driver; no equivalent. | Keep as panel-specific command in the panel driver (name the command constants); test unprepare/re-prepare and s2idle; document why it is required. | DPMS off/on loop; s2idle cycles; check panel resumes and no corrupted init. | **Source-verified** sequence exists/mainline no equivalent; **guess** requirement on other panel revisions. |
| 0033 | `drivers/gpu/drm/mediatek/mtk_dsi.c`, `Kconfig` | Adds MT6789 DSI data (`reg_cmdq_off=0xd00`, `vm=0x200`, `shadow_dbg=0x190`, shadow/size/long-packet flags), full DSC DSI support: wider `DSI_PS_WC/SEL`, `PACKED_PS_DSC=5`, `HSTX_CKL_WC_DSC`; DSC word counts/blanking in VDO timing; size width from chunk bytes; `mtk_dsi_link_pixel_clock()` scaling active pixels by `drm_dsc_get_bpp_int` while keeping porches; `hs_rate` maximum handling; `mtk_dsi_get_dsc()`; atomic `irq_data`; INTSTA clears. | Mainline a795 has no DSC support in `mtk_dsi`, uses `DSI_PS_WC=GENMASK(13,0)`, `DSI_PS_SEL=GENMASK(17,16)`, computes `data_rate = DIV_ROUND_UP_ULL(vm.pixelclock * bpp, lanes)`, has no `link_pixelclock`/`hs_rate` use, still `u32 irq_data`, and includes `12a1df6c091` force command mode in poweron. | Split generic DSI DSC patch (PSCTRL/word-count/size/VDO timing, `link_pixelclock`, `hs_rate` floor, mode_valid max rate) from MT6789 match data/irq cleanup. Rework `mtk_dsi_link_pixel_clock()` to compute from current mode in one place (avoid stale cached `link_pixelclock` if modes change), keep `drm_dsc_get_bpp_int`/`bits_per_component*3` math, and test non-DSC formats on existing SoCs; keep atomic irq fix only if mainline IRQ race reproduces; rebase INTSTA/mode handling over mainline force-cmd-mode commit; expose `mtk_dsi_get_dsc` in same patch as 0023 or reorder. | Build non-DSC and DSC configs; boot Plasma at 60/90/120Hz; read `DSI_PSCTRL`, `DSI_HSTX_CKL_WC`, `DSI_SIZE_CON`, `DSI_HSA/B/C_WC`, PPS; test mode switch/DPMS/s2idle; verify `data_rate` against PLL registers/capture script. | **Source-verified** mainline diffs and formula location; **guess** that mainline accepts widened PS fields for all SoCs and the hs_rate floor rule. |
| 0034 | `drivers/gpu/drm/mediatek/mtk_dsi.c` | Adds `devm_pm_runtime_enable`, `pm_runtime_resume_and_get` in poweron, error-path `pm_runtime_put`, `pm_runtime_put_sync` in poweroff, `phy_power_on()` error check, conditional `switch_to_cmd_mode` in poweroff if still video mode, INTSTA clears in switch/host_send_cmd. | Mainline a795 has no DSI runtime PM and no phy_power_on error handling; mainline now forces command mode in `mtk_dsi_poweron()` (`12a1df6c091`). | Keep runtime PM sequencing as a generic `drm/mediatek: dsi` fix after generic DSC; rebase over mainline force-cmd-mode commit and remove/verify duplicate conditional mode check/INTSTA writes; fix unbalanced error/refcount paths; test s2idle and DPMS. | s2idle suspend/resume with display active; multiple DPMS cycles; check no VM_DONE timeout or `scheduling while atomic`; rerun `sysrq` test after rebase to see if mainline `12a1df6c091` resolves the known `bl2_ext` issue; compare registers/capture. | **Source-verified** mainline differences; **guess** which INTSTA/mode workarounds remain needed after mainline commit. |

## 12. arm64: dts: mediatek (display DT)

`patches/arm64-dts/0012-arm64-dts-mediatek-add-MT6789-display-support.patch`
is outside the display series but is the DT half of this work. Current
state after the reverted sync commits:

| Item | File | What it does now | Mainline / MediaTek tree | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Display nodes + graph | `arch/arm64/boot/dts/mediatek/mt6789.dtsi`, `mt6789-advan-x1.dts` | Adds mmsys/mutex/DSC/DSI/mipi-tx/DDP/IOMMU/SMI nodes, OF graph pipeline OVL0→RDMA0→COLOR0→CCORR0→AAL0→GAMMA0→POSTMASK0→DITHER0→DSC0→DSI0→panel, disp_pwm0, TPS65132 bias, panel node, modes/backlight, panel pinctrl. | Mainline has no MT6789 DTS or bindings; mainline favors OF graph ports (mt8188/mt8195 style) and standard regulator/pinctrl properties. | Rebase on current mainline DTS conventions and arm64-dts/0002; keep graph shape with `dsi0` ports port@0/port@1 and panel endpoint; ensure node names/`reg` cells match current DTS style; run `dtbs_check` after binding rework. | `make dtbs_check` for MT6789 board; boot display with binding checks; capture registers. | **Source-verified** no upstream DTS; **guess** final property/style details. |
| Bias pins | `mt6789.dtsi`, `mt6789-advan-x1.dts` | `panel_pins` includes GPIO85/108/109/150 with no `output-high`; `lcd_bias` has no `pinctrl-0`; TPS65132 `outp`/`outn` have `regulator-boot-on` (current tree). | Working v2 reference has separate `lcd_bias_pins` with GPIO108/109 `output-high`; mainline convention is per-consumer pinctrl state and explicit output state where required. | Split `lcd_bias_pins` (GPIO108/109 GPIO, `output-high`) from `panel_pins` (GPIO85/150) and reference it from `lcd_bias` `pinctrl-0` if needed; keep `regulator-boot-on` consistent with TPS65132 rework; test cold boot. | Cold/warm boot with capture of bias regulator probe; panel prepare; check no TPS65132 `-ENXIO`. | **Source-verified** diff vs v2; **guess** whether pinctrl-level output-high is required versus driver asserting GPIO. |
| I2C6 pull | `mt6789.dtsi`/`mt6789-advan-x1.dts` | `i2c6_pins` uses plain `bias-pull-up`; no board `pinctrl-0` override. | Working v2 reference uses strong pull `MTK_PULL_SET_RSEL_011` on i2c6 pins and board pinctrl override for i2c6. | Do not add until capture/probe evidence shows a need; if added, explain as a hardware quirk and test A/B; follow mainline pinconf property style (`bias-pull-up = <MTK_PULL_SET_RSEL_011>` or binding's expected form). | Repeated cold/warm boot and TPS65132 probe stress; check ENXIO; optionally logic-analyzer I2C6 rise time. | **Source-verified** current state/diff only; **guess (hardware untested)** that the strong pull is needed. |
| Backlight levels | `mt6789-advan-x1.dts` | `brightness-levels = <0 1023>; num-interpolated-steps = <254>; default-brightness-level = <200>;` (no status property, default okay). | Working v2 reference uses `<0 1024 ... 65535>` + 16 steps + default 80 + status okay; mainline examples use full-range levels. | Use a full-range table (e.g. 16 steps 0..65535 or a smaller documented curve), set a sensible default; verify max/min brightness and no flicker; test panel backlight PWM path. | Brightness sweep via sysfs/Plasma; check duty/register; max brightness; resume. | **Source-verified** current values/diff; **guess** desired mapping (not a functional failure in current bring-up). |
| Port graph shape | `mt6789-advan-x1.dts` | `&dsi0` defines `ports` port@0 (`dsi0_in` from `dsc0_out`) and port@1 (`dsi0_out` to `panel_in`); panel has port endpoint. | Mainline DSI binding supports `ports` with port@0/port@1; v2 board used a single `port` output and board override. Mainline convention favors explicit input/output ports. | Keep full two-port graph (matches mainline binding and multi-endpoint support); verify binding schema accepts panel child `port`; test `dtbs_check` and path build. | `dtbs_check`; `mtk_drm_of_ddp_path_build` probe log; display boot. | **Source-verified** mainline binding supports ports; **guess** no other graph consumer expects old shape. |
| `mipi_tx0` compatible | `mt6789.dtsi` | `compatible = "mediatek,mt6789-mipi-tx";` (no mt8183 fallback); node has `clk26m`, `clock-output-names="mipi_tx0_pll"`, `#clock-cells`, `#phy-cells`, status disabled (enabled in board). | v2 DT had `"mediatek,mt6789-mipi-tx", "mediatek,mt8183-mipi-tx"`; mainline binding allows standalone or fallback patterns. | Keep standalone compatible if 0030 remains a separate PHY driver (recommended); if folding into mt8183, add fallback compatible and binding entry; verify `nvmem-cells` optional (none on board), clocks/resets expected by binding. | `dt_binding_check`/`dtbs_check`; PHY probe and clock lookup (`mipi_tx0_pll`). | **Source-verified** current DT/mainline binding; **guess** driver-shape decision. |

## 13. Bring-up leftovers (not for upstream patch series)

| Item | File / location | What it does now | Proposed change | How to test | Status (source vs hardware) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Capture script | `scripts/capture-display-regs.sh` | Post-boot debug script saves commit/dmesg/genpd+clk summaries and two MMIO dumps of MIPI-TX/DSI/DSC/mmsys/mutex from DT addresses; skips unpowered/unclocked blocks. Uses debug kernel `/dev/mem` + debugfs. | Move to `tools/display-debug/` (or keep repo-only), exclude from upstream series; document root/debug-kernel requirement; keep as local diagnostic until good/bad boot comparison is done. | `bash -n`; run on debug kernel with `good/bad cold/warm`; verify skip reasons for unpowered blocks and diffs between good/bad captures. | **Source-verified** script syntax/behavior from implementation; no upstream acceptance intended. |
| Debug docs/test images | `docs/display-*.md`, `tests/quirk-reverts/`, `build/build-kernel.sh` `DEBUG=1` | Contains bring-up journals, quirk inventory/test images, debug kernel config. | Keep docs local/reference; ensure no debug config or test-image patch is submitted upstream; update docs after each rework commit. | Review `git diff` of submission branch for docs/tests/debug config; not part of kernel patch series. | **Source-verified** leftovers present. |
| Debug prints / logs | 0030 `dev_dbg` handover/cold-start register dumps; 0040 `dev_info` retry log; 0033/Debug build | Some debug logging remains in candidate patches. | Remove or demote to `dev_dbg`/`trace`; keep no temporary rate prints or register dumps in upstream patches. | `git grep` for `pr_info`, `dev_info`, `dev_dbg`, `TODO/FIXME` in final patches; boot log review. | **Source-verified** current occurrences in 0030/0040; **guess** maintainers' log-level preference. |
| Stale commit messages / trailers | 0000 cover letter, 0030 message, 0031 etc. | Cover letter still describes old counts/tests; 0030 message says busy-wait while code uses `.prepare/.unprepare`; 0032 etc count updates; `AI-assisted` trailers present. | Regenerate cover letter for final split series (counts/tests/author conventions); fix 0030 message; keep the accurate `AI-assisted:` disclosure per kernel `generated-content.rst`; ensure every patch From/SOB/copyright Diky. | Read each `git log`/patch header; run `series-lint`. | **Source-verified** stale text present. |
| Known issue (recorded) | `docs/display-bringup.md` | Records: “Bring-up only: if bl2_ext initialises the display, a forced reset can leave it broken on the next boot. Not reproduced without bl2_ext display init.” | This may already be fixed upstream by `12a1df6c091` (`drm/mediatek: dsi: Force command mode in mtk_dsi_poweron()`), which describes a bootloader handing over DSI still in video mode and the same `failed to switch cmd mode` / `-62` errors seen in earlier tests. | Do not change code for it now; after rebasing on mainline, rerun the `sysrq` test (including with `bl2_ext` display init on/off) and mark it resolved only if it passes; otherwise keep as a known issue. | Rerun `sysrq` test after rebase; inspect `failed to switch cmd mode` / `-62` logs; compare good/bad boot captures. | **Source-verified** mainline commit relevance; **guess (hardware untested)** that it fixes the issue until the `sysrq` test is rerun. |

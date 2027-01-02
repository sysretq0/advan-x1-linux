# Provenance audit (Phase 2)

> **Superseded historical audit.** This report was produced against an
> earlier snapshot with a different base and includes files from the removed
> `scp`/`sensorhub` and `usb/0002` work.  It is retained for provenance
> history only and does not describe the current 21-series/117-patch tree.

Base: pinned Linux v7.4-rc6 (`292ac9b693fa0ccb541abb54c60a8507507ce364`,
`BASE`).  The series was applied in a disposable worktree; headers below are
from the applied files.  This is an audit, not a legal decision.

## Scope and method

The series touches 132 files: 59 C/H source/header files
(24 new, 35 modified), 47 DT
binding YAML files (10 new), 2 DTS files (both new),
plus MAINTAINERS, Makefiles and Kconfigs.  Every C/H path is listed below;
bindings and DTS are in Appendix A.

**Vendor source release:** UNKNOWN - the vendor kernel sources are **not
present in this repository** at any ref or on disk.  `README.md:113-114`
explicitly says "No vendor BSP kernel or out-of-tree driver blobs".  The
only vendor identifiers in the tree are "MediaTek's downstream kernel",
"the vendor BSP", and the display walk-through's `mp01-kernel` path
(`docs/display-bringup.md:116-118`, `drivers/gpu/drm/mediatek/mediatek_v2/`,
platform data `mtk_drm_6789.c` at the cited line).  `thermal/0002` also cites
`drivers/thermal/mediatek/pmic_temp.c` with `mt6366_cali_data[]`,
`mt6366_pmic_tz_data` and `mt6366_get_cali_data()`.  No release tag, commit
or source tarball is named.  Exact vendor file/function mappings are
therefore UNKNOWN except where quoted below.

## Summary

- Classification: **copied code = 0** (verbatim copying cannot be established
  without a vendor tree), **restructured code = 39**, **register facts and
  tables only = 20**.  MediaTek-copyright files are mostly structured like
  downstream drivers; they are classed restructured, not proven copied.
- License headers: new C files use `GPL-2.0-only`; new DT headers use
  `GPL-2.0-only OR BSD-2-Clause`; existing upstream files retain their
  original SPDX (some still use `GPL-2.0`, which is an upstream pre-existing
  choice, not a new file).  No non-GPL-compatible license text was found in
  any new or modified source header.  No `All rights reserved`, proprietary
  or confidential notice was found.
- Flagged copyrights: 11 new files carry `MediaTek Inc.` copyright
  (listed below); `drivers/pmdomain/mediatek/mt6789-pm-domains.h` also names
  `Author: Owen Chen <owen.chen@mediatek.com>` at its header.  `touch/0002`
  says "Based on the Chipone/Motorola ICNL9922C touchscreen driver by Miao
  Defang" without a license/permission statement.  These are flags for the
  owner, not a legality ruling.
- MediaTek-copyright new files: `include/dt-bindings/clock/mt6789-clk.h`,
  `include/dt-bindings/reset/mt6789-resets.h`,
  `include/dt-bindings/pinctrl/mediatek,mt6789-pinfunc.h`,
  `drivers/clk/mediatek/clk-mt6789-apmixedsys.c`,
  `clk-mt6789-topckgen.c`, `clk-mt6789-infracfg_ao.c`,
  `clk-mt6789-imp_iic_wrap.c`, `clk-mt6789-mfgcfg.c`,
  `drivers/pinctrl/mediatek/pinctrl-mt6789.c`,
  `drivers/pinctrl/mediatek/pinctrl-mtk-mt6789.h`,
  `drivers/pmdomain/mediatek/mt6789-pm-domains.h`.
- Suggested paths are per row; the owner must decide whether to keep the
  header plus derivation statement, rewrite from a datasheet/upstream
  equivalent, or drop.  No file is declared legally safe here.

## New C/H files (24)

| Path | License (SPDX) | Copyright holders | Vendor source/file/function | Class | Suggested path |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `drivers/clk/mediatek/clk-mt6789-apmixedsys.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2022 MediaTek Inc. | vendor bring-up lists/bootloader/stock DT (where stated) or MediaTek 2021/2022 copyright; exact vendor file/release UNKNOWN | restructured code | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `drivers/clk/mediatek/clk-mt6789-imp_iic_wrap.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2022 MediaTek Inc. | vendor bring-up lists/bootloader/stock DT (where stated) or MediaTek 2021/2022 copyright; exact vendor file/release UNKNOWN | restructured code | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `drivers/clk/mediatek/clk-mt6789-infracfg_ao.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2022 MediaTek Inc. | vendor bring-up lists/bootloader/stock DT (where stated) or MediaTek 2021/2022 copyright; exact vendor file/release UNKNOWN | restructured code | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `drivers/clk/mediatek/clk-mt6789-mfgcfg.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2022 MediaTek Inc.; * Copyright (c) 2026 Diky Vinus <dikyvinus@gmail.com> | vendor bring-up lists/bootloader/stock DT (where stated) or MediaTek 2021/2022 copyright; exact vendor file/release UNKNOWN | restructured code | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `drivers/clk/mediatek/clk-mt6789-mm.c` | `// SPDX-License-Identifier: GPL-2.0-only` | (no Copyright line in first 60 lines) | vendor bring-up lists/bootloader/stock DT (where stated) or MediaTek 2021/2022 copyright; exact vendor file/release UNKNOWN | restructured code | Keep SPDX header; add author/provenance statement; verify no vendor code without attribution |
| `drivers/clk/mediatek/clk-mt6789-topckgen.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2022 MediaTek Inc. | vendor bring-up lists/bootloader/stock DT (where stated) or MediaTek 2021/2022 copyright; exact vendor file/release UNKNOWN | restructured code | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `drivers/gpu/drm/panel/panel-chipone-icnl9922c.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2026 Diky Vinus <dikyvinus@gmail.com> | vendor panel init sequence / DSC values; `mp01-kernel` display path named in `docs/display-bringup.md:116-118`; exact file/release UNKNOWN | restructured code | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `drivers/iio/common/mtk_scp_sensorhub/mtk_scp_sensorhub.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2026 Diky Vinus | no vendor source named in `sensorhub/0002`; release/file UNKNOWN | restructured code | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `drivers/input/touchscreen/chipone_icnl9922c.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2026 Diky Vinus | Chipone/Motorola ICNL9922C touchscreen driver by Miao Defang (named in `touch/0002` header/message); release/file not in repo | restructured code | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `drivers/nvmem/mt6358-efuse.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2026 Diky Vinus <dikyvinus@gmail.com> | PMIC OTP sequence; no vendor source named in `nvmem/0003`; release/file UNKNOWN | restructured code | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `drivers/phy/mediatek/phy-mtk-mipi-dsi-mt6789.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2026 Diky Vinus <dikyvinus@gmail.com> | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `drivers/pinctrl/mediatek/pinctrl-mt6789.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (C) 2021 MediaTek Inc. | vendor BSP pinctrl tables/debugfs referenced in `pinctrl/0002`; exact file/release UNKNOWN | restructured code | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `drivers/pinctrl/mediatek/pinctrl-mtk-mt6789.h` | `/* SPDX-License-Identifier: GPL-2.0-only */` | * Copyright (C) 2021 MediaTek Inc. | vendor BSP pinctrl tables/debugfs referenced in `pinctrl/0002`; exact file/release UNKNOWN | register facts and tables only | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `drivers/pmdomain/mediatek/mt6789-pm-domains.h` | `/* SPDX-License-Identifier: GPL-2.0-only */` | * Copyright (c) 2022 MediaTek Inc. | vendor kernel genpd states/subdomain table referenced in `pmdomain/0003`; exact file/release UNKNOWN | register facts and tables only | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `drivers/power/supply/cw2217_battery.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2026 Diky Vinus <dikyvinus@gmail.com> | no vendor source named in `power/0012`; release/file UNKNOWN | restructured code | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `drivers/remoteproc/mtk_scp_rv55.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2026 Diky Vinus | no vendor source named in `scp/0002`; release/file UNKNOWN | restructured code | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `drivers/soc/mediatek/mt6789-mmsys.h` | `/* SPDX-License-Identifier: GPL-2.0-only */` | (no Copyright line in first 60 lines) | live register readback described in `display/0008`; vendor release/file UNKNOWN | register facts and tables only | Keep SPDX header; add author/provenance statement; verify no vendor code without attribution |
| `drivers/thermal/mediatek/mt6366_thermal.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2026 Diky Vinus <dikyvinus@gmail.com> | MediaTek downstream `drivers/thermal/mediatek/pmic_temp.c`: `mt6366_cali_data[]`, `mt6366_pmic_tz_data`, `mt6366_get_cali_data()` named in `thermal/0002`; release/file not in repo | restructured code | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `include/dt-bindings/clock/mt6789-clk.h` | `/* SPDX-License-Identifier: (GPL-2.0-only OR BSD-2-Clause) */` | * Copyright (c) 2022 MediaTek Inc. | vendor bring-up lists/bootloader/stock DT (where stated) or MediaTek 2021/2022 copyright; exact vendor file/release UNKNOWN | register facts and tables only | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `include/dt-bindings/gce/mt6789-gce.h` | `/* SPDX-License-Identifier: (GPL-2.0-only OR BSD-2-Clause) */` | * Copyright (C) 2026 Diky Vinus <dikyvinus@gmail.com> | downstream MT6789 GCE platform data/header referenced in `display/0021` and `display/0033`; exact file/release UNKNOWN | register facts and tables only | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `include/dt-bindings/memory/mt6789-larb-port.h` | `/* SPDX-License-Identifier: (GPL-2.0-only OR BSD-2-Clause) */` | * Copyright (c) 2026 Diky Vinus <dikyvinus@gmail.com> | mainline MT8188 reuse / live readback described in `display/0020` and `display/0031`; vendor release/file UNKNOWN | register facts and tables only | Keep SPDX + Diky copyright; add vendor derivation statement and attribution/permission where cited; rewrite from datasheet if permission unavailable |
| `include/dt-bindings/pinctrl/mediatek,mt6789-pinfunc.h` | `/* SPDX-License-Identifier: (GPL-2.0-only OR BSD-2-Clause) */` | * Copyright (C) 2021 MediaTek Inc. | vendor BSP pinctrl tables/debugfs referenced in `pinctrl/0002`; exact file/release UNKNOWN | register facts and tables only | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |
| `include/dt-bindings/power/mediatek,mt6789-power.h` | `/* SPDX-License-Identifier: (GPL-2.0-only OR BSD-2-Clause) */` | (no Copyright line in first 60 lines) | vendor kernel genpd states/subdomain table referenced in `pmdomain/0003`; exact file/release UNKNOWN | register facts and tables only | Keep SPDX header; add author/provenance statement; verify no vendor code without attribution |
| `include/dt-bindings/reset/mt6789-resets.h` | `/* SPDX-License-Identifier: (GPL-2.0-only OR BSD-2-Clause) */` | * Copyright (c) 2022 MediaTek Inc. | vendor bring-up lists/bootloader/stock DT (where stated) or MediaTek 2021/2022 copyright; exact vendor file/release UNKNOWN | register facts and tables only | Keep SPDX + MediaTek copyright; add derivation/permission statement from MediaTek or rewrite from datasheet/upstream equivalent; do not merge until provenance is resolved (no legality decision) |

## Modified C/H files (35)

| Path | License (SPDX) | Copyright holders | Vendor source/file/function | Class | Suggested path |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `drivers/gpu/drm/mediatek/mtk_crtc.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_ddp_comp.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_ddp_comp.h` | `/* SPDX-License-Identifier: GPL-2.0-only */` | * Copyright (c) 2015 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_disp_aal.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2021 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_disp_ccorr.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2021 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_disp_color.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2017 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_disp_drv.h` | `/* SPDX-License-Identifier: GPL-2.0-only */` | * Copyright (c) 2020 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_disp_gamma.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2021 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_disp_ovl.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_disp_rdma.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_drm_drv.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/mediatek/mtk_dsi.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/gpu/drm/panfrost/panfrost_drv.c` | `// SPDX-License-Identifier: GPL-2.0` | /* Copyright 2018 Marty E. Plummer <hanetzer@startmail.com> */; /* Copyright 2019 Linaro, Ltd., Rob Herring <robh@kernel.org> */; /* Copyright 2019 Collabora ltd. */ | UNKNOWN — no vendor source/file/release named in the tree | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/i2c/busses/i2c-mt65xx.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2014 MediaTek Inc. | UNKNOWN — no vendor source/file/release named in the tree | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/iio/adc/mt6359-auxadc.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2021 MediaTek Inc.; * Copyright (c) 2024 Collabora Ltd | UNKNOWN — no vendor source/file/release named in the tree | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/input/keyboard/mtk-pmic-keys.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (C) 2017 MediaTek, Inc. | UNKNOWN — no vendor source/file/release named in the tree | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/iommu/mtk_iommu.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015-2016 MediaTek Inc. | mainline MT8188 reuse / live readback described in `display/0031`; vendor release/file UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/leds/flash/leds-sgm3140.c` | `// SPDX-License-Identifier: GPL-2.0` | // Copyright (C) 2020 Luca Weiss <luca@z3ntu.xyz> | UNKNOWN — no vendor source/file/release named in the tree | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/mailbox/mtk-cmdq-mailbox.c` | `// SPDX-License-Identifier: GPL-2.0` | // Copyright (c) 2018 MediaTek Inc. | downstream MT6789 GCE platform data/header referenced in `display/0021` and `display/0033`; exact file/release UNKNOWN | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/memory/mtk-smi.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015-2016 MediaTek Inc. | vendor direct-to-common skip mask and generation-2 SMI data referenced in `display/0029` and `display/0030`; exact file/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/mfd/mt6397-core.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2014 MediaTek Inc. | UNKNOWN — no vendor source/file/release named in the tree | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/phy/mediatek/phy-mtk-mipi-dsi.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/phy/mediatek/phy-mtk-mipi-dsi.h` | `/* SPDX-License-Identifier: GPL-2.0 */` | * Copyright (c) 2019 MediaTek Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/pmdomain/mediatek/mtk-pm-domains.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2020 Collabora Ltd. | vendor kernel genpd states/subdomain table referenced in `pmdomain/0003`; exact file/release UNKNOWN | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/power/supply/bq25890_charger.c` | `// SPDX-License-Identifier: GPL-2.0-or-later` | * Copyright (C) 2015 Intel Corporation | SC89601A quirks/datasheet referenced in power series messages (no vendor source file/release in repo) | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/pwm/pwm-mtk-disp.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | UNKNOWN — no vendor source/file/release named in the tree | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/soc/mediatek/mtk-mmsys.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2014 MediaTek Inc. | live register readback described in `display/0008`; vendor release/file UNKNOWN | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/soc/mediatek/mtk-mutex.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | UNKNOWN — no vendor source/file/release named in the tree | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/soc/mediatek/mtk-pmic-wrap.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2014 MediaTek Inc. | vendor BSP arbiter-priority mask/register map referenced in `pwrap/0003`; exact file/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/soc/mediatek/mtk-regulator-coupler.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (C) 2022 Collabora, Ltd. | SoC regulator-coupling data; vendor release/file UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `drivers/soc/mediatek/mtk-socinfo.c` | `// SPDX-License-Identifier: GPL-2.0` | * Copyright (c) 2023 MediaTek Inc. | UNKNOWN — no vendor source/file/release named in the tree | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/spi/spi-mt65xx.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2015 MediaTek Inc. | UNKNOWN — no vendor source/file/release named in the tree | register facts and tables only | Keep existing upstream header; no vendor code to relicense; add register-source note in changelog |
| `drivers/thermal/mediatek/lvts_thermal.c` | `// SPDX-License-Identifier: GPL-2.0-only` | * Copyright (c) 2023 MediaTek Inc. | MediaTek downstream kernel named in `lvts/0003`/`0004`/`0007`; exact file/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `include/dt-bindings/thermal/mediatek,lvts-thermal.h` | `/* SPDX-License-Identifier: (GPL-2.0-only OR BSD-2-Clause) */` | * Copyright (c) 2023 MediaTek Inc. | MediaTek downstream kernel named in `lvts/0003`/`0004`/`0007`; exact file/release UNKNOWN | register facts and tables only | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |
| `include/linux/phy/phy-mipi-dphy.h` | `/* SPDX-License-Identifier: GPL-2.0 */` | * Copyright (C) 2018 Cadence Design Systems Inc. | `mp01-kernel` display path (`drivers/gpu/drm/mediatek/mediatek_v2/`, `platform/mtk_drm_6789.c`) named in `docs/display-bringup.md:116-118`; exact vendor file/function/release UNKNOWN | restructured code | Keep existing upstream header; add derivation statement in the patch message/comments for vendor-derived hunk |

## Appendix A - bindings, DTS and other files

### New DT bindings (10) - schema / register facts and tables only

- `Documentation/devicetree/bindings/clock/mediatek,mt6789-clock.yaml`
- `Documentation/devicetree/bindings/clock/mediatek,mt6789-sys-clock.yaml`
- `Documentation/devicetree/bindings/display/panel/chipone,icnl9922c.yaml`
- `Documentation/devicetree/bindings/iio/mediatek,mt6789-scp-sensorhub.yaml`
- `Documentation/devicetree/bindings/input/touchscreen/chipone,icnl9922c-ts.yaml`
- `Documentation/devicetree/bindings/nvmem/mediatek,mt6358-efuse.yaml`
- `Documentation/devicetree/bindings/pinctrl/mediatek,mt6789-pinctrl.yaml`
- `Documentation/devicetree/bindings/power/supply/cellwise,cw2217.yaml`
- `Documentation/devicetree/bindings/remoteproc/mediatek,mt6789-scp.yaml`
- `Documentation/devicetree/bindings/thermal/mediatek,mt6366-pmic-thermal.yaml`

### Modified DT bindings (37) - existing upstream schema; hardware IDs/data only

- `Documentation/devicetree/bindings/arm/mediatek.yaml`
- `Documentation/devicetree/bindings/arm/mediatek/mediatek,mmsys.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,aal.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,ccorr.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,color.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,dither.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,dsc.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,dsi.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,gamma.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,ovl.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,postmask.yaml`
- `Documentation/devicetree/bindings/display/mediatek/mediatek,rdma.yaml`
- `Documentation/devicetree/bindings/gpu/arm,mali-bifrost.yaml`
- `Documentation/devicetree/bindings/i2c/i2c-mt65xx.yaml`
- `Documentation/devicetree/bindings/iio/adc/mediatek,mt2701-auxadc.yaml`
- `Documentation/devicetree/bindings/iio/adc/mediatek,mt6359-auxadc.yaml`
- `Documentation/devicetree/bindings/input/mediatek,mt6779-keypad.yaml`
- `Documentation/devicetree/bindings/input/mediatek,pmic-keys.yaml`
- `Documentation/devicetree/bindings/iommu/mediatek,iommu.yaml`
- `Documentation/devicetree/bindings/leds/leds-sgm3140.yaml`
- `Documentation/devicetree/bindings/mailbox/mediatek,gce-mailbox.yaml`
- `Documentation/devicetree/bindings/memory-controllers/mediatek,smi-common.yaml`
- `Documentation/devicetree/bindings/memory-controllers/mediatek,smi-larb.yaml`
- `Documentation/devicetree/bindings/mfd/mediatek,mt6397.yaml`
- `Documentation/devicetree/bindings/mfd/mediatek,mt8195-scpsys.yaml`
- `Documentation/devicetree/bindings/nvmem/mediatek,efuse.yaml`
- `Documentation/devicetree/bindings/phy/mediatek,dsi-phy.yaml`
- `Documentation/devicetree/bindings/power/mediatek,power-controller.yaml`
- `Documentation/devicetree/bindings/power/supply/bq25890.yaml`
- `Documentation/devicetree/bindings/pwm/mediatek,pwm-disp.yaml`
- `Documentation/devicetree/bindings/soc/mediatek/mediatek,mutex.yaml`
- `Documentation/devicetree/bindings/soc/mediatek/mediatek,pwrap.yaml`
- `Documentation/devicetree/bindings/spi/mediatek,spi-mt65xx.yaml`
- `Documentation/devicetree/bindings/thermal/mediatek,lvts-thermal.yaml`
- `Documentation/devicetree/bindings/ufs/mediatek,ufs.yaml`
- `Documentation/devicetree/bindings/vendor-prefixes.yaml`
- `Documentation/devicetree/bindings/watchdog/mediatek,mtk-wdt.yaml`

### DTS files (2) - register facts/tables (board and SoC wiring)

- `arch/arm64/boot/dts/mediatek/mt6789-advan-x1.dts`
- `arch/arm64/boot/dts/mediatek/mt6789.dtsi`

Both DTS files carry `Copyright (c) 2026 Diky Vinus` and
`SPDX-License-Identifier: (GPL-2.0-only OR BSD-2-Clause)`.  Their values are
described in the arm64-dts messages as live readback/vendor DT; vendor release
UNKNOWN.  Suggested path: keep headers and add the derivation statement where
the values are vendor-derived.

## Firmware blobs and references

Tracked binary blobs under `initramfs/lib/firmware/` (not in patches; no
patch contains a binary diff):

- `initramfs/lib/firmware/chipone/icnl9922c.bin` - 71,792 B.
  `firmware-name` reference: `patches/touch/0001...:61,91`,
  `patches/touch/0002...:130,801`,
  `patches/arm64-dts/0014...:67`, `dts/mt6789-advan-x1.dts:1101`,
  `README.md:56`.
- `initramfs/lib/firmware/mediatek/mt6789/scp_rv55.bin` - 757,973 B.
  Reference: `patches/scp/0001...:95`, `patches/scp/0002...:318-325`,
  `patches/arm64-dts/0015...:73`, `dts/mt6789.dtsi:985`.
- `initramfs/lib/firmware/mediatek/mt6789/scp_rv55_dram.bin` - 274,496 B.
  Reference: `patches/arm64-dts/0015...:74`, `dts/mt6789.dtsi:986`.

Firmware-name strings appear only as DT properties/driver strings; no binary
data is in any patch.  Redistribution/license status is explicitly unresolved
at `README.md:115-118`; this audit does not resolve it.

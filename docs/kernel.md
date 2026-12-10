# Kernel

Base: upstream Linux **7.4-rc6** (`LINUX_REF=v7.4-rc6`), the tree the series was
developed and apply-tested on. Bumping the base means re-running
`build/build-kernel.sh` so the fragment check catches stale symbols.

## Patch series

`patches/mt6789-soc/`, applied in numeric order by `build/prepare-kernel.sh`:

| Patch | Subject |
| :--- | :--- |
| 0001-0002 | dt-bindings: clock: MT6789 clock and reset IDs, controllers |
| 0003 | clk: mediatek: MT6789 apmixedsys |
| 0004 | clk: mediatek: MT6789 topckgen |
| 0005 | clk: mediatek: MT6789 infracfg_ao |
| 0006 | clk: mediatek: MT6789 imp_iic_wrap |
| 0007-0008 | pinctrl: MT6789 binding and driver (222 pins, 160 EINT) |
| 0009-0011 | pwrap: MT6789 wrapper + MT6366 PMIC |
| 0012-0013 | power domains: MT6789 binding and driver (15 domains) |
| 0014 | dt-bindings: UFS host for MT6789 |
| 0015 | dt-bindings: Advan X1 board compatible |
| 0016 | arm64: dts: MT6789 SoC + Advan X1 board (stage 1) |
| 0017 | arm64: dts: PMIC, regulators and RTC (stage 2) |
| 0018 | arm64: dts: UFS and VEMC regulator (stage 3) |
| 0019 | clk: mediatek: MT6789 mmsys clock gates |
| 0020-0023 | mmsys and mutex: binding + driver |
| 0024-0030 | drm/mediatek: MT6789 DDP main path, OVL, RDMA, COLOR, CCORR, GAMMA, AAL |
| 0031-0034 | DDP/DSI bindings, MT6789 DSI data, DSC stream support |
| 0035-0036 | Chipone ICNL9922C panel: binding + driver (60/90/120 Hz, DSC) |
| 0037-0038 | MIPI-TX DSI PHY: binding + MT6789 driver |
| 0039-0042 | I2C and display PWM: binding + driver |
| 0043-0046 | SMI and display IOMMU: binding + driver |
| 0047 | dt-bindings: scpsys compatible |
| 0048 | arm64: dts: MT6789 power domains, display path, DSI/PHY/PWM and Advan X1 panel |
| 0049 | arm64: dts: ramoops pstore window (console log survives a normal reboot) |
| 0050 | arm64: dts: disable MCQ on the MT6789 UFS host |
| 0051 | arm64: dts: UFS clock frequency table (driver owns the UFS clocks) |
| 0052-0060 | drm/mediatek display bring-up: DSI cmd-mode start, MIPI-TX PLL busy-wait, mmsys shadow path (workaround), DSC plumbing + encoder programming, head OVL background colour, OVL relay mode + bootloader splash halt, RDMA 10-bit input, DSI wait-fifo |

Notes:

- The DTS is built up in stages; each stage was compiled and `dtbs_check`ed
  before the next was added.
- The ramoops window is the one the running MT6789 Android system uses
  (0xe0000 at 0x48090000, console 0x40000, pmsg 0x10000, no ECC), confirmed
  via `/proc/cmdline`, `/proc/iomem` and `/sys/fs/pstore`. `CONFIG_PSTORE_CONSOLE`
  captures printk continuously, so after any reboot
  `/sys/fs/pstore/console-ramoops-0` holds the previous boot log even without
  a panic; `/dev/pmsg0` (`CONFIG_PSTORE_PMSG`) accepts userspace markers.
- Every display value in the series comes from live register readback on the
  stock kernel (mmsys routing, mutex module IDs, gate bits, OVL/RDMA/COLOR/
  CCORR/GAMMA programming, DSI word count) or from reversing the vendor panel
  module (init sequence, VFP table, DSC parameters). Vendor BSP source was
  treated as a hypothesis only.
- The panel driver exposes 60, 90 and 120 Hz; the DSI host programs the
  compressed word count and PS type 5 when the panel supplies DSC state.
- `CONFIG_MTK_CMDQ=n`: the board DT has no GCE client region, so mtk-drm
  programs DPP registers directly; this also avoids demoting `MTK_MMSYS` to
  `=m` through the `MTK_CMDQ || MTK_CMDQ=n` dependency.
- UFS keeps the `mediatek,mt8183-ufshci` fallback; the binding was extended
  (variable clock list, optional `phys`/`resets`) rather than inventing a
  `mt6789-ufshci` compatible. The host reports the legacy single doorbell as
  removed (capabilities bit 29) although it has no MCQ (bit 30), so
  `mediatek,ufs-disable-mcq` makes the driver apply
  `UFSHCD_QUIRK_BROKEN_LSDBS_CAP` and use the legacy doorbell.
- UFS needs `freq-table-hz`: `ufshcd_pltfrm` only fills its clock list when
  that property exists, and without it `ufshcd_setup_clocks()` never enables
  the UFS clocks - `clk_disable_unused` then turns the bootloader-enabled gates
  off while the controller IRQ is live, and the next `ufshcd_intr` register
  read panics with a synchronous external abort. The table is all zeros (no
  rate forced), matching the vendor DT and mt8195.
- MMC is deliberately absent: no SD card is available for raw verification, so
  the MSDC block cannot be confirmed and is not added.
- The LVTS series is not included yet: MT6789 needs a runtime RCK calibration
  op in the shared driver before sensor data can be upstreamed.

## Config fragments

`config/*.configfrag` are merged over `arm64 defconfig` with
`scripts/kconfig/merge_config.sh`:

- `mt6789-advan-x1.configfrag` - board/SoC: clk, pinctrl, 8250 console,
  watchdog, pstore, pwrap/MT6366, SCPSYS, UFS, DRM/KMS display (mmsys, DSI,
  panel, backlight), rootfs basics, USB gadget, plus build-speed settings
  (no debug info, no lockdep).
- `mobile-perf.configfrag` - distro policy: uclamp, PSI, MGLRU, zswap/zram,
  BBR, nftables NAT, desktop filesystems.

`build-kernel.sh` refuses to continue if a requested `=y`/`=m` symbol did not
survive `olddefconfig`.

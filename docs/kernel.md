# Kernel

Base: upstream Linux **7.4-rc6** (`LINUX_REF=v7.4-rc6`), the tree the series was
developed and apply-tested on. Bumping the base means re-running
`build/build-kernel.sh` so the fragment check catches stale symbols.

## Patch series

`patches/`, applied in the order listed in `patches/series` by
`build/prepare-kernel.sh`:

| Patch | Subject |
| :--- | :--- |
| 0001-0002 | dt-bindings: clock: MT6789 clock and reset IDs, controllers |
| 0003 | clk: mediatek: MT6789 apmixedsys |
| 0004 | clk: mediatek: MT6789 topckgen |
| 0005 | clk: mediatek: MT6789 infracfg_ao |
| 0006 | clk: mediatek: MT6789 imp_iic_wrap |
| 0007-0008 | pinctrl: MT6789 binding and driver (222 pins, 160 EINT) |
| 0009-0012 | pwrap: arbiter-SoC fix, MT6789 wrapper + MT6366 PMIC |
| 0013-0015 | power domains: MT6789 binding and driver (15 domains) |
| 0016 | dt-bindings: UFS host for MT6789 |
| 0017 | dt-bindings: Advan X1 board compatible |
| 0018 | arm64: dts: MT6789 SoC + Advan X1 board (stage 1) |
| 0019 | arm64: dts: MT6789 SCPSYS power domains |
| 0020 | arm64: dts: PMIC, regulators and RTC |
| 0021 | arm64: dts: UFS and VEMC regulator |
| 0022 | arm64: dts: ramoops pstore window |
| 0023 | arm64: dts: disable MCQ on the MT6789 UFS host |
| 0024 | arm64: dts: UFS clock frequency table |
| 0025 | arm64: dts: fix MT6789 32 kHz oscillator frequency |
| 0026 | arm64: dts: add MT6789 imp_iic_wrap clock controller nodes |
| 0027 | arm64: dts: add UART0 pinctrl state on the Advan X1 |

The display series and its bring-up fixups were reverted from `main`; display
development lives on the `display-v2` branch. The register work, boot logs and
conclusions are kept in [`docs/display-bringup.md`](display-bringup.md).

Notes:

- The DTS is built up in stages; each stage was compiled and `dtbs_check`ed
  before the next was added.
- The ramoops window is the one the running MT6789 Android system uses
  (0xe0000 at 0x48090000, console 0x40000, pmsg 0x10000, no ECC), confirmed
  via `/proc/cmdline`, `/proc/iomem` and `/sys/fs/pstore`. `CONFIG_PSTORE_CONSOLE`
  captures printk continuously, so after any reboot
  `/sys/fs/pstore/console-ramoops-0` holds the previous boot log even without
  a panic; `/dev/pmsg0` (`CONFIG_PSTORE_PMSG`) accepts userspace markers.
- UFS uses `mediatek,mt6789-ufshci` with the `mediatek,mt8183-ufshci`
  fallback; the binding was extended (variable clock list, optional
  `phys`/`resets`) for the MT6789 compatible. The host reports the legacy single doorbell as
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
  watchdog, pstore, pwrap/MT6366, SCPSYS, UFS, rootfs basics (ext4/f2fs
  including f2fs compression codecs, exFAT), USB gadget, plus build-speed
  settings (no debug info, no lockdep), plus the Mali-G57 MC2 GPU
  (Panfrost and the MT6789 MFGCFG gate clock).
- `mobile-perf.configfrag` - distro policy: uclamp, PSI, MGLRU, built-in
  zram/zswap (lz4/zstd backends for systemd-zram-generator), compressed
  firmware and AF_ALG crypto, LSM/hardening baseline, BBR, nftables NAT,
  desktop filesystems/compression codecs.

`build-kernel.sh` refuses to continue if a requested `=y`/`=m` symbol did not
survive `olddefconfig`.

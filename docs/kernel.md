# Kernel

Base: mainline Linux commit
`a79543c10b2022bbe6bc557a4c2f945f3b959e9e`, recorded in `BASE`.
Bumping the base means re-running `build/prepare-kernel.sh` and
`build/build-kernel.sh` so the fragment check catches stale symbols.

## Patch series

`patches/`, applied in the order listed in `patches/series` by
`build/prepare-kernel.sh`.  Wave-1 series carry DT bindings and driver
changes; all DTS patches are in `arm64-dts`, which is applied last (wave 2).
Fixups are folded into the patches that introduce the code, except the ones
listed in [`TODO.md`](TODO.md).

| Series | Patches | Subject |
| :--- | :--- | :--- |
| clk | 0001-0008 | MT6789 clock/reset IDs and controller bindings, apmixedsys, topckgen (incl. MFG mux park), infracfg_ao, imp_iic_wrap, MFGCFG |
| pinctrl | 0001-0002 | MT6789 pinctrl binding and driver (222 pins, 160 EINT) |
| pmdomain | 0001-0007 | MT6789 power-domain bindings/drivers, MFG supplies, DISP bus protection and regulator coupler |
| pwrap | 0001-0004 | arbiter-SoC fix, MT6789 wrapper + MT6366 PMIC bindings/drivers |
| ufs | 0001 | MT6789 UFS host binding (DTS is in arm64-dts) |
| usb | 0001 | MT6789 MUSB/USB2 T-PHY bindings and role-switch port (DTS is in arm64-dts) |
| watchdog | 0001-0002 | MTK watchdog binding and MT6789 TOPRGU reset data (DTS is in arm64-dts) |
| consys | 0001-0007 | MT6789 CONNSYS core, ROM patch loading, BTIF transport, STP/WMT and native HCI-over-STP Bluetooth transport |
| gpu | 0001-0002 | Mali Bifrost/MT6789 compatible and Panfrost match |
| display | 0001-0030 | MT6789 display pipeline: prep fixes, bindings, mmsys/mutex, mmsys clk driver, DRM/KMS DDP/DSC components, DSI, panel, PHY, SMI/IOMMU/GCE, TPS65132 |
| spi | 0001-0002 | MT6789 SPI binding and driver data |
| touch | 0001-0002 | Chipone ICNL9922C SPI TDDI binding and driver |
| adc | 0001-0003 | MT6366 PMIC AUXADC and MT6789 AP AUXADC bindings, MT6358 VCDT fix |
| input | 0001-0003 | MT6366 PMIC keys and MT6789 keypad compatibles, MT6358 long-press fix |
| nvmem | 0001-0003 | MT6789 efuse compatible, MT6358/MT6366 PMIC eFuse binding/driver |
| soc | 0001 | MT6789 SoC support in mtk-socinfo |
| thermal | 0001-0002 | MT6366 PMIC thermal binding/driver |
| leds | 0001-0002 | Awinic AW3641E compatible and leds-sgm3140 VIN supply |
| lvts | 0001-0006 | MT6789 LVTS binding, V5 RCK/STAGE3/zero-MSR/settle support and controller data/OF match |
| power | 0001-0009 | Southchip prefix and SC89601A binding/quirk split/chip data |
| maintainers | 0001 | MAINTAINERS entries for the files added by the series |
| arm64-dts | 0001-0029 | Advan X1 board binding, MT6789 SoC/board base and all peripheral DTS patches (including the former cpufreq DTS and CPU idle states) |

`dts/mt6789.dtsi` and `dts/mt6789-advan-x1.dts` mirror the final files from
applying `patches/series` to the commit in `BASE`.  Display status is in
[`display-bringup.md`](display-bringup.md) and open work in
[`TODO.md`](TODO.md).

Touch (Chipone ICNL9922C SPI TDDI) is also hardware-verified and working.
Bluetooth over CONNSYS STP/WMT is hardware-verified (`hci0` init, `Set
Powered`, BR/EDR `Inquiry`); Wi-Fi remains a follow-up host-driver effort.
Hardware testing reports the system mostly stable and the Mali-G57 MC2 GPU
working. Boot succeeds consistently without `bl2_ext` display init or after a
full cold display init, but intermittently fails when booted after `bl2_ext`
initialises the display; after suspend the display consistently fails to
re-init and leaves a gray blank screen. The SCP RV55 sensorhub is hardware-verified (IIO accelerometer, gyroscope,
magnetometer, light and proximity sensors), but its series is deferred from
this tree: bootloader SCP handover, SiP/IIO cleanup and reserved-memory
audit are still pending.

The input/ADC/nvmem/soc/thermal additions use existing mainline drivers and
complete their consumers in the DT:

- MT6366 PMIC keys (`mtk-pmic-keys` with MT6358 register data and the
  long-press reset bit fix; `input/0003`, DTS in `arm64-dts/0016`) and the
  MT6789 volume-down keypad (`mt6779-keypad` with the MT6779 fallback;
  `input/0002`, DTS in `arm64-dts/0017`).
- MT6789 AP AUXADC (`mt6577_auxadc`, MT6765 fallback) with channels 0/1 wired
  to `generic-adc-thermal` board NTC sensors and `ap-ntc-thermal` /
  `ltepa-ntc-thermal` zones; MT6366 PMIC AUXADC (`mt6359_auxadc`, MT6358
  fallback, VCDT request bit fix) with the PMU/VCORE/VPROC/VGPU channels wired
  to `mt6366-pmic-thermal` zones. The board NTC zones use the stock
  thermal shutdown thresholds (ap_ntc 80 C SKIN, ltepa_ntc 110 C
  POWER_AMPLIFIER); the PMIC zones have no stock trip entries and stay
  trip-less (`adc/0001-0003`, thermal DTS in `arm64-dts/0021` and
  `arm64-dts/0023`).
- MT6789 efuse (`nvmem_mtk-efuse`, generic `mediatek,efuse` fallback) with
  `socinfo-data1/2` cells for `mtk-socinfo`, the `lvts-calib` cell and the
  MT6358/MT6366 PMIC eFuse (`nvmem-mt6358-efuse`) supplying the 12-byte
  thermal calibration cell used by the PMIC thermal driver (DTS in
  `arm64-dts/0019-0020`).
- Awinic AW3641E rear LED flash/torch via the mainline `leds-sgm3140`
  driver (GPIO99 enable, GPIO36 flash), exposed as `/sys/class/leds/white:flash`
  (DTS in `arm64-dts/0022`).
- MT6789 LVTS controller (`mt6789-lvts`) with eFuse calibration, 13 thermal
  zones (CPU/GPU/SOC/MD), passive/critical trips and CPU/GPU cooling maps;
  STAGE3 hardware reboot uses the lowest critical trip across a controller's
  zones (DTS in `arm64-dts/0023`, `lvts/0003`).
- CPU DVFS through the mainline `mediatek,cpufreq-hw` performance controller
  with VPROC11/VPROC12 supplies for the two clusters (DTS in
  `arm64-dts/0024`).
- MT6789 CPU idle states from the Advan X1 vendor_boot DTB using the
  mainline `arm,idle-state` binding.  The six Cortex-A55 CPUs use
  `cpu-off-l` and `cluster-off-l`; the two Cortex-A76 CPUs use
  `cpu-off-b` and `cluster-off-b`.  Latencies and PSCI suspend parameters
  come from that DTB.  The five deeper vendor states (`mcusysoff`,
  `system_mem`, `system_pll`, `system_bus`, `s2idle`) are restored from
  728554e in `arm64-dts/0028` as shared CPU idle states; 728554e listed
  them without any extra in-kernel coordinator.
- MT6366 vibrator via `regulator-haptic` (DTS in `arm64-dts/0018`).
- MT6789 USB2 OTG plumbing through the mainline MUSB glue, generic T-PHY v2
  and the RT1711H TCPC/TCPM; VBUS is supplied by the charger's `usb-otg-vbus`
  regulator and only enabled by the TCPC when sourcing (DTS in
  `arm64-dts/0025-0026`).  USB data/OTG role switching is not yet
  hardware-validated or stable; the VBUS/session workaround was removed.
- Charging, USB-C PD and battery gauging through the mainline `bq25890`
  driver (SC89601A compatible), `rt1711h`/TCPM and the CW2217 fuel gauge
  (DTS in `arm64-dts/0025`).

`tools/bringup-check/bringup-check.sh` verifies the channels, thermal zones,
socinfo, eFuse cells, LED flash, input devices, LVTS zones, CPU DVFS, haptic
and battery/charger/Type-C supplies after boot.  A hardware run reports
30 passed / 0 failed / 2 skipped (only the optional `evtest` tests skip; keys
were confirmed manually).  Verified on hardware: PMIC eFuse calibration
(`2b0164060000e0c41d061c06`), all 13 LVTS zones, CPU DVFS on policy0/policy6,
CW2217 gauge, SC89601A charger and RT1711H Type-C charging, pstore
console-ramoops persistence across reset, AW3641E LED
flash/torch, and `regulator-haptic` vibration via an `FF_RUMBLE` effect on
`/dev/input/event2` (`tools/bringup-check/haptic-test.py`).

The audio bring-up (MT6789 AFE, MT6366 codec, FS1599 amplifier, ACCDET and
UCM2 profile) is not included in this tree.

Notes:

- The MT6789 DTS is built up in the `arm64-dts` series from the base SoC and
  board files, then the peripheral DTS patches; each companion was compiled
  and `dtbs_check`ed in the original bring-up and the combined tree is kept in
  `dts/`.
- The ramoops window is the one the running MT6789 Android system uses
  (0xe0000 at 0x48090000, console 0x40000, pmsg 0x10000, no ECC), confirmed
  via `/proc/cmdline`, `/proc/iomem` and `/sys/fs/pstore`. `CONFIG_PSTORE_CONSOLE`
  captures printk continuously, so after any reboot
  `/sys/fs/pstore/console-ramoops-0` holds the previous boot log even without
  a panic; `/dev/pmsg0` (`CONFIG_PSTORE_PMSG`) accepts userspace markers.
- UFS uses `mediatek,mt6789-ufshci` with the `mediatek,mt8183-ufshci`
  fallback; the binding was extended (fixed seven clock names, optional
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
- The MT6789 LVTS series (`lvts/0001-0006`) adds the LVTS binding, V5
  manual-RCK calibration, STAGE3 hardware reboot, zero-MSR retry and start
  settle delay, and a final MT6789 controller data/OF match patch; the 13
  thermal zones are in `arm64-dts/0023`. All 13 zones were hardware-verified;
  `dt_binding_check` and `dtbs_check` pass in CI.

## Binding ownership

New bindings stay authored and maintained by the series author unless a
maintainer explicitly takes ownership.

## Config fragments

`config/*.configfrag` are merged over `arm64 defconfig` with
`scripts/kconfig/merge_config.sh`:

- `mt6789-advan-x1.configfrag` - board/SoC: clk, pinctrl, 8250 console,
  watchdog, pstore, pwrap/MT6366, SCPSYS, UFS, rootfs basics (ext4/f2fs
  including f2fs compression codecs, exFAT), USB gadget, plus build-speed
  settings (no debug info, no lockdep), plus the Mali-G57 MC2 GPU
  (Panfrost and the MT6789 MFGCFG gate clock), SPI, Chipone ICNL9922C
  touchscreen, PMIC keys,
  MT6789 keypad, AP/PMIC AUXADC, MTK efuse, MT6358 PMIC eFuse, MT6366 PMIC
  thermal, generic-adc-thermal NTC, AW3641E LED flash, MT6789 LVTS,
  `regulator-haptic`, CPU DVFS (`mediatek,cpufreq-hw`) and the battery/
  charger/Type-C stack (CW2217 gauge, SC89601A charger, RT1711H TCPM).
- `mobile-perf.configfrag` - distro policy: uclamp, PSI, MGLRU, built-in
  zram/zswap (lz4/zstd backends for systemd-zram-generator), compressed
  firmware and AF_ALG crypto, LSM/hardening baseline, BBR, nftables NAT,
  desktop filesystems/compression codecs.

`build-kernel.sh` refuses to continue if a requested `=y`/`=m` symbol did not
survive `olddefconfig`.

# Kernel

Base: upstream Linux **`master`** (commit
`64d0b2eb8742862beb59c400a33fafcf924f1165`; `LINUX_REF=master`).  Bumping the
base means re-running `build/prepare-kernel.sh` and `build/build-kernel.sh`
so the fragment check catches stale symbols.

## Patch series

`patches/`, applied in the order listed in `patches/series` by
`build/prepare-kernel.sh`.  Every series is self-contained: its DT bindings,
driver changes and DTS companion live together.  The base `arm64-dts` series
holds the SoC/board skeleton, ramoops, firmware carveouts and core clock/pinctrl
nodes; peripheral DTS changes live in the series that add the device.  Fixups
have been folded into the patches that introduce the code.

| Series | Patches | Subject |
| :--- | :--- | :--- |
| clk | 0001-0008 | MT6789 clock/reset IDs and controller bindings, apmixedsys, topckgen (incl. MFG mux park), infracfg_ao, imp_iic_wrap, MFGCFG |
| pinctrl | 0001-0002 | MT6789 pinctrl binding and driver (222 pins, 160 EINT) |
| arm64-dts | 0001-0006 | Advan X1 board binding, MT6789 SoC/board base, imp_iic_wrap clock nodes, UART0 pinctrl, ramoops, firmware-region carveouts |
| pmdomain | 0001-0006 | MT6789 power-domain bindings/drivers, MFG supplies, regulator coupler and SCPSYS DTS |
| pwrap | 0001-0005 | arbiter-SoC fix, MT6789 wrapper + MT6366 PMIC bindings/drivers and PMIC DTS |
| ufs | 0001-0002 | MT6789 UFS host binding and DTS (incl. MCQ disable and clock table) |
| watchdog | 0001-0002 | MTK watchdog MT6789 compatible and DTS node |
| gpu | 0001-0003 | Mali Bifrost/MT6789 compatible, Panfrost match and GPU/MFG DTS |
| display | 0001-0035 | MT6789 display pipeline: prep fixes, bindings, mmsys/mutex, mmsys clk driver, DRM/KMS DDP/DSC components, DSI, panel, PHY, I2C/PWM/SMI/IOMMU/GCE, DTS and OF graph wiring |
| spi | 0001-0003 | MT6789 SPI binding, driver data and SPI0 DTS node |
| touch | 0001-0003 | Chipone ICNL9922C SPI TDDI binding, driver and Advan X1 board wiring |
| scp | 0001-0003 | MT6789 SCP RV55 remoteproc binding, driver and DTS |
| sensorhub | 0001-0003 | MT6789 SCP sensorhub IIO binding, driver and Advan X1 wiring |
| adc | 0001-0004 | MT6366 PMIC AUXADC and MT6789 AP AUXADC bindings, MT6358 VCDT fix and AUXADC DTS |
| input | 0001-0006 | MT6366 PMIC keys and MT6789 keypad compatibles, MT6358 long-press fix, keys/keypad/haptic DTS |
| nvmem | 0001-0005 | MT6789 efuse compatible, MT6358/MT6366 PMIC eFuse binding/driver and efuse cell DTS |
| soc | 0001 | MT6789 SoC support in mtk-socinfo |
| thermal | 0001-0003 | MT6366 PMIC thermal binding/driver and board NTC/PMIC thermal DTS |
| leds | 0001-0003 | Awinic AW3641E compatible, leds-sgm3140 VIN supply and board flash DTS |
| lvts | 0001-0008 | MT6789 LVTS binding, per-SoC infrastructure, controller data/OF match and LVTS/thermal-zone DTS |
| cpufreq | 0001 | MT6789 CPU DVFS DTS |
| power | 0001-0013 | Southchip prefix, SC89601A binding/quirk split/chip data, CW2217 fuel gauge driver/binding and board charging DTS |
| audio | 0001-0009 | MT6789 AFE/MT6366 sound card, MT6358 lineout, FS1599 speaker amp and MT6358/MT6366 ACCDET bindings/drivers and board DTS |
| maintainers | 0001-0002 | MAINTAINERS entries for the files added by the series (incl. audio) |

`dts/mt6789.dtsi` and `dts/mt6789-advan-x1.dts` mirror the final files from
applying `patches/series` to upstream `master`.  The display series was
consolidated from the earlier incremental patches into 35 per-component
patches (the 1024-entry 12-bit gamma LUT fix is part of `display/0025`); the
register work, boot logs and conclusions are kept in
[`docs/display-bringup.md`](display-bringup.md).  With the display series the
board boots to the Plasma Mobile desktop with correct colour.

Touch (Chipone ICNL9922C SPI TDDI) and the SCP RV55 sensorhub are also
hardware-verified and working, including the IIO accelerometer, gyroscope,
magnetometer, light and proximity sensors.  The SCP/sensorhub series is not
yet upstream-ready (bootloader SCP handover, SiP/IIO cleanup and
reserved-memory audit still pending); see `patches/scp/` and
`patches/sensorhub/`.

The input/ADC/nvmem/soc/thermal additions use existing mainline drivers and
complete their consumers in the DT:

- MT6366 PMIC keys (`mtk-pmic-keys` with MT6358 register data and the
  long-press reset bit fix; `input/0004`) and the MT6789 volume-down keypad
  (`mt6779-keypad` with the MT6779 fallback; `input/0005`).
- MT6789 AP AUXADC (`mt6577_auxadc`, MT6765 fallback) with channels 0/1 wired
  to `generic-adc-thermal` board NTC sensors and `ap-ntc-thermal` /
  `ltepa-ntc-thermal` zones; MT6366 PMIC AUXADC (`mt6359_auxadc`, MT6358
  fallback, VCDT request bit fix) with the PMU/VCORE/VPROC/VGPU channels wired
  to `mt6366-pmic-thermal` zones (`adc/0001-0004`, `thermal/0003`).
- MT6789 efuse (`nvmem_mtk-efuse`, generic `mediatek,efuse` fallback) with
  `socinfo-data1/2` cells for `mtk-socinfo`, the `lvts-calib` cell and the
  MT6358/MT6366 PMIC eFuse (`nvmem-mt6358-efuse`) supplying the 12-byte
  thermal calibration cell used by the PMIC thermal driver (`nvmem/0004-0005`).
- Awinic AW3641E rear LED flash/torch via the mainline `leds-sgm3140`
  driver (GPIO99 enable, GPIO36 flash), exposed as `/sys/class/leds/white:flash`
  (`leds/0003`).
- MT6789 LVTS controller (`mt6789-lvts`) with eFuse calibration, 13 thermal
  zones (CPU/GPU/SOC/MD), passive/critical trips and CPU/GPU cooling maps
  (`lvts/0008`).
- CPU DVFS through the mainline `mediatek,cpufreq-hw` performance controller
  with VPROC11/VPROC12 supplies for the two clusters (`cpufreq/0001`).
- MT6366 vibrator via `regulator-haptic` (`input/0006`).
- Charging, USB-C PD and battery gauging through the mainline `bq25890`
  driver (SC89601A compatible), `rt1711h`/TCPM and the CW2217 fuel gauge
  (`power/0013`).
- Audio bring-up on the `bringup/audio` branch adds the MT6789 AFE,
  MT6366 PMIC codec, FourSemi FS1599 speaker amplifier and MT6358/MT6366
  ACCDET headset jack.  Hardware boot is verified: FS1599 is detected at
  `2-0034` (`id=0x0021 rev=0x24a1`), `mt6358-sound` and the MT6789 AFE probe
  (41 DAIs), card0 `mt6789-mt6366` registers and the ACCDET `Headset Jack`
  input device is created.  The kernel does not hardwire the AFE `DL1`/`ADDA`
  mixer switches; without the ALSA UCM2 routing profile in `tools/ucm2/`
  `Playback_1` fails with "no backend DAIs enabled".  The HiFi profile is
  ported from the hardware-validated predecessor stack and caps
  `Lineout Volume` at 8 (-200 mB) for FS1599 protection; end-to-end playback
  with it installed is still pending on this branch.  See
  [`docs/audio-bringup.md`](audio-bringup.md) and
  [`docs/audio-speaker-protection.md`](audio-speaker-protection.md).

`tools/bringup-check/bringup-check.sh` verifies the channels, thermal zones,
socinfo, eFuse cells, LED flash, input devices, LVTS zones, CPU DVFS, haptic
and battery/charger/Type-C supplies after boot.  A hardware run reports
30 passed / 0 failed / 2 skipped (only the optional `evtest` tests skip; keys
were confirmed manually).  Verified on hardware: PMIC eFuse calibration
(`2b0164060000e0c41d061c06`), all 13 LVTS zones, CPU DVFS on policy0/policy6,
CW2217 gauge, SC89601A charger and RT1711H Type-C charging, AW3641E LED
flash/torch, and `regulator-haptic` vibration via an `FF_RUMBLE` effect on
`/dev/input/event2` (`tools/bringup-check/haptic-test.py`).

Notes:

- The MT6789 DTS is built up through the subsystem series; each DTS companion
  was compiled and `dtbs_check`ed in the original bring-up and the combined
  tree is kept in `dts/`.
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
- The MT6789 LVTS series (`lvts/0001-0007`, `lvts/0008` DTS) adds the MT6789
  LVTS binding, optional per-SoC infrastructure for `LVTS_CALSCALE` setup, V5
  manual-RCK calibration, STAGE3 hardware reboot, zero-MSR retry and start
  settle delay, and a final MT6789 controller data/OF match patch, plus 13
  thermal zones. All 13 zones were hardware-verified; `dt_binding_check` and
  `dtbs_check` on a machine with dtschema are still required before upstream
  submission.

## Deferred absorption from `advan-x1-mainline`

The older `advan-x1-mainline` tree contains hardware-completeness work that
has not all been folded into this series. Safe, unambiguous fixes are
already here (clock/reset header SPDX, UFS clock-name validation, panel
binding constraints, DSI error-path/PHY/runtime-PM cleanup, mutex/DRM
probe deferral, i2c `vbus-supply` lookup, IOMMU `reg->saved` resume
tracking, SMI common init table and binding clock constraints, standard
pinctrl drive-strength scaling, DSI `irq_data` serialization, 15-bit DSI
word count and the mmsys reset bank). The remaining items are deliberately
left for follow-up because they change hardware sequencing, generic driver
structure or user-visible policy and need on-device validation first:

| Item | Reference in `advan-x1-mainline` | Why it is deferred |
| :--- | :--- | :--- |
| Full MT6789 PM-domain data | `03-soc-power/0002`, `0020`-`0022` (`mt6789-pm-domains.h`) | Adds per-domain INFRACFG AXI bus-protection chains, `ext_buck_iso`, MD active-wakeup and CONN power-on policy, plus a generic `GENPD_FLAG_NO_ATTACH_POWER_ON` change in `pmdomain/core.c`. Needs s2idle/modem/CONN testing and a generic justification for the core flag; overlaps the existing MFG bus-protection patch in `patches/pmdomain/0004`. |
| Full MT6789 SMI data | `03-soc-power/0011`, `0015`, `0019` | Adds the 21-larb `ostd` table, throttle/sleep flags, `cmd_thrt_con = 0x370256`, 2x1 sub-common init links and multi-supplier SMI driver topology. Only the display larbs and common block are modelled now; the topology change alters generic SMI runtime-PM/link behaviour and needs suspend/resume validation. |
| MT6789 mutex/MMSYS cold-restore quirks | `03-soc-power/0017` | Restores the display mutex DSI0 MOD0 bit (`need_dsi_mod`) and the MMSYS MISC/SODI_REQ_MASK/EMI_REQ_CTL state that a DISP power-domain cold reset clears. Both are vendor register-sequencing workarounds rather than upstream-idiomatic DDP configuration; validate s2idle/DPMS first. |
| TPS65132 wakeup and board bias defaults | `04-peripherals/0023`; board `lcd_bias`/`lcd_bias_pins` | The old tree added TPS65132 enable-GPIO state sync, I2C wakeup retries and board `regulator-boot-on`/output-high so regulator registration cannot fail if the bootloader left the bias disabled. This changes board/regulator power policy and needs cold-boot and suspend validation. |
| Panel exit sequence | `06-display/0015` | The old panel driver writes `0xac 0x0a 0x00` before Display Off in `icnl9922c_unprepare()`; whether the panel needs this vendor exit sequence on suspend/DPMS needs hardware confirmation. |
| Display PWM double-buffer workaround | `04-peripherals/0011` | The old tree used `mt8183_pwm_data` (`has_commit = false`, `DISP_PWM_DEBUG = 0x3`) to disable double-buffering because mainline does not attach PWM0 to DISP_MUTEX0. The rewrite uses the vendor commit path; revisit if brightness updates fail after the DISP power domain cycles. |
| MT6789 long-packet CMDQ sizing | `06-display/0005` | The old tree sets `.cmdq_long_packet_ctl = true` so `DSI_CMDQ_SIZE_SEL` selects the vendor manual long-packet size path; the rewrite leaves automatic sizing. Needs hardware testing of long panel commands before changing the driver data. |
| Dedicated MT6789 IOMMU platform data | `03-soc-power/0014` | Switches from MT8188 reuse with `mt6789-disp-iommu` to a new `M4U_MT6789` enum, `mediatek,mt6789-iommu-mm` compatible and larb remap. Both models are plausible; changing them affects binding users and DMA/IOVA behaviour, so it needs a deliberate binding decision and device testing. |
| `scp_sel` critical clock flag | `01-clk` MT6789 topckgen driver | Marks the SCP select mux `CLK_IS_CRITICAL | CLK_SET_RATE_PARENT`. `CLK_IS_CRITICAL` is a policy flag mainline is reluctant to take, and the SCP RV55 + sensorhub already probe and run without it (`patches/scp/`, `patches/sensorhub/`); not needed for the current scope. |
| Watchdog reboot-mode | `07-dts` watchdog node / MTK watchdog binding | Adds bootloader/recovery reboot-reason support through a `syscon`/`simple-mfd` compatible tuple and `reboot-mode` child. It is a feature and a binding-shape choice rather than a correctness fix; revisit if userspace needs reboot-reason reporting. |
| DSI suspend/resume refinements | `06-display/0010` and related patches | The series already carries the runtime-PM/error-path, takeover and polling fixes plus the `need_sleepout_ulps` ULPS-isolate takeover handling and the `pm_runtime_put()` in `mtk_dsi_poweroff()` (`display/0027`); what remains is cold-restore/DPMS sequencing validation on real hardware, not a code gap. |

Of these, the ones worth upstreaming — idiomatic per-SoC data that MediaTek
reviewers expect, additive and behaviour-preserving — are the MT6789 SMI
per-larb `ostd` data, the MT6789 PM-domain bus-protection / `ext_buck_iso`
data and the watchdog `reboot-mode` support.  The panel exit sequence and the
DSI suspend/resume items are not code decisions but need a hardware
confirmation pass.  The rest (mutex/MMSYS cold-restore quirks, TPS65132 bias
defaults, the PWM double-buffer workaround, long-packet CMDQ sizing, the
dedicated IOMMU platform data and `scp_sel` `CLK_IS_CRITICAL`) is vendor
register-sequencing or policy work that mainline will not accept as-is and is
deliberately out of scope.

The series ships a plain two-point `pwm-backlight` table
(`brightness-levels = <0 1023>`, `num-interpolated-steps = <254>`) rather
than the old calibrated 113-step curve; the calibration is UI policy, not a
display-pipeline property.  (The touchscreen is in the separate `touch/`
series.)

Also keep the current binding rule: do not absorb unrelated maintainer
names from the older tree into new bindings; new bindings remain authored
and maintained by the series author unless a maintainer explicitly takes
ownership.

## Config fragments

`config/*.configfrag` are merged over `arm64 defconfig` with
`scripts/kconfig/merge_config.sh`:

- `mt6789-advan-x1.configfrag` - board/SoC: clk, pinctrl, 8250 console,
  watchdog, pstore, pwrap/MT6366, SCPSYS, UFS, rootfs basics (ext4/f2fs
  including f2fs compression codecs, exFAT), USB gadget, plus build-speed
  settings (no debug info, no lockdep), plus the Mali-G57 MC2 GPU
  (Panfrost and the MT6789 MFGCFG gate clock), SPI, Chipone ICNL9922C
  touchscreen, SCP RV55 remoteproc and SCP sensorhub IIO drivers, PMIC keys,
  MT6789 keypad, AP/PMIC AUXADC, MTK efuse, MT6358 PMIC eFuse, MT6366 PMIC
  thermal, generic-adc-thermal NTC, AW3641E LED flash, MT6789 LVTS,
  `regulator-haptic`, CPU DVFS (`mediatek,cpufreq-hw`), the battery/
  charger/Type-C stack (CW2217 gauge, SC89601A charger, RT1711H TCPM) and
  the audio stack (MT6789 AFE/MT6366 codec, FS1599 amp, ACCDET).
- `mobile-perf.configfrag` - distro policy: uclamp, PSI, MGLRU, built-in
  zram/zswap (lz4/zstd backends for systemd-zram-generator), compressed
  firmware and AF_ALG crypto, LSM/hardening baseline, BBR, nftables NAT,
  desktop filesystems/compression codecs.

`build-kernel.sh` refuses to continue if a requested `=y`/`=m` symbol did not
survive `olddefconfig`.

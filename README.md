# Advan X1 Linux bootstrap (MT6789)

Mainline Linux bootstrap for the **Advan X1** (MediaTek **MT6789 / Helio G99**,
8 GiB RAM, 1080x2460 VESA-DSC panel), built as a clean LKML-style patch series
on upstream Linux, with a distro-neutral build/deploy layer.

This tree is based on mainline commit
`a79543c10b2022bbe6bc557a4c2f945f3b959e9e`
(recorded in `BASE`). Audio bring-up is not included in this tree.

This repository is the distro-facing layer:

- `patches/` - 22 self-contained MT6789 series, applied in the order listed
  in `patches/series`. Wave-1 series carry DT bindings and driver changes;
  all device-tree changes are in `arm64-dts`, which is applied last (wave 2).
  Multi-patch series have a cover letter and numbered patches; single-patch
  series use `[PATCH]` without a cover letter.
- `dts/` - the final `mt6789.dtsi` and `mt6789-advan-x1.dts` snapshot generated
  from `patches/series`, kept in the repository for review convenience.
- `config/` - kernel fragments: one scoped to the series, one for generic
  mobile tuning.
- `build/` - prepare/configure/build/pack/deploy scripts.
- `initramfs/` - minimal initramfs (static C PID 1 + BusyBox rescue) with
  opt-in debug capture (`rd.debug=all` on the kernel command line runs the
  BusyBox hooks in `initramfs/etc/init.d/debug/` at the post-modules,
  pre-switch and emergency stages; artifacts in `/run/boot-debug/` survive
  `switch_root`).
- `.github/workflows/` - cached CI (kernel build + patch checks).
- `docs/` - open work (`TODO.md`), foundation debt (`foundation-debt.md`), display status (`display-bringup.md`),
  display tests (`testing.md`), kernel/series notes (`kernel.md`) and upstream
  submission notes (`submission.md`).
- `tools/display-debug/` - rootfs-side debug tooling: the DRM commit
  sampler (records the plane formats and blend modes the compositor
  commits - evidence the initramfs hooks cannot see), the capture service
  that persists `/run/boot-debug` and mirrors it into the journal, and the
  install notes for the `DEBUG=1` kernel build (unrestricted `/dev/mem`
  for MMIO dumps).

The boot chain is Loki-U-Boot: a FIT image (`advan-x1.itb`) with the kernel,
board DTB and initramfs, plus `boot.scr`/`uEnv.txt`, is read from the boot
partition. Stock LK is chainloaded by Loki at EL3/EL2.

## Status

Boot-critical support in this series is silicon-verified:

| Block | State | Evidence |
| :--- | :--- | :--- |
| Clocks / reset | works | live register readback |
| Pinctrl / GPIO / EINT | works | 222 pins, 160 EINT lines |
| UART0 console | works | earlycon + ttyS0 |
| pwrap + MT6366 PMIC | works | chip id 0x6610, 21 always-on regulators, RTC |
| SCPSYS power domains | works | all 15 domains matched live |
| UFS 2.x | works | raw HCI readback, clocks/IRQ/VEMC verified |
| pstore/ramoops | works | console-ramoops survives reset on hardware |
| GPU (Panfrost / Mali-G57 MC2) | works | hardware-verified on the Advan X1 with the MT6789 MFGCFG gate clock |
| Display (DRM/DSI/DSC panel) | intermittent | hardware-tested: boot succeeds consistently when `bl2_ext` does not initialise the display or after a full cold display init; boot intermittently fails to initialise the display when booted after `bl2_ext` display init (see `docs/display-bringup.md`); after suspend the display consistently fails to re-init and ends up with a gray blank screen; `patches/display/` is a 30-patch series with its DT wiring in `patches/arm64-dts/`; open issues in `docs/TODO.md` |
| Touch (Chipone ICNL9922C SPI) | works | hardware-verified; SPI + touch series, firmware loaded from `chipone/icnl9922c.bin` |
| Bluetooth (CONNSYS STP/WMT) | works | hardware-verified `hci0` init, `Set Powered` and BR/EDR `Inquiry` on the Advan X1; CONNSYS/BTIF/HCI drivers in `patches/consys/` |
| Sensors (MT6789 SCP RV55 sensorhub) | deferred | hardware-verified on the removed series (accelerometer, gyroscope, magnetometer, light, proximity); code is not in this tree pending upstream cleanup |

The series passes `series-lint`, `checkpatch --strict`, `dt_binding_check`,
`dtbs_check` and the CI kernel build on the current base. Hardware testing on
the Advan X1 reports the system mostly stable. The GPU is hardware-verified
and working. The display has one remaining boot timing issue when `bl2_ext`
initialises the display, while boot without `bl2_ext` display init or after a
full cold display init always succeeds; after suspend the display
consistently fails to re-init and leaves a gray blank screen (see
`docs/display-bringup.md`). Touch is hardware-verified and working. The
SCP/sensorhub series is deferred from this tree (bootloader SCP handover
reconciliation, SiP/IIO cleanup and reserved-memory audit still pending). SCP, SPM, DPM and modem firmware is
loaded by Loki-U-Boot before the kernel starts; the kernel's SCP driver is
still being reconciled with that handoff, and the modem transport is parked
pending a documented attach path.

Small peripherals are also in the series: MT6366 PMIC keys (`mtk-pmic-keys`),
MT6789 volume-down keypad (`mt6779-keypad`), MT6789 AP and MT6366 PMIC AUXADC
(`mt6577_auxadc` and `mt6359_auxadc`), the MT6789 efuse (`nvmem_mtk-efuse`)
with socinfo, board NTC thermal zones (`generic-adc-thermal`), the MT6358/MT6366
PMIC eFuse (`nvmem-mt6358-efuse`), the MT6366 PMIC thermal sensor
(`mt6366-pmic-thermal`), the Awinic AW3641E LED flash/torch (`leds-sgm3140`),
the MT6789 LVTS controller (`mt6789-lvts`) and 13 thermal zones, CPU DVFS
(`mediatek,cpufreq-hw`), the `regulator-haptic` vibrator, and battery/charger/
USB-C PD through `cw2217`, `bq25890` (SC89601A) and `rt1711h`, plus the MT6358
VCDT/PMIC-key long-press driver fixes.
These are all hardware-verified on the Advan X1: `bringup-check.sh` reports
30 passed / 0 failed / 2 skipped (only the optional `evtest` key-press tests
skip; keys were tested manually), with live AP/PMIC/LVTS thermal zones, both
CPU DVFS policies, PMIC eFuse calibration, LED flash/torch, CW2217 gauge,
SC89601A charger, RT1711H Type-C port and USB-C charging, plus
`regulator-haptic` vibration confirmed with an `FF_RUMBLE` effect on
`/dev/input/event2`.
`tools/bringup-check/bringup-check.sh` verifies the IIO channels, thermal
zones, socinfo, eFuse cells, LED flash, input devices, LVTS zones, CPU DVFS,
haptic and power supplies after boot; `tools/bringup-check/haptic-test.py`
plays the haptic test effect.

For a stable foundation, the remaining bring-up gaps are:
- **Display suspend/resume**: consistently fails to re-init (gray screen);
  the intermittent boot failure only occurs when booted after `bl2_ext`
  display init, while non-`bl2_ext` and full cold-init boots always succeed.
- **USB data/OTG**: binding and DTS plumbing are present, but MUSB/T-PHY
  role switching and peripheral/host data are not hardware-validated/stable;
  the VBUS/session workaround was removed.
- **Watchdog**: compatible and DT node are present; timeout/reset and the
  optional `reboot-mode` support are not hardware-validated.
- **CPU idle / suspend**: deeper shared idle states are present; `pm_test=devices`
  and suspend/resume with peripherals need validation, with display resume
  currently failing.
- **Deferred/not in this tree**: SCP/sensorhub (previously hardware-verified,
  series deferred), modem (parked), camera, MMC (no SD card owned), audio.
- **Verification/cleanup still open**: per-patch `bisect-build` rerun, missing
  bus protection (`ext_buck_iso`) on some power domains, bq25890 fault
  injection, pwrap bootloader/WACS2 init path, and display/thermal/soc node
  cleanup in [`docs/TODO.md`](docs/TODO.md).

## Quick start

```sh
build/prepare-kernel.sh      # shallow fetch of BASE + apply the series
build/build-kernel.sh        # config + Image + board DTB
build/build-initramfs.sh     # initramfs.cpio.gz
build/build-boot.sh          # FIT + boot.scr + uEnv.txt
build/flash.sh /mnt/esp      # deploy to the mounted boot partition
```

`build/build-all.sh` runs the middle stages in order. The kernel uses Google's
AOSP Clang 24 (`clang-r639965`) on x86_64 hosts through `scripts/toolchain-env.sh`;
set `LLVM=0` to use `aarch64-linux-gnu-gcc` instead. See
[`docs/building.md`](docs/building.md).

## Notes

- Upstream-first: the kernel is pristine mainline plus the OSS series in
  `patches/`. No vendor BSP kernel or out-of-tree driver blobs - a subsystem
  ships only as a proper mainline driver. Bring-up firmware binaries under
  `initramfs/lib/firmware/` are local bring-up staging artifacts, not part of
  the upstream patch series; their redistribution permission and provenance
  still has to be resolved for any upstream firmware submission.
- Only silicon-verified values go into the patches; vendor BSP data is used as
  a hypothesis and confirmed by raw readback, a non-old-port dump, or live
  hardware behavior.
- `dts/mt6789.dtsi` and `dts/mt6789-advan-x1.dts` mirror the files reached by
  applying `patches/series` to the commit in `BASE` and are regenerated whenever
  the series changes.
- Repository commits are signed by the CoreShift GitHub identity; the patch
  series themselves remain authored by Diky Vinus.

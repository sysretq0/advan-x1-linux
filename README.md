# Advan X1 Linux bootstrap (MT6789)

Mainline Linux bootstrap for the **Advan X1** (MediaTek **MT6789 / Helio G99**,
8 GiB RAM, 1080x2460 VESA-DSC panel), built as a clean LKML-style patch series
on upstream Linux, with a distro-neutral build/deploy layer.

The `mainline-next` branch is based on **upstream Linux `master`** (commit
`64d0b2eb8742862beb59c400a33fafcf924f1165`, tracked by `LINUX_REF=master`); the
audio bring-up is carried here on `bringup/audio`.

This repository is the distro-facing layer:

- `patches/` - 24 self-contained MT6789 series, applied in the order listed in
  `patches/series`. Each series carries its DT bindings, driver changes and
  device-tree companion together; the `arm64-dts` series holds only the base
  SoC/board, ramoops and firmware carveouts. Every series has a cover letter
  and numbered patches.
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
- `docs/` - bring-up logs (`display-bringup.md`, `audio-bringup.md`),
  FS1599 speaker protection notes (`audio-speaker-protection.md`),
  kernel/series notes (`kernel.md`) and upstream submission notes
  (`submission.md`).
- `tools/ucm2/` and `tools/pipewire/` - ALSA UCM2 HiFi routing profile and
  optional PipeWire/WirePlumber latency drop-ins for the `mt6789-mt6366`
  sound card.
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
| Display (DRM/DSI/DSC panel) | works | boots to the Plasma Mobile desktop with correct colour; `patches/display/` is a 35-patch series (prep fixes, bindings, mmsys/mutex/GCE, DDP/DSC, DSI/PHY, ICNL9922C panel, support buses and full DT wiring); see `docs/display-bringup.md` |
| Touch (Chipone ICNL9922C SPI) | works | hardware-verified; SPI + touch series, firmware loaded from `chipone/icnl9922c.bin` |
| Sensors (MT6789 SCP RV55 sensorhub) | works | hardware-verified IIO sensors (accelerometer, gyroscope, magnetometer, light, proximity); SCP + sensorhub series works on hardware, upstream cleanup still pending |
| Audio (MT6789 AFE / MT6366 / FS1599 / ACCDET) | boots, playback pending | `bringup/audio` boot log: card0 `mt6789-mt6366`, FS1599 detected at `2-0034`, AFE 41 DAIs, `Headset Jack` input registered; DAPM playback requires the UCM2 profile in `tools/ucm2/` (without it `Playback_1` reports no backend DAIs); see `docs/audio-bringup.md` |

The SPI, touch, SCP RV55 remoteproc and SCP sensorhub series pass checkpatch,
`dt_binding_check`, `dtbs_check` and a cross compile; the whole stack applies
cleanly to upstream Linux `master`. Display, touch and the SCP RV55 sensorhub
are hardware-verified and working. The SCP/sensorhub series is not yet
upstream-ready (bootloader SCP handover reconciliation, SiP/IIO cleanup and
reserved-memory audit still pending). SCP, SPM, DPM and modem firmware is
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

Audio support (MT6789 AFE, MT6366 codec, FS1599 speaker amplifier and
MT6358/MT6366 ACCDET) is carried on this branch. Hardware boot is
verified: FS1599 is detected, `mt6358-sound` and the MT6789 AFE probe, the
`mt6789-mt6366` card registers and the ACCDET `Headset Jack` input device is
created. Playback needs the ALSA mixer routing in the UCM2 profile under
`tools/ucm2/` (the kernel does not hardwire the AFE `DL1` switches); without
it `Playback_1` fails with "no backend DAIs enabled". End-to-end playback
with the profile installed is still to be confirmed on this branch; see
`docs/audio-bringup.md` and `docs/audio-speaker-protection.md`. Still
deferred (documented, not in the series yet): camera, MMC (no SD card
owned). Remaining display suspend/resume polish and
vendor-quirk follow-ups are tracked in
[`docs/kernel.md`](docs/kernel.md#deferred-absorption-from-advan-x1-mainline).

## Quick start

```sh
build/prepare-kernel.sh      # shallow clone of master + apply the series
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
  applying `patches/series` to upstream `master` and are regenerated whenever
  the series changes.
- Repository commits are signed by the CoreShift GitHub identity; the patch
  series themselves remain authored by Diky Vinus.

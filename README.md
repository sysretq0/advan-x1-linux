# Advan X1 Linux bootstrap (MT6789)

Mainline Linux bootstrap for the **Advan X1** (MediaTek **MT6789 / Helio G99**,
8 GiB RAM, 1080x2460 VESA-DSC panel), built as a clean LKML-style patch series
on upstream Linux, with a distro-neutral build/deploy layer.

This repository is the distro-facing layer:

- `patches/` - per-subsystem MT6789 series (clk, pinctrl, pwrap, pmdomain,
  UFS, GPU, watchdog, arm64 DTS, display, SPI, touch, SCP, sensorhub),
  applied in the order listed in `patches/series`.
- `config/` - kernel fragments: one scoped to the series, one for generic
  mobile tuning.
- `build/` - prepare/configure/build/pack/deploy scripts.
- `initramfs/` - minimal initramfs (static C PID 1 + BusyBox rescue) with
  opt-in debug capture (`rd.debug=all` on the kernel command line runs the
  BusyBox hooks in `initramfs/etc/init.d/debug/` at the post-modules,
  pre-switch and emergency stages; artifacts in `/run/boot-debug/` survive
  `switch_root`).
- `.github/workflows/` - cached CI (kernel build + patch checks).
- `docs/` - bring-up log (`display-bringup.md`), kernel/series notes
  (`kernel.md`) and upstream submission notes (`submission.md`).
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
| Display (DRM/DSI/DSC panel) | works | fully working: boots to the Plasma Mobile desktop with correct colour; 61-patch display series (GCE/CMDQ, MIPI-DSI/DSC, Chipone ICNL9922C, 1024-entry gamma LUT) merged from `display-v2`; see `docs/display-bringup.md` |
| Touch (Chipone ICNL9922C SPI) | works | hardware-verified; SPI + touch series, firmware loaded from `chipone/icnl9922c.bin` |
| Sensors (MT6789 SCP RV55 sensorhub) | works | hardware-verified IIO sensors (accelerometer, gyroscope, magnetometer, light, proximity); SCP + sensorhub series works on hardware, upstream cleanup still pending |
| Bluetooth (CONNSYS STP/WMT) | works on `wip/consys` (WIP) | hardware-verified HCI init and BR/EDR discovery: `Inquiry` succeeds and returns an `Extended Inquiry Result`; `Set Powered` succeeds. Plasma Mobile's UI does not expose Bluetooth yet; test from the shell with `bluetoothctl`/`btmon`. |
| Wi-Fi (CONNSYS WFSYS) | firmware load on `wip/consys` (WIP) | `mt6789-wmac` probe hardware-verified (`hif_on=0x00030001`, `hvr/fvr=0x8a00`, `strap=0x100c0000`); firmware loader reaches all five regions and gets all three `DOWNLOAD_CONFIG` ACKs, but `WIFI_START` still times out (tx_done=12/12, `on_misc=0x4` N9_DONE only, MCU counter 139230, no RX event). `wifi/0004` fixed the PDMA `pdma_addr_ext_en` bit (`glo_cfg` now `0x54001a75`) with the same start timeout; `wifi/0005` zeros the PDA scatter second-header PQ ID and pings the ROM after the scatter before `WIFI_START` (boot pending). No wiphy or data path yet; see `docs/wifi-bringup.md` |

The SPI, touch, SCP RV55 remoteproc and SCP sensorhub series are included and
pass checkpatch, `dt_binding_check`, `dtbs_check` and a cross compile. Display,
touch and the SCP RV55 sensorhub are hardware-verified and working. The
SCP/sensorhub series is not yet upstream-ready (bootloader SCP handover
reconciliation, SiP/IIO cleanup and reserved-memory audit still pending).
SCP, SPM, DPM and modem firmware is loaded by Loki-U-Boot before the kernel
starts; the kernel's SCP driver is still being reconciled with that handoff,
and the modem transport is parked pending a documented attach path.

Still deferred (documented, not in the series yet): audio, camera, MMC (no SD
card owned), LVTS, PMIC keys. Remaining display suspend/resume polish and
vendor-quirk follow-ups are tracked in
[`docs/kernel.md`](docs/kernel.md#deferred-absorption-from-advan-x1-mainline).

## Quick start

```sh
build/prepare-kernel.sh      # shallow clone + apply the series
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
- The series is staged: each DTS change is built and schema-checked before the
  next one is added.
- Repository commits are signed by the CoreShift GitHub identity; the patch
  series themselves remain authored by Diky Vinus.

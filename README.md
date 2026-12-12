# Advan X1 Linux bootstrap (MT6789)

Mainline Linux bootstrap for the **Advan X1** (MediaTek **MT6789 / Helio G99**,
8 GiB RAM, 1080x2460 VESA-DSC panel), built as a clean LKML-style patch series
on upstream Linux, with a distro-neutral build/deploy layer.

This repository is the distro-facing layer:

- `patches/` - per-subsystem MT6789 series (clk, pinctrl, pwrap, pmdomain,
  UFS, arm64 DTS, display), applied in the order listed in `patches/series`.
- `config/` - kernel fragments: one scoped to the series, one for generic
  mobile tuning.
- `build/` - prepare/configure/build/pack/deploy scripts.
- `initramfs/` - minimal initramfs (static C PID 1 + BusyBox rescue).
- `.github/workflows/` - cached CI (kernel build + patch checks).
- `docs/` - bring-up log (`display-bringup.md`) and upstream submission
  notes (`submission.md`).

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
| Display (DRM/DSI/DSC panel) | in series, boot test pending | checkpatch, DTB/schema checks and subsystem builds clean locally; panel values matched against bootloader programming (see `docs/display-bringup.md`) |

Deferred (documented, not in the series yet): GPU, touch, audio, sensors,
modem, camera, MMC (no SD card owned), LVTS, PMIC keys.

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
  `patches/`. No vendor BSP kernel, no stock-derived or out-of-tree driver
  blobs - a subsystem ships only as a proper mainline driver.
- Only silicon-verified values go into the patches; vendor BSP data is used as
  a hypothesis and confirmed by raw readback, a non-old-port dump, or live
  hardware behavior.
- The series is staged: each DTS change is built and schema-checked before the
  next one is added.
- Nothing here is pushed anywhere; the repository is a local bootstrap.

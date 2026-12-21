# Building

Host: x86_64 Linux (WSL2 works). Everything is cross-built for aarch64.

## Host requirements

| Purpose | Packages / tools |
| :--- | :--- |
| Kernel | `bc`, `bison`, `flex`, `libssl-dev`, `libelf-dev`, `dtc`, `cpio`, `perl`, `python3`, `xz-utils`, `zstd` |
| Toolchain | Google AOSP Clang (fetched by `scripts/toolchain-env.sh`) or `aarch64-linux-gnu-gcc` |
| Initramfs | `make`, `gzip`, static aarch64 BusyBox (built automatically) |
| FIT pack | `u-boot-tools` (`mkimage`), `dosfstools` + `mtools` for `boot-space1.img` |
| Deploy | `fat`/`ext4` mount of the boot partition |

## Stages

```sh
build/prepare-kernel.sh   # KSRC=~/mt6789-work/linux, LINUX_REF=v7.4-rc6
build/build-kernel.sh     # Image + mt6789-advan-x1.dtb -> out/
build/build-initramfs.sh  # out/initramfs.cpio.gz
build/build-boot.sh       # out/uboot/{advan-x1.itb,boot.scr,uEnv.txt}
build/flash.sh /mnt/esp   # deploy
```

`build/build-all.sh` runs the kernel/initramfs/FIT stages in order.

## Environment

| Variable | Default | Meaning |
| :--- | :--- | :--- |
| `KSRC` | `~/mt6789-work/linux` | patched kernel tree |
| `LINUX_REF` | `v7.4-rc6` | upstream tag/branch; series base is pinned Linux v7.4-rc6 (`292ac9b693fa`, `BASE`) |
| `OUT` | `<repo>/out` | build output |
| `JOBS` | `nproc` | parallel make jobs |
| `LLVM` | `1` | `1` = Clang/LLVM, `0` = GCC cross |
| `CCACHE` | `0` | `1` = wrap clang with ccache |
| `CLANG_VERSION` | `r639965` | AOSP Clang revision (Clang 24.0.1) |
| `COMPRESSION` | `gzip` | FIT kernel compression |
| `BOOT_MODE` | `auto` | `auto`, `single`, `split` |
| `MAX_SIZE` | `32M` | Space 1 budget |

## Toolchain

`scripts/toolchain-env.sh` puts Google's pinned AOSP Clang first on `PATH` on
x86_64 hosts. `CLANG_VERSION=r639965` is Clang 24.0.1 from the `main-kernel`
branch of `prebuilts/clang/host/linux-x86` - the revision Google maintains.
`PRUNE_FOR_KERNEL=1` drops non-kernel assets before the CI cache is saved.
Non-x86_64 hosts fall back to the host LLVM.

## Clean build

```sh
rm -rf out ~/mt6789-work/linux
```

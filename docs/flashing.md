# Flashing / deploying

There is no fastboot step: Loki-U-Boot reads the payload from the boot
partition. `build/flash.sh` copies the packed bundle onto a partition mounted on
the host (or reachable over USB mass storage / a card reader).

## Single-space (default, payload <= 32 MiB)

```sh
build/flash.sh /mnt/esp
```

Copies `boot.scr`, `uEnv.txt` and `advan-x1.itb` to the FAT32/ext4 boot
partition. Existing files are backed up first.

## Split mode (payload > 32 MiB)

`build-boot.sh` writes `space1/` (boot.scr + uEnv.txt) and `space2/`
(advan-x1.itb) when the FIT does not fit the Space 1 budget.

```sh
build/flash.sh /mnt/esp /mnt/linux_boot
```

## Root filesystem

The boot script passes `default_bootargs` from `boot/boot.cmd.in`; set the root
device in `uEnv.txt` on the boot partition:

```
extra_bootargs=root=PARTLABEL=linux rootfstype=ext4
```

`root=UUID=...`, `root=PARTUUID=...` or a nested-GPT OS image also work (the
initramfs resolves them). Edit `uEnv.txt` without rebuilding `boot.scr`.

## Recovering

Keep the previous `advan-x1.itb`/`boot.scr` (the script backs them up under
`backup-<timestamp>/`). U-Boot's console is on UART0 and USB ACM (`ttyGS0`), so a
bad payload can be replaced from the U-Boot shell or by remounting the partition.

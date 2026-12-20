# Bring-up peripheral check

`bringup-check.sh` verifies the DT/config-only peripherals added on `main`:

- MT6789 AP AUXADC (`mt6577_auxadc`, IIO device at `11001000`)
- MT6366 PMIC AUXADC (`mt6359_auxadc`, IIO device name `MT6358`)
- MT6366 PMIC keys (`mtk-pmic-keys`: `KEY_POWER`, `KEY_VOLUMEUP`)
- MT6789 keypad (`mt6779-keypad`: `KEY_VOLUMEDOWN`)
- MT6789 efuse (`nvmem_mtk-efuse`)

## Run after booting the kernel

```sh
sudo /path/to/bringup-check.sh --log /tmp/bringup-check.txt
```

The script checks the IIO devices and reads channels, reads the efuse through
nvmem, finds both input devices (`mtk-pmic-keys` and `mt6779-keypad`), and
asks you to press the keys while `evtest --grab` captures them:

1. on `mtk-pmic-keys`: press Volume Up, then short-press Power
2. on `mt6779-keypad`: press Volume Down

Press Enter after pressing the requested keys. `evtest` grabs the input device
so the Power key press is not sent to the desktop session. Use `--no-keys` for
a non-interactive presence/read check.

A boot-time, non-interactive snapshot is also available from the initramfs
debug hooks:

```sh
# add rd.debug=all (or rd.debug=peripherals) on the kernel command line
# artifact: /run/boot-debug/post-modules.60-peripherals.sh.log
```

Volume Down is not a PMIC key on the Advan X1: the MT6366 PMIC exposes Power
and the second key is Volume Up (`KEY_VOLUMEUP`), while Volume Down comes from
the MT6789 keypad controller at `0x10010000` (mainline `mt6779-keypad`).

# Bring-up peripheral check

`bringup-check.sh` verifies the MT6789/MT6366 peripheral stack added on `main`:

- MT6789 efuse (`nvmem_mtk-efuse`) + `mtk-socinfo` (`MT6789`, `Helio G99`)
- MT6789 AP AUXADC (`mt6577_auxadc`) channels 0/1 wired to the
  `ap-ntc-thermal` and `ltepa-ntc-thermal` generic-adc-thermal zones
- MT6358/MT6366 PMIC eFuse (`nvmem-mt6358-efuse`) calibration cell
- MT6366 PMIC AUXADC (`mt6359_auxadc`) PMU/VCORE/VPROC/VGPU channels wired to
  the `mt6366-pmic-thermal` zones
- Awinic AW3641E LED flash/torch (`leds-sgm3140`, `/sys/class/leds/white:flash`)
- MT6789 LVTS thermal controller (13 zones: CPU/GPU/SOC/MD)
- CPU DVFS (`mtk-cpufreq-hw`, policy0/policy6 driver, frequency tables and
  current frequencies)
- MT6366 vibrator (`regulator-haptic` input device)
- CW2217 battery fuel gauge, SC89601A charger (`bq25890`) and RT1711H Type-C
  port/TCPM, plus the `usb-otg-vbus` regulator
- MT6366 PMIC keys (`mtk-pmic-keys`: `KEY_POWER`, `KEY_VOLUMEUP`)
- MT6789 keypad (`mt6779-keypad`: `KEY_VOLUMEDOWN`)

## Run after booting the kernel

```sh
sudo /path/to/bringup-check.sh --log /tmp/bringup-check.txt
```

The script checks the IIO devices and wired channels, reads the efuse cells
through nvmem, validates the PMIC/NTC/LVTS thermal zones and socinfo, reads
the CPU DVFS policies, checks the battery/charger/Type-C supplies, finds the
input devices (`mtk-pmic-keys`, `mt6779-keypad`, `regulator-haptic`), and asks
you to press the keys while `evtest --grab` captures them:

1. on `mtk-pmic-keys`: press Volume Up, then short-press Power
2. on `mt6779-keypad`: press Volume Down

Press Enter after pressing the requested keys. `evtest` grabs the input device
so the Power key press is not sent to the desktop session. Use `--no-keys` for
a non-interactive presence/read check, and `--led-test` to run the LED
torch-on/off (1 s) and flash-strobe (250 ms) cycle and verify the rear LED
visibly lights.

A boot-time, non-interactive snapshot is also available from the initramfs
debug hooks:

```sh
# add rd.debug=all (or rd.debug=peripherals) on the kernel command line
# artifact: /run/boot-debug/post-modules.peripherals.txt
```

Volume Down is not a PMIC key on the Advan X1: the MT6366 PMIC exposes Power
and the second key is Volume Up (`KEY_VOLUMEUP`), while Volume Down comes from
the MT6789 keypad controller at `0x10010000` (mainline `mt6779-keypad`).

# bq25890 SC89601A probe-unwind fault injection

Local debug branch `debug/bq25890-unwind`; none of these files are in
`patches/series`.

## Build

1. Build the kernel from the `rework/bq25890` patch series.
2. Apply `bq25890-fault-injection.patch` on top of the applied kernel tree:
   `git apply debug/bq25890/bq25890-fault-injection.patch`
3. Merge the debug config fragment after the board fragment and resolve:
   ```
   scripts/kconfig/merge_config.sh -m -O "$O" \
     "$O/.config" config/mt6789-advan-x1.configfrag \
     debug/bq25890/kasan-lockdep.configfrag
   make O="$O" ARCH=arm64 olddefconfig
   ```
   This overrides the board fragment's `CONFIG_LOCKDEP=n` and enables KASAN.
4. Build/flash the kernel and confirm the charger probes normally with
   `fail_unwind_step=0`.

The injection parameter is built into the driver:

```
/sys/module/bq25890_charger/parameters/fail_unwind_step
```

It can also be set on the kernel command line as
`bq25890_charger.fail_unwind_step=N`.

Find the charger i2c client (address 0x6a) and driver paths:

```
DEV=$(basename $(dirname $(grep -l '^6a' /sys/bus/i2c/devices/*/name 2>/dev/null | head -1)))
echo "$DEV"                    # e.g. 2-006a
DRV=/sys/bus/i2c/drivers/bq25890-charger
PARAM=/sys/module/bq25890_charger/parameters/fail_unwind_step
```

If no i2c device `name` file contains `6a`, use `ls /sys/bus/i2c/devices/`
and look for `*-006a`.

## Unwind cases

Run each step from an unbound state, check dmesg for KASAN/lockdep/WARNING/
use-after-free, and confirm the device is not bound afterwards.

```
echo "$DEV" > "$DRV/unbind" 2>/dev/null || true
echo N > "$PARAM"
echo "$DEV" > "$DRV/bind"
dmesg | grep -iE 'bq25890|KASAN|BUG:|WARNING:|lockdep|use-after-free|notifier|workqueue'
ls /sys/class/power_supply/ | grep bq25890 || true
```

- `N=1`: notifier registered, then simulated action-add failure. Expect the
  explicit cleanup path to unregister the notifier and cancel work; no action
  is registered afterwards.
- `N=2`: cleanup action registered, then probe failure before IRQ request.
  Expect devres to run the cleanup action; no IRQ is registered.
- `N=3`: threaded IRQ registered, then probe failure before USB notifier
  setup. Expect devres to release the IRQ before the cleanup action runs.
- `N=4`: initial work scheduled, then probe failure. Expect cleanup to cancel
  the queued work before it can run after the device object is freed.

After each failure, verify a clean retry:

```
echo 0 > "$PARAM"
echo "$DEV" > "$DRV/bind"
cat /sys/class/power_supply/bq25890-charger-*/online
cat /sys/class/power_supply/bq25890-charger-*/status
```

## Normal-path cleanup

With `fail_unwind_step=0` bound, plug/unplug USB-C (exercise the power-supply
notifier and work), then unbind/rebind the client and repeat:

```
echo "$DEV" > "$DRV/unbind"
echo "$DEV" > "$DRV/bind"
```

Check dmesg for KASAN/lockdep/WARNING/oops and confirm no `bq25890-charger-*`
power-supply entry remains after unbind.

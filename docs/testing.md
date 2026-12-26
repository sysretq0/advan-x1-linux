# Display tests

Hardware tests for the display series.  Record for every run: series commit,
image `sha256sum`, U-Boot commit, whether `bl2_ext` initialised the display,
and cold or warm boot.  Save `dmesg` after each step.

1. **Cold boot** to a stable first frame.  Use at least 20 boots before
   calling an intermittent fault fixed.
2. **Screen off/on x10** with the compositor's screen-off.  With the
   compositor stopped, use
   `echo 4 > /sys/class/graphics/fb0/blank` then
   `echo 0 > /sys/class/graphics/fb0/blank`.
3. **Idle** for 5 minutes with the screen on.
4. **Power key** blank/unblank.
5. **Forced reset** with the screen on: `sync; echo b > /proc/sysrq-trigger`.
6. **Device suspend x3** (not a real s2idle):

   ```sh
   echo devices > /sys/power/pm_test
   echo mem > /sys/power/state    # three times
   echo none > /sys/power/pm_test
   ```

   Needs the options in `config/pm-test.configfrag`; follow the instructions
   at the top of that file.

For every failure quote at least one log line.  After a crash,
`/sys/fs/pstore/console-ramoops*` holds the previous console.

# Display quirk and suspend test protocol (Phase 3)

This is a hardware test protocol only. No board is available in the build
environment, and nothing in this file has been executed or validated.
Partial board observations from the early `Q09`/`Q09,Q10`/`Q09,Q10,Q11`
images and the re-tested `quirks=all` control (display works when the
TPS65132 panel-bias regulator probes; that probe mostly fails, cause
`UNKNOWN - needs board test`) are recorded in
[`docs/display-quirk-board-results.md`](display-quirk-board-results.md).

## Images and controls

Build one image per `quirks` selection with `.github/workflows/quirk-images.yml`.
The input names the quirks to **keep/apply**; everything not selected is
reverted. The table's older image labels map as: `control` → `quirks=all`,
`Qnn` → `quirks=all-except:Qnn`, `Q-ALL` → `quirks=none`; any comma-separated
subset such as `quirks=Q09,Q10` is also supported.

| Image label | Revert patch applied on top of the series | Purpose |
| :--- | :--- | :--- |
| `control` (`none`) | none | Fully applied series; reference behavior. |
| `Q01` | `tests/quirk-reverts/Q01-ddp-head-bgclr.patch` | DDP head background-colour force. |
| `Q02` | `tests/quirk-reverts/Q02-ddp-dsc-obuf-force-commit.patch` | DDP DSC OBUF/force-commit quirks. |
| `Q03` | `tests/quirk-reverts/Q03-ddp-dither-postmask.patch` | Dither shadow bypass + postmask DRAM/relay mode. |
| `Q04` | `tests/quirk-reverts/Q04-ovl-force-relay-golden-shadow-splash.patch` | OVL relay/golden/shadow/splash-probe group. |
| `Q05` | `tests/quirk-reverts/Q05-rdma-shadow-reset-fifo-golden.patch` | RDMA shadow/reset/FIFO/golden group. |
| `Q06` | `tests/quirk-reverts/Q06-ddp-color-ccorr-gamma-aal.patch` | Colour/CCORR/gamma/AAL bypass/relay group (gamma LUT kept). |
| `Q07` | `tests/quirk-reverts/Q07-dsi-bootloader-takeover.patch` | DSI bootloader takeover. |
| `Q08` | `tests/quirk-reverts/Q08-dsi-phy-ulps-isolation.patch` | DSI/PHY ULPS isolation handover. |
| `Q09` | `tests/quirk-reverts/Q09-dsi-programming-quirks.patch` | DSI timing/FIFO/EOT/poll/shadow programming quirks. |
| `Q10` | `tests/quirk-reverts/Q10-phy-locked-pll-busywait.patch` | PHY locked-PLL handover + busy-wait delay. |
| `Q11` | `tests/quirk-reverts/Q11-iommu-saved-restore.patch` | IOMMU saved-register restore flag. |
| `Q12` | `tests/quirk-reverts/Q12-smi-skip-mask-init-table.patch` | SMI skip mask + common init restore table. |
| `Q13` | `tests/quirk-reverts/Q13-i2c-vbus-skip-dma-sync.patch` | I2C vbus probe skip + MT6789 DMA sync flag. |
| `Q14` | `tests/quirk-reverts/Q14-panel-reset-delays.patch` | Panel reset/bias delay sequence. |
| `Q-ALL` | `tests/quirk-reverts/Q-ALL-all-quirks.patch` | Every separable Q01–Q14 quirk reverted together. |

The artifact from `quirk-images.yml` is named
`advan-x1-boot-<quirk>-<series commit>`. Record the exact artifact name and
sha256sum with every result row.

## Test-image build (for the record)

The workflow runs, in effect, on a clean checkout of the series commit:

```bash
export CLANG_VERSION=r639965
export TOOLCHAIN_ROOT="$PWD/toolchain"
export KSRC="$PWD/linux"
export OUT="$PWD/out"
./build/prepare-kernel.sh                 # shallow v7.4-rc6 + patches/series
# only for Q01..Q14 or Q-ALL; skip for control:
git -C "$KSRC" apply "$PWD/tests/quirk-reverts/Q01-ddp-head-bgclr.patch"
# same build configuration as kernel.yml:
PATH="$TOOLCHAIN_ROOT/clang-$CLANG_VERSION/bin:$PATH" \
  JOBS="$(nproc)" ./build/build-kernel.sh
K="$KSRC" WORK="$KSRC" NO_O=1 JOBS="$(nproc)" ./build/build-initramfs.sh
./build/build-boot.sh
```

The `pm-test` image uses the same tree plus the opt-in fragment:

```bash
sed '/^# CONFIG_/s/^# //' config/pm-test.configfrag \
    > config/pm-test.local.configfrag
./build/build-kernel.sh
rm -f config/pm-test.local.configfrag
```

`config/pm-test.configfrag` is deliberately inactive by default; see its
header. Confirm `CONFIG_SUSPEND=y`, `CONFIG_PM_SLEEP=y`, `CONFIG_PM_DEBUG=y`
and `CONFIG_PM_SLEEP_DEBUG=y` in `out/config` before flashing a pm-test image.

## Required metadata for every image

Record before the first boot:

| Field | Value |
| :--- | :--- |
| Image / artifact | `advan-x1-boot-<quirk>-<series-commit>` |
| Series commit | `git rev-parse HEAD` in `advan-x1-linux` |
| U-Boot commit | `git rev-parse HEAD` in the Loki-U-Boot tree used to build the image |
| Bootloader display state | `handed-over` (DSI/OVL splash left running) or `off` (U-Boot stops display before ExitBootServices) |
| Bootloader SCP firmware state | loaded / not loaded / `UNKNOWN` (record what U-Boot does) |
| UART capture | serial device and log file; console settings are board-specific and are not recorded in this repo |
| Initramfs/rootfs | image or rootfs used; display session (Plasma Mobile / DRM test pattern) |
| Tester and date | |

Run both bootloader states where possible, or state which one was used.
Record failures on a cold boot before changing any test setting.

## Steps per image

Use a fresh boot/session as needed; always capture `dmesg` at the end of each
step. Set up the result directory on the board:

```bash
IMAGE="control"                     # change per image
RES="/root/display-results/$IMAGE"
mkdir -p "$RES"
DPM="/sys/class/drm/card0-DSI-1/dpms"
[ -e "$DPM" ] || DPM="$(find /sys/class/drm -name dpms | head -n 1)"
printf '%s\n' "$DPM" > "$RES/dpms-path.txt"
```

Find the power-key and touch input devices once:

```bash
PWR_EV=$(grep -l 'Power Button' /sys/class/input/event*/device/name | head -n 1 | sed 's|/device/name||')
TOUCH_EV=$(grep -l -i 'chipone\|icnl9922' /sys/class/input/event*/device/name | head -n 1 | sed 's|/device/name||')
printf 'PWR_EV=%s\nTOUCH_EV=%s\n' "$PWR_EV" "$TOUCH_EV" | tee "$RES/input-devices.txt"
```

If the names differ, inspect `cat /sys/class/input/event*/device/name` and
record the actual event paths. `evtest` is used below; install it in the test
rootfs if absent.

### S1 — cold boot to first stable frame

1. Record U-Boot commit/display state in the metadata table.
2. Capture the serial console log from power-on.
3. From power-on, observe the first stable frame (no rolling/flicker).
4. Record `cold_frame=y|n` and elapsed seconds from power-on (use a phone or
   host-side serial timestamp against `dmesg` time; state the measurement
   method).
5. Capture logs:

```bash
dmesg > "$RES/S1-dmesg.txt"
cat /sys/fs/pstore/console-ramoops* > "$RES/S1-pstore.txt" 2>/dev/null || true
```

Result is `pass` only if the frame is stable; a blank frame, takeover hang,
DSI timeout, IOMMU fault or oops is `fail`/`symptom` with the exact lines.

### S2 — DPMS off/on ×10

Keep a display client running (desktop or DRM test pattern). Then:

```bash
for i in $(seq 1 10); do
  echo "off" > "$DPM"; sleep 1
  echo "on"  > "$DPM"; sleep 1
  printf 'cycle %s dpms=%s\n' "$i" "$(cat "$DPM")" >> "$RES/S2-cycles.txt"
done
dmesg > "$RES/S2-dmesg.txt"
```

Record any blank/lockup/timeout/fault; attach the cycle log.

### S3 — 5-minute idle with screen on

Confirm the display is on and a frame is visible, then idle for 300 seconds
without input:

```bash
echo "on" > "$DPM"
start=$(date +%s)
sleep 300
end=$(date +%s)
printf 'idle_seconds=%s\n' "$((end-start))" > "$RES/S3-idle.txt"
dmesg > "$RES/S3-dmesg.txt"
```

Record whether the screen stayed on and whether any display/IOMMU/SMI/GCE
errors appeared. A blank after 5 minutes is a finding; record the timestamp.

### S4 — blank/unblank via power key

Use `evtest` to deliver/observe the power key (press and release once per
blank and once per unblank):

```bash
timeout 10 evtest --grab "$PWR_EV" | tee "$RES/S4-powerkey-evtest.txt"
# Press and release the power key once; repeat to unblank if the key toggles.
dmesg > "$RES/S4-dmesg.txt"
cat /sys/class/backlight/*/brightness > "$RES/S4-brightness.txt" 2>/dev/null || true
```

If the desktop compositor handles the key differently, record that and test
the compositor's lock/unblank path as the actual blank/unblank event. Record
whether the screen blanked and unblanked without a stuck panel or DSI error.

### S5 — blank/unblank via touch

Use the same display state and `evtest` on the touch event device; tap the
screen to wake it after it blanks:

```bash
timeout 10 evtest --grab "$TOUCH_EV" | tee "$RES/S5-touch-evtest.txt"
# Tap the panel once while blanked; observe whether it wakes and accepts touch.
dmesg > "$RES/S5-dmesg.txt"
```

Also record any touch probe/upload errors (`chipone/icnl9922c.bin` missing,
I2C/SPI errors). A failure is data even if the wake path is userspace-owned.

### S6 — `pm_test=devices` suspend/resume ×3 with display active

Use a normal (display-active) session and the pm-test kernel built with
`config/pm-test.configfrag`. Keep the console log; optionally keep console
noise during suspend:

```bash
echo devices > /sys/power/pm_test
for i in 1 2 3; do
  echo "mem" > /sys/power/state
  rc=$?
  printf 'run=%s rc=%s pm_test=%s\n' "$i" "$rc" "$(cat /sys/power/pm_test)" >> "$RES/S6-runs.txt"
  sleep 2
  dmesg > "$RES/S6-run$i-dmesg.txt"
done
echo 0 > /sys/power/pm_test
```

`pm_test=devices` aborts before processor/platform suspend; this is not a real
s2idle test. Capture `dmesg` and pstore after each run. Also capture a
pstore file if a run fails and the board reboots:

```bash
cat /sys/fs/pstore/console-ramoops* > "$RES/S6-pstore.txt" 2>/dev/null || true
```

Record which device suspend/resume callbacks ran, warnings/faults, and
whether the display came back. Expected limits: gauge (`cw2217_battery`),
touch (`chipone_icnl9922c`), panel, pwrap, PWM/backlight, mmsys/mutex and the
DDP blocks have no driver suspend callbacks in this tree (see
`docs/suspend-readiness.md`).

### S7 — capture close-out

After the six steps, copy the full serial console log and record:

```bash
sha256sum "$RES"/* > "$RES/S7-sha256sums.txt" 2>/dev/null || true
dmesg > "$RES/S7-final-dmesg.txt"
cat /sys/fs/pstore/console-ramoops* > "$RES/S7-pstore.txt" 2>/dev/null || true
```

## Recording results

Use `tests/results-template.md`. The six result columns are `image`, `step`,
`result`, `symptom`, `dmesg lines`, and `keep/drop verdict`. Put timestamps and
the exact `dmesg`/pstore lines in the last row for each step; do not summarize
a fault into "failed" without quoting at least one log line.

**Important interpretation rule:** failures in drivers without suspend
callbacks — gauge, touch, panel, pwrap, PWM, mmsys, mutex and DDP — are
**data, not regressions** (they are the open suspend work listed in
`docs/suspend-readiness.md`). Likewise, a Qxx image may fail where the quirks
are actually required; record that as evidence for keeping the quirk rather
than treating the series as broken.

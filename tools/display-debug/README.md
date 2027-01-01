# Display bring-up debug tooling

Two capture layers, because the two questions live at different times:

## 1. Initramfs hooks (`rd.debug=`) — early boot, no console needed

Add `rd.debug=all` (or a comma list like `rd.debug=drm,fb`) to the
kernel command line in the FIT/boot.scr. `/init` then runs every
`initramfs/etc/init.d/debug/*.sh` at three stages:

| stage         | when                                      | what it proves                          |
|---------------|-------------------------------------------|----------------------------------------|
| post-modules  | after kmod load, display probed           | probe order, DSI takeover, first modes |
| pre-switch    | root mounted, fbcon live on the panel     | fbcon's actual plane format + bytes     |
| emergency     | on any rescue-shell entry                | everything, when the boot died         |

Artifacts land in `/run/boot-debug/`, which survives `switch_root`
(`/run` is moved into the real root), so they are readable from the
booted system. Adding a new debug thing = dropping a new `*.sh` in
`initramfs/etc/init.d/debug/` — no C changes; see the contract in the
`run_debug_hooks()` comment in `initramfs/src/init.c`.

Shipped hooks:

- `10-drm-state.sh`  — full DRM atomic state (formats, blend modes)
- `20-kmsg.sh`       — kernel ring snapshot
- `30-fb-bytes.sh`   — raw `/dev/fb0` byte sample (channel-order truth)
- `40-mmio.sh`       — MMIO dump from `mmio.conf` (needs CONFIG_DEVMEM,
  `CONFIG_STRICT_DEVMEM=n`); **edit `mmio.conf` with verified
  addresses from your instrumented patches** — it ships empty on
  purpose
- `50-modules.sh`    — module + `/dev/dri` inventory

Kernel config needed: `CONFIG_DEBUG_FS=y` (already typical). The
`devmem` applet is in busybox defconfig.

## 2. Commit sampler — what KWin actually commits

`drm-commit-sampler.sh` snapshots `/sys/kernel/debug/dri/*/state`
whenever it changes, which is the only place the compositor's
premultiplied-ARGB/XBGR commit is observable. Runs on the real rootfs:

```sh
install -m 0755 drm-commit-sampler.sh /usr/local/sbin/
install -m 0644 display-debug-sampler.service /etc/systemd/system/
systemctl enable --now display-debug-sampler.service
```

Everything is stored persistently under `/var/lib/display-debug/<boot-id>/`
(including a copy of that boot's `/run/boot-debug`).

## 3. Capture service — journal + persistence for the initramfs artifacts

`/run/boot-debug` is tmpfs: it survives `switch_root` but not a reboot.
`boot-debug-capture.service` runs at the first opportunity on the real
rootfs and

1. copies `/run/boot-debug` to `/var/lib/display-debug/<boot-id>/initramfs/`,
2. mirrors every artifact into journald under the tag
   `boot-debug-initramfs` — retrievable with
   `journalctl -t boot-debug-initramfs` (persistent with
   `Storage=persistent` in journald.conf; the platform's `init_log()`
   lines reach the journal the same way, via `/dev/kmsg`).

Install once per rootfs:

```sh
install -m 0755 boot-debug-capture.sh /usr/local/sbin/
install -m 0644 boot-debug-capture.service /etc/systemd/system/
systemctl enable boot-debug-capture.service
```

## 4. DEBUG kernel build — unrestricted /dev/mem for MMIO hook

`40-mmio.sh` needs `CONFIG_STRICT_DEVMEM=n`. That is deliberately not in
the release fragments; build an opt-in debug kernel instead:

```sh
DEBUG=1 build/build-kernel.sh      # merges config/debug/*.configfrag
```

which adds `CONFIG_DEVMEM=y`, `CONFIG_DEBUG_FS=y`,
`CONFIG_STRICT_DEVMEM=n`, `CONFIG_IO_STRICT_DEVMEM=n`. **Never ship or
flash a debug kernel long-term** — that config lets any process
read/write arbitrary physical memory.


## Reading the results for colour-format issues

In `*.state`, per plane: `fb->format` (`XR24`/`XB24`/`AR24`/`AB24`…)
together with `pixel_blend_mode`. That pair decides which row of
`mtk_ovl_fmt_convert()` the hardware exercised — compare it with the
vendor `mediatek_v2` encoding to pick the correct CLRFMT constant.
`30-fb-bytes.sh` output gives the byte-level view of what fbcon fed
the same pipeline when it looked correct.

The final display rainbow-colour issue was a gamma LUT size bug, not a
plane-format mismatch: advertising 512 gamma entries left the upper two
12-bit banks unprogrammed. The MT6789 gamma node uses the
`mediatek,mt8195-disp-gamma` fallback, which selects the full 1024-entry LUT.
The sampler and early-boot hooks remain useful for checking plane formats
and catching future colour regressions.

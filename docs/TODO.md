# Open work

Snapshot: 2027-01-01, `main`, base `a79543c10b20`. `series-lint` passes:
22 series, 127 patches, 30 of them display. Hardware status: tested on the Advan X1; system mostly stable, GPU
and Bluetooth working.
Foundation subsystems still needing bring-up/validation: USB data/OTG, watchdog,
CPU idle/suspend (display resume is described below).
Boot succeeds consistently when `bl2_ext` does not initialise the display or
after a full cold display init; boot intermittently fails to initialise the
display when booted after `bl2_ext` display init. After suspend the display
consistently fails to re-init and ends up with a gray blank screen (owner
report).

Runtime foundation debt and per-item approaches are tracked in
[`foundation-debt.md`](foundation-debt.md).

Tags: **[tree]** checked in the patches; **[docs]** carried over from older
docs, not rechecked; **[report]** board result reported, not rerun here.

## Open display bugs

- [ ] `s2idle` resume leaves the display consistently failing to re-init with
      a gray blank screen, both with and without `bl2_ext` display init: CRTC0 vblank
      timeouts, then `mtk-smi-larb 14003000.smi:
      sleep ctrl is not ready(0x1).`, then `mediatek-disp-ovl 14005000.ovl:
      Failed to enable power domain: -22`. Parked; see
      `docs/display-bringup.md`. [report]
- [ ] Static TV: recorded as unchanged after the PHY rework. Write down the
      exact conditions that trigger it. [docs]
- [ ] `bl2_ext` init + forced reset (`sysrq-b`) can leave the display broken.
      The base has moved since this was recorded; note the retest result on
      `a79543c10b20`. Not reproduced without `bl2_ext` display init. [report]

## Before sending the display series

- [x] Fold PHY `0026`-`0028` into `0025`; the folded patch is now `0025`,
      and the applied tree is unchanged. [tree]
- [x] Fold panel `0030` into `0029`; the folded patch is now `0026`. [tree]
- [x] Fix the cover letter: I2C and PWM driver patches no longer exist. [tree]
- [x] Fix the AI disclosure in the cover letter and `submission.md`: check that
      "metadata/mechanical" also covers the code the tool wrote. [tree]
- [ ] Rerun per-patch `bisect-build` on the current series; the default ref
      is `BASE`. The full 117-patch build passes in CI (kernel workflow). [tree]
- [x] Add verified `Fixes:` tags to the prep fixes `0001`-`0005`. [tree]
- [x] Rerun `checkpatch --strict`, `dt_binding_check`, `dtbs_check` on the new
      base; the CI checks workflow passes. [docs]

## Display code debt

- [x] `0007`: confirmed `CLK_MM_DISP_26M` parent is `disp_ck` in the vendor
      driver; added the missing copyright line. [tree]
- [x] `0008`: drop the unused OVL_2L and WDMA routes from the MT6789 mmsys
      routing table. [tree]
- [x] `0011`: set `mutex_mod1_reg`. No effect expected today (IDs < 32). [tree]
- [x] `0029` (TPS65132): kept as one logical probe-wakeup fix. [tree]
- [x] `0029` (TPS65132): drop the probe `dev_info`. [tree]
- [x] More fallback compatibles: dither (`mt8183`), postmask (`mt8192`),
      DSC (`mt8195`) registers all match; use the fallbacks. [tree]
- [ ] `0005`: check whether `hw_uninit()` needs the matching change. [docs]
- [ ] `0025`: check for overlap with mainline's forced command mode and for
      unbalanced error paths. [docs]
- [ ] Long-packet CMDQ sizing: revisit only if long panel commands fail. [docs]

## Board DT (test before changing)

- [ ] Backlight table is the plain `0 1023` ramp. Cosmetic. [tree]

## Deferred: redesign

- [x] Panel: replace `ldo18-gpios` with a regulator supply. [tree]
- [ ] `0025`: split generic DSC/DSI support from MT6789 match data. [tree]
- [ ] `0026`/`0027`: separate generic multi-link SMI support from MT6789
      data. [docs]
- [ ] `0008`: check mmsys mask widths and move the SODI/EMI restore out of
      the route table. [tree]
- [x] `0029` (TPS65132): drop the unconditional probe-entry delay; poll I2C wakeup instead. [tree]
- [ ] `0021`: consider `drm_dsc_pps_payload_pack()` for the PPS words. [tree]
- [ ] Board DT: GPIO108/109 have no dedicated `output-high` pinctrl state. [tree]
- [ ] Board DT: I2C6 has no strong pull setting. [tree]
- [ ] Power management: run `pm_test=devices` with the display active; no
      result recorded. [docs]
- [ ] Power management: bus protection (and `ext_buck_iso`) is still missing
      for some power domains. [docs]
- [x] Power management: screen off/on works. [report]

## Rest of the tree

- [x] GPU (Panfrost/MFG) is hardware-verified and working. [report]
- [ ] USB data/OTG: validate MUSB/T-PHY role switching and host/peripheral
      data; only binding + DTS plumbing are present (`usb/0002` was removed). [docs]
- [ ] Watchdog: validate timeout/reset on hardware. [docs]
- [ ] Optional: watchdog `reboot-mode` support. [docs]
- [ ] CPU idle/suspend: validate deeper shared idle states and run
      `pm_test=devices` with peripherals (display resume currently fails). [docs]
- [x] pstore/ramoops: confirmed working; console-ramoops persists across reset. [report]
- [x] bq25890: drop the skip-reset quirk and keep VINDPM write failures
      non-fatal (`power/0004`/`0008`). [tree]
- [x] Drop inert per-SoC `LVTS_CALSCALE` setup; MT6789 uses the default. [tree]
- [x] Propagate MT6358 eFuse cleanup register-write errors. [tree]
- [ ] bq25890: test probe unwind/fault injection. [docs]
- [ ] Deferred with the removed scp/sensorhub series: decide who owns SCP
      handover (U-Boot or remoteproc). [docs]
- [ ] pwrap init relies on the bootloader: document it or add a WACS2 init
      path. [docs]
- [ ] Sort `soc` nodes by unit address; decide on thermal trips. [docs]
- [ ] Provenance and permission for MediaTek-copyright and vendor-derived
      files; touch driver attribution. [docs]
- [ ] Redistribution rights for the three blobs in
      `initramfs/lib/firmware/`. [tree]

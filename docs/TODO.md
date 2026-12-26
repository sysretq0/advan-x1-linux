# Open work

Snapshot: 2026-12-26, `rework/phase3-quirks`, base `a79543c10b20`.
`series-lint` passes: 22 series, 129 patches, 37 of them display.

Tags: **[tree]** checked in the patches; **[docs]** carried over from older
docs, not rechecked; **[report]** board result reported, not rerun here.

## Open display bugs

- [ ] Static TV: recorded as unchanged after the PHY rework. Write down the
      exact conditions that trigger it. [docs]
- [ ] `bl2_ext` init + forced reset (`sysrq-b`) can leave the display broken.
      The base has moved since this was recorded; note the retest result on
      `a79543c10b20`. Not reproduced without `bl2_ext` display init. [report]

## Before sending the display series

- [ ] Fold PHY `0026`-`0028` into `0025`. `0027` adds `pll_handover` and
      `0028` removes it again. [tree]
- [ ] Fold panel `0030` into `0029`. [tree]
- [ ] Fix the cover letter: I2C and PWM driver patches no longer exist. [tree]
- [ ] Fix the AI disclosure in the cover letter and `submission.md`: check that
      "metadata/mechanical" also covers the code the tool wrote. [tree]
- [ ] Build every patch on its own (`bisect-build`). Its default ref is still
      `v7.4-rc6`; change it first. [tree]
- [ ] Add verified `Fixes:` tags to the prep fixes `0001`-`0005`. [tree]
- [ ] Rerun `checkpatch --strict`, `dt_binding_check`, `dtbs_check` on the new
      base. [docs]

## Display code debt

- [ ] `0007`: `CLK_MM_DISP_26M` parent is `disp_ck`; confirm it should be
      `clk26m`. Add the missing copyright line. [tree]
- [ ] `0008`/`0009`: drop unused OVL_2L/WDMA routes, check mask widths, move
      SODI/EMI restore out of the route table. [tree]
- [ ] `0011`: set `mutex_mod1_reg`. No effect expected today (IDs < 32). [tree]
- [ ] `0031`: split generic DSC/DSI support from MT6789 match data. [tree]
- [ ] Panel: replace `ldo18-gpios` with a regulator supply. [tree]
- [ ] `0036` (TPS65132): split the fixes, drop the probe `dev_info`, revisit
      the unconditional delay. [tree]
- [ ] More fallback compatibles, if the registers match: dither (`mt8183`),
      postmask (`mt8192`), DSC (`mt8195`). [tree]
- [ ] `0005`: check whether `hw_uninit()` needs the matching change. [docs]
- [ ] `0023`: consider `drm_dsc_pps_payload_pack()` for the PPS words. [tree]
- [ ] `0032`: check for overlap with mainline's forced command mode and for
      unbalanced error paths. [docs]
- [ ] `0033`/`0034`: separate generic multi-link SMI support from MT6789
      data. [docs]
- [ ] Long-packet CMDQ sizing: revisit only if long panel commands fail. [docs]

## Board DT (test before changing)

- [ ] GPIO108/109 have no dedicated `output-high` pinctrl state. [tree]
- [ ] I2C6 has no strong pull setting. [tree]
- [ ] Backlight table is the plain `0 1023` ramp. Cosmetic. [tree]

## Power management

- [ ] Run `pm_test=devices` with the display active; no result recorded. [docs]
- [ ] Bus protection (and `ext_buck_iso`) is still missing for some power
      domains. [docs]
- [x] Screen off/on works. [report]

## Rest of the tree

- [ ] GPU (Panfrost/MFG) has no documented hardware validation. [docs]
- [ ] Optional: watchdog `reboot-mode` support. [docs]
- [ ] bq25890: justify or drop skip-reset (`power/0009`); review the VINDPM
      early return (`power/0008`); test probe unwind. [docs]
- [ ] Decide who owns SCP handover: U-Boot or remoteproc. [docs]
- [ ] pwrap init relies on the bootloader: document it or add a WACS2 init
      path. [docs]
- [ ] Sort `soc` nodes by unit address; decide on thermal trips. [docs]
- [ ] Provenance and permission for MediaTek-copyright and vendor-derived
      files; touch driver attribution. [docs]
- [ ] Redistribution rights for the three blobs in
      `initramfs/lib/firmware/`. [tree]

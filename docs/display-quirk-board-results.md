# Display quirk isolation — board results (partial)

Status: **paused, incomplete**.  These results are cold-boot observations from
the `quirk-images.yml` work on `rework/phase3-quirks`.  They are not the full
`docs/display-test-protocol.md` matrix (S1–S7); only boot-to-desktop
observation and serial dmesg were available.  No image metadata table or
artifact sha256sum was retained for these runs, and the all-applied
`quirks=all` control has not been re-recorded under the current
“input names quirks to keep/apply” semantics.

Input semantics for these runs: `quirks=<list>` keeps/applies only the named
quirk groups and reverts every other Q group from `tests/quirk-reverts/`.

## Results

| Applied quirks | Kernel build (from serial log) | Observed result |
| :--- | :--- | :--- |
| `Q09` | Not retained | Blank display.  Remaining kernel complaint was `BUG: scheduling while atomic`; the tester reported that Q09 alone was not sufficient. |
| `Q09,Q10` | `Mon Dec 21 21:42:04 UTC 2026` | Blank display.  The DSI command-mode failure and panel generic-write failure seen when Q09 is missing were absent, and `BUG: scheduling while atomic` was absent.  Serial log showed repeated display-IOMMU faults: `mtk-iommu 14016000.iommu: fault type=0x5 ... pa=0x0 master=0x5000009(larb=0 port=2) layer=0 read` (and `master=0x1000009`) over `iova=0xfea41000` through `0xfea83000`. |
| `Q09,Q10,Q11` | `Mon Dec 21 21:54:59 UTC 2026` | Blank display.  No `scheduling while atomic`, no DSI command-mode/panel write error.  IOMMU faults were reduced to a single line: `mtk-iommu 14016000.iommu: fault type=0x5 iova=0xfeaee000 pa=0x0 master=0x5000009(larb=0 port=2) layer=0 read`.  The rest of the boot emitted repeated `[CRTC:61:crtc-0] vblank wait timed out` warnings from `drm_atomic_helper_wait_for_vblanks()` during fbcon and kwin atomic commits, and `mediatek-drm ... vblank wait timed out on crtc 0` from `drm_crtc_wait_one_vblank()` / `mtk_crtc_atomic_disable()`.  `platform 11017000.i2c: deferred probe pending` and `sync_state() pending due to 1400e000.postmask / 1400f000.dither / 14012000.dsc` also remained. |

Exact test evidence retained outside the repo:

- `Q09,Q10`: serial journal with the 21:42:04 kernel build.
- `Q09,Q10,Q11`: serial journal with the 21:54:59 kernel build; includes the
  full boot through Plasma Mobile startup, vblank timeout traces, and shutdown
  vblank warning.

## What this establishes

- **Q09 is required** for the command-mode/panel initialisation path: removing
  it brings back the DSI command-mode switch failure and panel generic-data
  write failure.  Q09 alone is insufficient for display.
- **Q10 is required**: removing it brings back the `BUG: scheduling while
  atomic` stack through `usleep_range_state <- mtk_mipi_tx_pll_enable <-
  clk_core_enable` (the PHY clock-enable path under the CCF spinlock).
- **Q11 is a generic IOMMU runtime-PM correctness fix**, not a vendor
  hardware quirk.  v7.4-rc6 and current upstream `mtk_iommu_runtime_resume()`
  use `reg->wr_len_ctrl` as an initial-resume sentinel while
  `mtk_iommu_hw_init()` can leave `REG_MMU_WR_LEN_CTRL` zero on WR_THROT_EN
  SoCs.  Applying Q11 reduced the repeated failures to one, but did not by
  itself make the display work.  It should be separated as an upstreamable
  `Fixes:` patch rather than carried as a board quirk.
- **The remaining failure in the `Q09,Q10,Q11` image is a different
  symptom**, not evidence that Q09/Q10 are wrong: one display-master (OVL
  LARB0 port 2) IOMMU read fault plus no OVL frame-complete/vblank event.
  Per `docs/display-bringup.md`, the bootloader-display takeover path
  (`Q04` OVL probe halt/relay and `Q07` deterministic DSI takeover) and the
  panel power/reset timing data (`Q14`) are among the pieces absent from the
  minimal image; their necessity was not re-tested in this image.
- The minimal `Q09,Q10,Q11` result **does not show that the other Q groups
  are unnecessary**.  It only shows that keeping Q09, Q10 and Q11 is not
  sufficient for this cold-boot configuration.  Conversely, the board-verified
  full series in `docs/display-bringup.md` shows the full set is sufficient,
  not that every member is individually required.

## Open items

- Re-test the all-applied `quirks=all` control under the current applied-set
  input semantics and retain artifact name, series commit, U-Boot state and
  sha256sum with the result.
- If continuing quirk minimisation, add `Q04,Q07` to the minimal set next,
  then test `Q14` (panel timing data) or `Q05`/`Q06`/`Q08` one group at a time.
- Resolve the bootloader-takeover/IOMMU interaction rather than assuming all
  reverted vendor code must be permanently re-added; `Q04`/`Q07` are
  bootloader-dependent, and Q11 is a mainline-style driver fix.
- `Q13` is not in the minimal image and the I2C controller (`11017000.i2c`)
  remains deferred-probe pending; it is not established as related to the
  blank-display/vblank failure.
- No suspend/DPMS/idle steps (S2–S6) have been run on these images.

Decision (owner): **pause the re-adding-vendor-quirk loop and document the
current state**; the next step is root-cause work on the takeover/IOMMU/vblank
failure rather than assuming the remaining vendor quirks should simply be
restored.

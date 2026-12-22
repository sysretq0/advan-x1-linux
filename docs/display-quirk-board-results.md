# Display quirk isolation — board results (partial)

Status: **paused, incomplete**.  These results are cold-boot observations from
the `quirk-images.yml` work on `rework/phase3-quirks`.  They are not the full
`docs/display-test-protocol.md` matrix (S1–S7); only boot-to-desktop
observation, journal exports, pstore/ramoops and the display-debug state
bundle were available.  No image metadata table or artifact sha256sum was
retained for these runs.  The all-applied `quirks=all` control has now been
re-tested under the current “input names quirks to keep/apply” semantics:
display works when the TPS65132 panel-bias regulator probes, but that probe
mostly fails (see below), so the control is not yet a reliable reference.
Wall-clock timestamps in the journals are the phone RTC at boot
(`Dec 19 00:03`–`00:05`); kernel build timestamps are the reliable
identifier.

Input semantics for these runs: `quirks=<list>` keeps/applies only the named
quirk groups and reverts every other Q group from `tests/quirk-reverts/`.

## Results

| Applied quirks | Kernel build (from serial log) | Observed result |
| :--- | :--- | :--- |
| `Q09` | Not retained | Blank display.  Remaining kernel complaint was `BUG: scheduling while atomic`; the tester reported that Q09 alone was not sufficient. |
| `Q09,Q10` | `Mon Dec 21 21:42:04 UTC 2026` | Blank display.  The DSI command-mode failure and panel generic-write failure seen when Q09 is missing were absent, and `BUG: scheduling while atomic` was absent.  Serial log showed repeated display-IOMMU faults: `mtk-iommu 14016000.iommu: fault type=0x5 ... pa=0x0 master=0x5000009(larb=0 port=2) layer=0 read` (and `master=0x1000009`) over `iova=0xfea41000` through `0xfea83000`. |
| `Q09,Q10,Q11` | `Mon Dec 21 21:54:59 UTC 2026` | Blank display.  No `scheduling while atomic`, no DSI command-mode/panel write error.  IOMMU faults were reduced to a single line: `mtk-iommu 14016000.iommu: fault type=0x5 iova=0xfeaee000 pa=0x0 master=0x5000009(larb=0 port=2) layer=0 read`.  The rest of the boot emitted repeated `[CRTC:61:crtc-0] vblank wait timed out` warnings from `drm_atomic_helper_wait_for_vblanks()` during fbcon and kwin atomic commits, and `mediatek-drm ... vblank wait timed out on crtc 0` from `drm_crtc_wait_one_vblank()` / `mtk_crtc_atomic_disable()`.  `platform 11017000.i2c: deferred probe pending` and `sync_state() pending due to 1400e000.postmask / 1400f000.dither / 14012000.dsc` also remained. |
| `Q09,Q10,Q11` (journal re-export) | `Mon Dec 21 21:54:59 UTC 2026` | Same outcome, different fault count: DSI bound, 3 modes probed, fbcon and kwin commit, blank display, 10 OVL LARB0 port 2 IOMMU read faults (`iova=0xff0aa000` through `0xff0df000`, `master=0x5000009(larb=0 port=2)`) and 21 `vblank wait timed out` lines.  `11017000.i2c` deferred probe and the postmask/dither/dsc `sync_state()` pendings remained.  Whether this is the same boot as the row above or a different boot of the same build is `UNKNOWN`; the single-fault record above and this 10-fault journal do not match, so they are recorded separately. |
| `all` (control, TPS65132 probe failed) | `Mon Dec 21 20:27:52 UTC 2026` | No display at all, repeatedly.  Cmdline additionally had `clk_ignore_unused pd_ignore_unused`.  Proven failure chain, identical in every retained failed boot: `lcd_bias_outp: failed to get the current voltage: -ENXIO` then `tps65132 2-003e: regulator tps65132-outp register failed: -6`; after that only the component-match lines, never `bound 14013000.dsi` or `Initialized mediatek`, DSI deferred waiting for supplier `/soc/i2c@1101a000/regulator@3e/outn`, kwin reported `No suitable DRM devices have been found`.  Journal-proven failures at RTC `00:03:39`, `00:03:45`, `00:03:47`, `00:03:49`, `00:03:52` and `00:04:01`.  The tester reports 10 fails to 1 success overall; the 10:1 count is tester-reported, the six timestamps above are journal-proven. |
| `all` (control, TPS65132 probe succeeded) | `Mon Dec 21 20:27:52 UTC 2026` | Display works.  Same kernel build and same `clk_ignore_unused pd_ignore_unused` cmdline as the failed boots; boot at RTC `00:04:13` has no tps65132 failure, `bound 14013000.dsi`, `Initialized mediatek 1.0.0`, DSI-1 connected, preferred mode 1080x2460, kwin atomic commits through clean shutdown.  Corroborated by console-ramoops (DRM commits from 54 s to reboot at 65 s) and by display-debug state dir `baed10bd` (kwin BA24, active, 1080x2460@120). |

Exact test evidence retained outside the repo:

- `Q09,Q10`: serial journal with the 21:42:04 kernel build.
- `Q09,Q10,Q11`: serial journal with the 21:54:59 kernel build; includes the
  full boot through Plasma Mobile startup, vblank timeout traces, and shutdown
  vblank warning.
- `Q09,Q10,Q11` journal re-export (`journal.txt-Q09,Q10,Q11`), the two
  `Q=all` journals, a combined failed+working `Q=all` journal export, the
  working boot's journal tail, its console-ramoops, and the display-debug
  state bundle (161 boot-ID-named dirs, 252 `.state` files).  Note the two
  `Q=all` journal filenames are misleading: the one labelled `success` is a
  TPS65132-failed boot that only reached clean poweroff, and the one labelled
  `failed` stops mid-session-start; neither is a display success.  The actual
  working `Q=all` boot is the `00:04:13` boot in the combined export.

Display-debug state-dir attribution (dirs are named by boot ID; only dirs
with real content or a real uname can be attributed, many `.state` and
initramfs files are all-NUL, i.e. unflushed writes lost on forced poweroff):

- `c6282389`: the `Q09,Q10,Q11` journal boot (21:54:59 kernel, no
  ignore-unused flags); initramfs artifacts, no sampler `.state`.
- `172006d3`: a later boot of the same 21:54:59 kernel with
  `clk_ignore_unused pd_ignore_unused`; DSI bound in its dmesg.
- `03eb0c0f`: a TPS65132-failed `Q=all` boot (20:27:52 kernel), the
  `00:04:01` boot above.
- `baed10bd`: the working `Q=all` boot (20:27:52 kernel), one real `.state`
  with kwin committing 1080x2460@120.
- The Dec 18 dirs with real content (e.g. `61a96593`, `0b2e6ddd`,
  `238a2974`, `b64ae220`, plus `4d6d94bb`/`6542a06b` on the
  `Fri Dec 18 09:54:35 UTC` kernel) belong to the older display bring-up
  kernel, neither journal kernel.  The remaining dirs are empty or all-NUL
  and cannot be attributed.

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
- **The `quirks=all` control works when the TPS65132 probes**, on the same
  kernel build and cmdline as the failed boots, so the control failure is
  intermittent, not deterministic, and is a panel-bias regulator probe
  failure, not a display-pipeline failure: the DSI never probes because its
  bias supplier never registers.  The failure rate is high (tester-reported
  10 fails to 1 success; six journal-proven failures before the one
  journal-proven success).  Until this is resolved the control cannot be
  used as a reliable reference, and a blank result on any other image cannot
  be attributed to that image's quirk set alone.
- **The TPS65132 failure cause is `UNKNOWN - needs board test`, with a
  documented lead hypothesis.**  `-ENXIO` on the probe read means the chip
  at `0x3e` on I2C bus `1101a000` did not respond.  `docs/kernel.md:155`
  records the deferred old-tree item "TPS65132 wakeup and board bias
  defaults" (`04-peripherals/0023`; board `lcd_bias`/`lcd_bias_pins`):
  enable-GPIO state sync, I2C wakeup retries and board
  `regulator-boot-on`/output-high, so registration cannot fail if the
  bootloader left the bias disabled.  That deferred item was never folded
  into this series: the current DT has only `enable-gpios` on GPIO108/109,
  no `regulator-boot-on`, no output-high pinctrl on `lcd_bias`.  Hypothesis,
  unproven: the chip does not ACK I2C while both enable GPIOs are low, and
  registration reads the voltage register before boot-on could enable it
  (v7.4-rc6 `drivers/regulator/core.c:1499` versus `:1667-1690`; full
  trace in `tests/tps65132/README.md`).  Test candidates `T1` (DT only),
  `T2` (driver wake wait) and `T3` (T2 plus bounded retry) are in
  `tests/tps65132/`, smallest first, each `git apply --check` proven on
  the fully applied series; no hardware validation yet.  `Q13` (`dma_sync`
  plus vbus lookup skip) drops to second suspect: it is applied in
  `Q=all` and reverted in `Q09,Q10,Q11`, where the TPS65132 probed fine
  in the retained sample, but one sample neither convicts nor exonerates
  it, and `apdma_sync = 1` is in no Q group.  Bus timing and probe
  ordering are also unexcluded.  The `clk_ignore_unused pd_ignore_unused`
  cmdline flags are present in both the failed and the working `Q=all`
  boots, so they alone do not explain it.
- **Boot results are countable with `scripts/classify-boot.sh`**, which
  prints one row per boot (kernel build stamp, ignore-unused flags,
  tps65132 ok/fail, DSI bound, DRM initialized, vblank/IOMMU/
  scheduling-while-atomic counts) from a journal or ramoops export.  Run
  on the retained logs it reproduces the table above, including the
  mislabelled `Q=all` "success" journal classifying as tps65132 fail and
  the combined export splitting into one fail and one ok boot.  The only
  mismatch with earlier written records remains the `Q09,Q10,Q11` IOMMU
  fault count (10 in the journal re-export versus the single fault first
  recorded), already recorded as separate rows above.
- Userspace is not implicated: SDDM, Plasma and kwin start correctly in all
  retained boots; kwin correctly reports no DRM device when the TPS65132
  probe fails and commits when it succeeds.

## TPS65132 candidate board results (tester-reported counts)

Status: **paused, incomplete**.  Tester-reported counts only; no journals
retained for these runs, cause still unproven.

| Image | Result |
| :--- | :--- |
| `quirks=all`, `tps=T2` | 0/4 success.  TPS65132 probe failed every boot. |
| `quirks=all`, `tps=T3` | 2/5 success.  Success first seemed tied to rebooting from U-Boot first (PMIC reboot / holding power button failed), but the third U-Boot-first reboot also failed, so not always. |
| `quirks=all`, `tps=T3`, consistent reboot method | 1/4 success.  Reboot type is not the deciding variable. |
| `quirks=all-except:Q13` | 2/4 success without reboot, 3/5 success with reboot.  Successes and failures cluster in streaks of two. |

- **T2/T3 enable-GPIO wakeup did not fix the probe failure.**  The
  deferred enable-GPIO hypothesis is weakened, not killed: T1 (DT
  output-high) was not run, and no journal proves the assertion reached
  the pins.
- **`all-except:Q13` raised the success rate** to roughly 50-60%
  against the roughly 10% `Q=all` baseline (tester-reported 10 fails to
  1 success).  `dma_sync` is now the prime suspect, unproven.  `Q13`
  also contains the vbus lookup skip, so the split test (`dma_sync = 0`
  only, vbus fix kept) is the next discriminating step; not yet run.
  `apdma_sync = 1` remains in no Q group and untested.
- Tester stopped counting here; test paused incomplete.  Next, if
  resumed: split-Q13 count, then `apdma_sync = 0` alone, same reboot
  method every boot, journals retained and classified with
  `scripts/classify-boot.sh`.

## Minimal-set vblank attempts (2026-12-22 afternoon)

Status: **paused, incomplete**.  Tester-reported results plus retained
journal exports classified with `scripts/classify-boot.sh`; cause
unproven.  Journal export method that works on this rootfs:
`sudo journalctl --system --boot=<boot-id> --no-pager`.  Index form
`-b 0` returns no entries even though `--list-boots` shows boot 0, plain
`journalctl` as the unprivileged user reads only the user journal, and
the active `system.journal` file contains several boots.  The RTC is
stuck at Dec 19, so wall-clock timestamps overlap between boots; boot ID
plus kernel build stamp are the identifiers.

| Applied quirks | Kernel build | Observed result |
| :--- | :--- | :--- |
| `Q10,Q11` | `Tue Dec 22 07:51:07 UTC 2026` (boots `e5732244`, plus `journal_0_lf9o.txt`) | TPS65132 ok, DSI bound, DRM initialized, 22-23 vblank timeouts, 1 IOMMU fault, and the panel error `[drm] Wait DSI IRQ(0x00000008) Timeout` followed by `panel-chipone-icnl9922c 14013000.dsi.0: sending generic data f0 99 22 0c failed: -62`. |
| `Q09,Q10,Q11,Q05` | `Tue Dec 22 08:39:47 UTC 2026` (`journal_0_84vr.txt`) | TPS65132 ok, DSI bound, 21 vblank timeouts, 10 IOMMU faults, no display.  Q05 does not fix vblank. |
| `Q04,Q07,Q09,Q10,Q11` | Not retained | Tester-reported tried, no display.  No journal retained. |
| `Q01,Q09,Q10,Q11` | `Tue Dec 22 09:44:50 UTC 2026` | Boot `d423920b`: 0 vblank timeouts, 0 IOMMU faults, black screen.  Boot `2546c473`: 53 vblank timeouts, 1 IOMMU fault.  Boot `65c6a34b`: vblank timeouts, tester-reported.  Q01 does not fix vblank; 1 clean boot in 3 is a fluke. |
| `Q09,Q10,Q11,Q12` | Not retained | Boot `1fa7a7b4`: no vblank timeouts, tester-reported, black screen.  Boot `5a107190`: vblank timeouts, tester-reported.  Q12 does not fix vblank. |

What this establishes, and what it does not:

- **The Q09-missing panel error is a mode-switch failure, proven from
  the log.**  `0x8` is `VM_DONE`, not `CMD_DONE`: the bootloader left
  DSI in video mode, `mtk_dsi_host_transfer()` tries to switch to
  command mode, waits for the VM_DONE IRQ, it never arrives, and the
  transfer returns `-ETIME` (-62) before the panel command is sent.
  Two Q09 sub-hunks each plausibly fix it and are redundant for the
  first command: hunk 6 (switch polls `!DSI_BUSY` instead of waiting
  VM_DONE) and hunk 8 (poweron `mtk_dsi_set_cmd_mode()` after reset,
  so no switch is needed).  Existing boots cannot separate them.
  Hunk 9 (host send poll) is not implicated in this error; its failure
  signature would be a `Wait DSI IRQ(0x00000002)` timeout.  Hunks 1-5
  and 7 (PHY timing, FIFO wait, `MM_RST_SEL`, EOT, `WMEM_CONTI`,
  shadow) cannot explain this log line.  The predecessor tree had
  essentially all of Q09 in vendor-shaped form, several hunks framed as
  cold-start/suspend register restoration rather than first-boot
  requirements; that context was lost in the rewrite.  One discrepancy
  was resolved 2026-12-22: old tree `MM_RST_SEL` is `BIT(9)`, the new
  series had `BIT(10)`; `BIT(9)` is the stock bit (see below).
- **No single added group fixes vblank.**  Q05, Q04+Q07, Q01 and Q12
  each failed to fix it in counted or tester-reported boots.  Q01 and
  Q12 each produced one clean-vblank boot followed by vblank timeouts
  on the same image; the clean boots still had a black screen, so
  frame-complete and panel actually lit are separate layers (backlight
  brightness and panel init taking effect were not checked on those
  boots).
- **Pattern:** vblank success is intermittent at a low rate on every
  minimal combination tried, regardless of which group is added.  The
  deciding factor is likely boot timing or state, not a quirk group;
  DISP power-domain collapse timing before first commit is a candidate,
  unproven.  Old-tree notes naming shadow-bypass and OVL relay as
  vblank causes were written for s2idle resume against the pre-rework
  driver structure and do not automatically hold after the display
  rework; Q04 relay already failed to fix it here.
- **Q11, restated:** it fixes a generic IOMMU runtime-resume sentinel
  bug.  Upstream uses `reg->wr_len_ctrl` to mean "nothing saved", but
  it can be zero after a real suspend, so resume skips restoring
  `PT_BASE_ADDR`, control and interrupt registers and display DMA
  faults.  Q11 replaces the sentinel with an explicit saved flag.  It
  reduces IOMMU faults; it does not fix vblank or TPS65132.
- **Bootloader note:** a quiesced display handover (DSI idle, OVL
  halted, panel asleep) would remove the takeover quirks (Q07, Q09
  hunk 8, Q10 locked-PLL trust, Q04 OVL halt).  Kernel mode-switch
  robustness is still needed regardless (other bootloaders, kexec,
  suspend/resume), and vblank is not proven to be bootloader state.
- **Next step is instrumentation, not more group additions:** log DISP
  power-domain state and OVL register state at first commit on a
  failing boot versus a clean boot and diff them.  Remaining untested
  single additions if group testing resumes: Q02, Q03, Q06, Q08, Q14.

## MM_RST_SEL BIT(9) fix (2026-12-22)

`MM_RST_SEL` in `patches/display/0029` changed `BIT(10)` -> `BIT(9)`,
and the false in-code rationale ("the vendor driver programs the same
bit") replaced.  The Q09 and Q-ALL reverse patches contain only the
use site and its comment, not the define, so their comment context was
updated to match; `git apply --check` of Q09 against a post-fix
`mtk_dsi.c` passes.  `apply_quirks.py` restores `mtk_dsi_enable()`
from base and needs no change.

Evidence:

- `DEBUG_SEL=0x200` at bootloader handoff (`docs/display-bringup.md`
  line 305, instrumented boot 2026-12-11) and `DEBUG_SEL=0x600` on a
  working boot (line 421).  The code only adds its bit, so `0x600` is
  the bootloader's `0x200` (`BIT(9)`) plus our `0x400` (`BIT(10)`).
- Vendor evidence from `ABPrepTool_AdvanX1_20250701.zip`: LK
  (`lk.img`, contains `ddp_dsi.c` and DSI base `0x14013000`) and the
  vendor kernel driver (`mediatek-drm.ko` in `vendor_boot.img`) never
  touch offset `0x170`.  Nobody in stock software programs this
  register.
- The predecessor tree's `BIT(9)` came from a live stock Android
  readback.  `BIT(10)` was introduced in commit `9fc2020` with a
  vendor rationale that does not hold.

Corrected claim: "`0x200` is the hardware reset default" and "it
resets to 0 after DISP power collapse" cannot both be true.  Two
mutually exclusive readings remain:

- If the register resets to 0 on DISP power-domain collapse, a
  collapse leaves only our wrong `BIT(10)` (`0x400`) after enable.
  That could explain the intermittent vblank results.
- If `0x200` is the hardware reset default, `BIT(9)` is never lost,
  and this fix is a correct cleanup but probably not the cure.

Discriminating readback: read `0x14013170` on a failing boot (before
the fix, or with the fix reverted).  `0x400` supports the lost-bit
theory; `0x600` rules it out.

Testing approach after this fix:

1. Boot `Q09,Q10,Q11` plus the fix, 3 counted boots.  If there is a
   picture, the rest may not be needed.
2. If not, start from `all-except:Q13` plus the fix, confirm it
   works, and remove groups.  Adding one group at a time cannot find
   two missing pieces that are needed together; removing from a
   working image can.
3. Remove half at a time to save boots.  Because results are random,
   require 2-3 failures before calling a half needed.

## Evening results (2026-12-22)

Status: **paused, incomplete**.  Journal exports classified with
`scripts/classify-boot.sh`; cause unproven.  Both steps of the testing
approach above were run.

| Applied quirks | Kernel build | Observed result |
| :--- | :--- | :--- |
| `Q09,Q10,Q11` plus `BIT(9)` fix | `Tue Dec 22 10:42:26 UTC 2026` | Boot `d611fe56`: 0 vblank timeouts.  Boot `de84872f`: TPS65132 ok, DSI bound, 31 vblank timeouts, 0 IOMMU faults, blank.  The `BIT(9)` fix is a correct cleanup, not the cure; this supports the "`0x200` is the hardware reset default" reading over the lost-bit theory.  The clean boot was another fluke at the same low intermittent rate. |
| `all-except:Q13` plus `BIT(9)` fix | `Tue Dec 22 11:05:02 UTC 2026` | Six attempts.  Boot `44b8c4b6`: TPS65132 ok, 6 vblank timeouts.  Boot `632bac7b`: TPS65132 ok, 3 vblank timeouts.  Boot `7d59a6d4`: TPS65132 ok, 0 vblank timeouts, picture.  Boot `62a388de`: TPS65132 ok, 3 vblank timeouts.  Boot `3b75c44e`: TPS65132 probe failed, no DSI.  Boot `8bb7e8bf`: TPS65132 ok, 2 vblank timeouts.  Success 1 of 6 attempts; failures split between TPS65132 probe failure and vblank stall. |

What this establishes, and what it does not:

- **Both failures are intermittent and independent.**  On the same
  `all-except:Q13` plus fix image, one boot gave a picture, four
  TPS65132-ok boots stalled on vblank, and one boot failed the
  TPS65132 probe.  Neither failure predicts the other.
- **The earlier `all-except:Q13` rate was misattributed.**  The 3/5
  success count above was read as a TPS65132 rate improvement
  (roughly 50-60% against the roughly 10% `Q=all` baseline).  These
  classified boots show part of the failure share is vblank stall on
  TPS65132-ok boots, so the TPS65132-only improvement is smaller
  than recorded, by an amount the retained counts cannot separate.
  `dma_sync` remains prime suspect for the probe failure, unproven.
- **No combination tested is reliably working**, the full image
  included once TPS65132 failures are set aside.  The vblank stall
  is intermittent everywhere, at a rate that varies by image and by
  streak.  Group bisecting with 2-3 boots per step cannot work
  against an intermittent failure: a clean boot does not clear a
  removal and a stalled boot does not convict it.  Stop
  adding/removing groups.
- **Next step is instrumentation or journal diffing, not more
  boots.**  Either dump OVL/RDMA/DSC/DSI register state and DISP
  power-domain state at first commit on a clean boot versus a
  stalled boot and diff them, or diff journal timing/ordering
  between the success boot `7d59a6d4` and the vblank-failure boots
  on the same image.  The register dump is a code change and needs
  owner go-ahead before it is written.

## Open items

- Root-cause the intermittent TPS65132 probe failure before further quirk
  minimisation.  Next discriminating tests, one variable at a time, all
  quirks applied: flash `tps=T1`, then `tps=T2`, then `tps=T3` only if
  `T2` still fails intermittently (CI input on `quirk-images.yml`;
  candidates and interpretation in `tests/tps65132/README.md`).  Count at
  least 20 cold boots per candidate with `scripts/classify-boot.sh`,
  same cmdline every boot, and record artifact name, series commit,
  inputs, U-Boot state and sha256sum with each run; CI now puts series
  commit, inputs and boot-image sha256sums in `quirk-info.txt`, but none
  were retained for the runs above.  Only if all three candidates still
  fail near the control rate does `all-except:Q13` become the next test,
  and that exonerates `dma_sync` only, not `apdma_sync`.
- `Q04,Q07`, `Q05`, `Q01` and `Q12` additions to the minimal set were
  tried 2026-12-22 and did not fix vblank (see above).  The `BIT(9)`
  fix and `all-except:Q13` plus fix were also tried 2026-12-22
  evening; neither is reliably working (see above).  Group
  adding/removing is stopped: it cannot discriminate against an
  intermittent failure at 2-3 boots per step.  Instrumentation
  diffing clean versus stalled boots, or journal timing diff of
  success boot `7d59a6d4` versus the same-image failures, comes
  first; the register dump needs owner go-ahead as a code change.
- Resolve the bootloader-takeover/IOMMU interaction rather than assuming all
  reverted vendor code must be permanently re-added; `Q04`/`Q07` are
  bootloader-dependent, and Q11 is a mainline-style driver fix.
- `Q13` is not in the minimal image and the I2C controller (`11017000.i2c`)
  remains deferred-probe pending; it is not established as related to the
  blank-display/vblank failure.  Separately, `Q13` is the second suspect
  for the TPS65132 probe failure on the `Q=all` control (different bus,
  `1101a000`), behind the deferred enable-GPIO wakeup item above.
- No suspend/DPMS/idle steps (S2–S6) have been run on these images.

Decision (owner): **pause the re-adding-vendor-quirk loop and document the
current state**; the next step is root-cause work on the takeover/IOMMU/vblank
failure rather than assuming the remaining vendor quirks should simply be
restored.  As of 2026-12-22 evening this extends to group bisecting in
both directions: no tested combination is reliably working, both the
TPS65132 probe failure and the vblank stall are intermittent and
independent, and further boots without instrumentation only re-measure
the fluke rate.

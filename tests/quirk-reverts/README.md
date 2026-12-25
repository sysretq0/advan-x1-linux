# Display quirk revert patches

> **Historical (pre-port):** these reverse patches target the pre-port
> 34-patch display series.  After the `mt6789-linux-v2` port the removed
> quirks are deleted from `patches/`, the remaining ones are part of the
> regular driver patches, and the old patch numbers and hunks no longer
> exist.  The files are kept as experiment evidence and do not apply to
> the ported series; `quirk-images.yml` must be regenerated before use.
> See [`../../docs/display-v2-port.md`](../../docs/display-v2-port.md).

Each `Qnn-*.patch` is a **reverse patch** that applies on top of the fully
applied `patches/series` tree (`git apply --check` proven against the pinned
v7.4-rc6 base plus the complete series). `Q-ALL-all-quirks.patch` reverts all
separable Q01–Q14 changes together. The "no revert" control is the unmodified
applied series; no patch is needed for it.

These files are test inputs only. They do not modify `patches/` or
`patches/series` and are not proposed upstream changes.

## CI convention: choose quirks to APPLY

`quirk-images.yml` now takes the `quirks` input as the set of quirks to
**keep/apply**, not the set to revert. Everything not selected is reverted.

| `quirks` input | Result |
| :--- | :--- |
| `all` (default) | control: all Q01–Q14 quirks applied, nothing reverted |
| `none` | all Q01–Q14 reverted (same tree as `Q-ALL-all-quirks.patch`) |
| `Q09` | only Q09 kept; all other quirks reverted |
| `Q09,Q10` | Q09 and Q10 kept; all others reverted |
| `all-except:Q09` or `all-except:Q09,Q10` | everything kept except the listed quirks (revert-target equivalent) |

The workflow runs `tests/quirk-reverts/apply_quirks.py "$KSRC" --apply
"$QUIRKS"` after `prepare-kernel.sh`. The script applies the exact source
edits for the selected set by reverting all unselected quirks, which handles
overlapping hunks in `mtk_dsi.c` that make stacked individual patches
conflict. Artifact names are `advan-x1-boot-apply-<set>-<series commit>`.
The per-quirk `Qnn-*.patch` files remain as reference/individual-revert
artifacts and their `git apply --check` proof is below.

| Patch | Quirk group (see `docs/display-quirks.md`) | Files touched |
| :--- | :--- | :--- |
| `Q01-ddp-head-bgclr.patch` | Q01 | `mtk_crtc.c` |
| `Q02-ddp-dsc-obuf-force-commit.patch` | Q02 | `mtk_ddp_comp.c` |
| `Q03-ddp-dither-postmask.patch` | Q03 | `mtk_ddp_comp.c` |
| `Q04-ovl-force-relay-golden-shadow-splash.patch` | Q04 | `mtk_disp_ovl.c` |
| `Q05-rdma-shadow-reset-fifo-golden.patch` | Q05 | `mtk_disp_rdma.c` |
| `Q06-ddp-color-ccorr-gamma-aal.patch` | Q06 | `mtk_disp_{color,ccorr,gamma,aal}.c` |
| `Q07-dsi-bootloader-takeover.patch` | Q07 | `mtk_dsi.c` |
| `Q08-dsi-phy-ulps-isolation.patch` | Q08 | `mtk_dsi.c` |
| `Q09-dsi-programming-quirks.patch` | Q09 | `mtk_dsi.c` |
| `Q10-phy-locked-pll-busywait.patch` | Q10 | `phy-mtk-mipi-dsi-mt6789.c` |
| `Q11-iommu-saved-restore.patch` | Q11 | `mtk_iommu.c` |
| `Q12-smi-skip-mask-init-table.patch` | Q12 | `mtk-smi.c` |
| `Q13-i2c-vbus-skip-dma-sync.patch` | Q13 | `i2c-mt65xx.c` |
| `Q14-panel-reset-delays.patch` | Q14 | `panel-chipone-icnl9922c.c` |
| `Q-ALL-all-quirks.patch` | all separable Q01–Q14 | same 14 files, combined |

## Grouping

The Phase 3 cap is 16 test images (14 Q patches, `Q-ALL`, and the control).
Related hunks in the same component or behind one match-data flag are grouped;
`docs/display-quirks.md` lists the included sub-hunks, evidence, bootloader
links, power-transition classification and mainline comparison for every
group. The reverse patches only change quirk behavior/matches; they do not
change the applied series' optional gamma 1024-LUT fix or unrelated feature
code.

## Application proof

Against a clean tree prepared from v7.4-rc6 plus `patches/series`:

```bash
for p in tests/quirk-reverts/Q*.patch; do
  git -C "$KSRC" apply --check "$p"
done
```

All 15 files (14 Q groups + Q-ALL) were checked this way in Phase 3.

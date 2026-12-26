# Display quirk revert patches

Each patch is a reverse patch against the tree produced by applying the
current branch's `patches/series` on top of the commit in `BASE`
(`a79543c10b2022bbe6bc557a4c2f945f3b959e9e`). They are test inputs only: they
do not modify `patches/` or `patches/series` and are not proposed upstream
changes.

The `quirk-images` workflow has one `revert_qNN` boolean input per group below.
Selecting one applies its reverse patch to the prepared kernel tree; the build
fails if a selected patch is missing or does not apply. The selected toggles
are also placed in `LOCALVERSION` (`-q01q11` for Q01+Q11, or `-ctl`
when none are selected) so `uname -r` identifies the image.

| Toggle | Patch | Quirk group remaining on this branch | Files touched |
| :--- | :--- | :--- | :--- |
| `revert_q01` | `Q01-ddp-head-bgclr.patch` | Q01: force internal background-colour input on the head DDP component | `mtk_crtc.c` |
| `revert_q09` | `Q09-dsi-programming-quirks.patch` | Q09 subset: program command mode after engine reset and clear `DSI_INTSTA` before command start | `mtk_dsi.c` |
| `revert_q10` | *(none)* | Q10 is not present on this branch: the bootloader PLL handover was dropped and PLL programming moved to sleepable clock prepare/unprepare callbacks | `phy-mtk-mipi-dsi-mt6789.c` |
| `revert_q11` | `Q11-iommu-saved-restore.patch` | Q11: explicit IOMMU saved-state flag instead of keying on `wr_len_ctrl` | `mtk_iommu.c` |
| `revert_q12` | `Q12-smi-init-table.patch` | Q12 subset: restore the MT6789 SMI sub-common init table on runtime resume (the old skip-mask hunk is gone) | `mtk-smi.c` |
| `revert_q13` | `Q13-i2c-vbus-probe.patch` | Q13 subset: only look up `vbus-supply` when the I2C controller node itself has it (MT6789 `dma_sync` override is gone) | `i2c-mt65xx.c` |
| `revert_q14` | `Q14-panel-reset-delays.patch` | Q14: panel reset and regulator timing delays | `panel-chipone-icnl9922c.c` |

Q02-Q08 are not present on this branch: the reworked display series dropped
their hunk-level quirks (OVL/RDMA/color/CCORR/gamma/AAL quirks, DSI takeover,
ULPS isolation and the remaining vendor D-PHY programming flags). They have no
revert patches or toggles. Selecting `revert_q10` fails the workflow because no
patch exists.

Only Q01, Q10, Q11 and Q14 had previously been proved necessary in board tests;
that history refers to the pre-rework series and is not a hardware validation
claim for this branch.

## Application proof

Against a clean tree prepared from `BASE` plus `patches/series`:

```bash
for p in tests/quirk-reverts/Q*.patch; do
  git -C "$KSRC" apply --check "$PWD/$p"
done
```

All six patches were checked both individually and together on this tree.

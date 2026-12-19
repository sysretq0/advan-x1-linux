# CONNSYS Bluetooth bring-up findings (2026-12-19)

Status: not working yet.  This documents what was verified on hardware
and in the vendor MP01 reference so the next session does not repeat the
dead ends.

## Verified on hardware

- `dmesg-3` (build 14:51 UTC): CONNSYS power-on, chip-ID/version checks
  and ROM patch loading work:
  - MCU 197960 B at EMI+0x0
  - BT 687612 B at EMI+0x170000
  - Wi-Fi 241372 B at EMI+0x2a0000
  - hw/sw version 0x008a, A-die 0x6631.
- `dmesg-4`/`dmesg-5` (builds 15:15 and 15:43 UTC, STP path):
  - STP/WMT initialization over BTIF completed.
  - On `dmesg-5`, `hci0` was registered by `hci_mtk_stp`.
  - HCI init then failed: HCI command `0x100d` (read local supported
    codecs V2) returned `-95`/unexpected event, followed by repeated
    `0x0c52` (write EIR) tx timeouts, STP TX window full (`STP send
    failed ... -110`), and repeated `STP sequence mismatch: got 3,
    expected 4`.
  - A later kernel oops in `unix_stream_read_generic` and a soft lockup
    also appeared in that log; causality is not established.
- `dmesg-6` (build 16:22 UTC, raw BTIF path):
  - `hci_mtk_btif: registered hci0 over CONNSYS BTIF` succeeded.
  - `WMT BT function on timed out`, no vendor event `0xe4`; nothing
    reached HCI init.

## Vendor reference facts (MP01)

- MT6789 is a **connac1x** BT platform in the MP01 product makefiles
  (`bluetooth_product_package-kernel.mk` lists mt6855/mt6789 for
  `bt_drv_connac1x.ko`).  The connac1x BT path uses the WMT/STP stack:
  `connectivity/bt/mt66xx/wmt/stp_chrdev_bt.c` sends HCI H4 data through
  `mtk_wcn_stp_send_data(..., BT_TASK_INDX)` and power control through
  `mtk_wcn_wmt_func_on(WMTDRV_TYPE_BT)`.
- The raw-BTIF + WMT-over-HCI path (`0xfc6f` command, `0xe4` event) is
  the **connac20** BTIF driver (`connectivity/bt/mt66xx/btif/`, selected
  for platform 6879/6885/etc.), not the MT6789/connac1x path.  That
  explains the raw-BTIF timeout in `dmesg-6`.
- Vendor BTIF PIO writes use `btif_reg_sync_writeb()` = `writeb()`
  followed by `mb()` for every byte (`btif_plat.c`/`plat_common.h`).
  Our `mtk-btif.c` PIO loop wrote consecutive bytes without the barrier,
  which can truncate/corrupt larger STP frames such as HCI `0x0c52`.
- Vendor STP full mode implements TX reliability that our port omitted:
  - keeps per-`txseq` TX slots until ACKed,
  - validates/advances `rxack` only within the outstanding window,
  - on timeout (180 ms) sends four `0x7f` resync bytes and retransmits
    unacknowledged frames in order, refreshing their ACK field/checksum,
  - retry limit is 10.
  Vendor also rejects packets whose CRC is bad and ACKs/NAKs duplicates
  from the last accepted `txack`.

## Current repository state

- Branch `wip/consys` at `ab14db9` contains the **raw BTIF** attempt
  (`consys/0007` exposes raw BTIF; `consys/0008` is
  `hci_mtk_btif.c`, config `CONFIG_BT_HCI_MTK_BTIF`).  This path timed
  out in `dmesg-6` and is the wrong transport for MT6789/connac1x.
- The pre-raw STP implementation is in reflog/previous commit `906d472`
  (patches `consys/0007` STP/WMT init, `0008` STP API, `0009`
  `hci_mtk_stp.c`, config `CONFIG_BT_HCI_MTK_STP=y`).
- Scratch work under `/opt/data/cache/scratch/seriesbase` and
  `/tmp/stpfix` contains an uncommitted STP-restored attempt adding the
  BTIF write barrier and STP TX retransmission, but checkpatch still had
  warnings (memory-barrier comment, spelling, MAINTAINERS header file
  entry) and the patches were **not** copied back to the repo or tested
  on hardware.

## Recommended next step

Restore the STP/connac1x series (from `906d472`), fold in the two
missing vendor behaviours (BTIF `writeb` + `mb()` and STP TX slot
retransmission with `0x7f` resync), then rebuild/boot and capture a new
log before further changes.  Do not use the raw BTIF `hci_mtk_btif`
path on MT6789.

# MT6789 CONNSYS / Bluetooth bring-up session record (2026-12-19)

> **Historical record:** the `wip/consys` branch no longer exists; the
> series was later landed on the current tree as `patches/consys/` (0001-0007),
> `patches/watchdog/0002`, `patches/pmdomain/0007` and
> `patches/arm64-dts/0029`. Branch names and old patch numbers below are
> kept only as bring-up history.

This is the full session record: every attempt, its result, and the
artifacts left behind.  It supersedes the shorter findings note that
only covered the late MP01/raw-BTIF pivot.

Status after the follow-up hardware boots: **Bluetooth works at the
HCI/transport level**.  `hci0` init completes, `Set Powered` succeeds,
and BR/EDR `Inquiry` returns `Extended Inquiry Result` /
`MGMT Device Found` (`dmesg-10`).  Plasma Mobile's UI does not show a
Bluetooth toggle/page (UI/BlueZ integration issue, not the kernel
path); test from the shell with `bluetoothctl`/`btmon`.  Wi-Fi runtime
bring-up has not started yet; the next phase is the Wi-Fi host path
(mt76/connac2 or new cfg80211 driver), with firmware staging prepared.

## Starting point and constraints

- Repository: `/opt/data/advan-x1/advan-x1-linux` (GitHub
  `sysretq0/advan-x1-linux`), branch `wip/consys`; `main` untouched.
- Upstream-style patch series under `patches/` with `patches/series`;
  author/committer `Diky Vinus <dikyvinus@gmail.com>`, author date
  `Sat, 19 Dec 2026 05:39:27 +0000`.
- Hardware is tested only when the user asks and flashes the build;
  build/debug output comes from the user's boot logs
  (`dmesg-*`, `console-ramoops-*`).
- Target: mainline MT6789 (Advan X1) with CONNSYS core in the kernel,
  SCP/SPM/DPM/modem firmware still loaded by Loki-U-Boot, kernel-side
  modem/CCCI stack parked.

## Chronological attempts

### 1. Modem/CCCI gate investigation (pre-CONNSYS; parked)

- Extracted the CCCI gate bundle and established that Loki-U-Boot loads
  SCP/SPM/DPM/modem firmware; the kernel does not need to load them.
- Kernel `modem`/`ccci` patch directories were parked on branch
  `wip/modem-ccci`, not part of `wip/consys`.
- Observed earlier gate failure: `HS1 timeout (30000 ms)!`,
  `10209000.ccif state=failed hs1_done=0 hs2_done=0`; this path was
  intentionally left alone after parking.

### 2. CONNSYS DT, bindings, watchdog and power-domain policy

Created the first CONNSYS patch layers and validated them with
`checkpatch --strict --no-tree`, `git apply` against clean v7.4-rc6 and
clang module compiles:

- `patches/arm64-dts/0014-...`: reserved-memory carveouts (SPM
  0x77ff0000/0x10000, modem regions `md_c_smem`, `md_nc_smem`,
  `md1_rom`, `md1_drdi`, `md1_dsp`).
- `patches/arm64-dts/0015-...`: CONNSYS EMI (`consys_emi_mem` 5 MiB at
  0x7f000000) and Wi-Fi DMA pool (`wifi_dma_mem` 6 MiB at 0xbf000000,
  `shared-dma-pool`).
- `patches/consys/0001-...`: new bindings
  `mediatek,mt6789-consys.yaml`, `mediatek,mt6789-btif.yaml`, new
  `include/dt-bindings/reset/mediatek,mt6789-wdt.h`
  (`MT6789_TOPRGU_CONNSYS_SW_RST 12`), `mediatek,mt6789-wmac` added to
  `mediatek,mt76.yaml`, MAINTAINERS entries.
- `patches/consys/0002-...`: `mtk_wdt.c` MT6789 TOPRGU data and
  `mediatek,mt6789-wdt` compatible (32 software resets; bit 12 CONNSYS).
- `patches/pmdomain/0006-...`: CONN power sequencing with
  `GENPD_FLAG_NO_ATTACH_POWER_ON` (`1U << 12`), MT6789 CONN bus-protect
  entries and `MTK_SCPD_KEEP_DEFAULT_OFF | ACTIVE_WAKEUP |
  NO_ATTACH_POWER_ON`.
- `patches/consys/0003-...`: MT6789 DT nodes (consys, wifi, btif),
  MT6366 `vcn18`/`vcn28`/`vcn33` regulator labels and board supplies,
  `memory-region` and `mediatek,btif` phandles, extra reg windows
  (`ap-gpio`, `iocfg-rt`, `conn-rgu-on`), `mediatek,infracfg`,
  `mediatek,scpsys`, `mediatek,pmic`, `access-controllers = <&infracfg_ao>`.
- IDs: TOPRGU reset bit 12 (U-Boot writes `0x10007018 |= 0x88001000`),
  CONNSYS node `18002000.consys`, wifi node `18000000.wifi`, btif
  `btif@1100c000` (0x1100c000).

### 3. CONNSYS core driver bring-up (`0004`)

- `drivers/soc/mediatek/mtk-connsys.c` maps the CONNSYS windows,
  sequences VCN rails/PMIC LDOs, pinmux, TOPRGU reset, CCIF clock and
  CONN power domain, programs EMI remap/MCU registers, checks chip ID
  `0x100c0000`, version expect `0x8a00` (hw 0x8a00/fw 0x8a00) and
  A-die `0x6631`, then polls the MCU ROM idle loop (`0x1d1e`).
- Fixes made while bringing the driver up:
  - `.remove` signature changed to `void` for v7.4 platform drivers.
  - `-EBUSY` probe failure on `ap-gpio` 0x10005000 / `iocfg-rt`
    0x11ea0000 (pinctrl owns them) fixed with `mtk_connsys_map_shared()`
    (`devm_ioremap()` over the resource, no exclusive request).
  - TOPRGU CONNSYS software reset validated via watchdog reset
    controller (bit 12).
- Environment quirks recorded: clang-r614150 + host `flex`/`bison`/`m4`
  need `PATH`, `BISON_PKGDATADIR=/opt/data/toolchains/host/usr/share/bison`,
  `M4=/opt/data/toolchains/host/usr/bin/m4`; `dtschema` absent so only
  YAML syntax checked; `xxd` absent (`od` used); module modpost in the
  scratch build reports missing `Module.symvers` (compile itself clean).

### 4. ROM patch image loading (`0005`) — **verified on hardware**

- Added `mtk_connsys_load_rom_patches()`: reads
  `mediatek/mt6789/soc2_2_ram_{mcu,bt,wifi}_1d_1_hdr.bin` (or `1e_1`
  for MT6635), strips the 48-byte header, copies the payload into the
  reserved `consys_emi_mem` at:
  - MCU 0x000000
  - BT 0x170000
  - Wi-Fi 0x2a0000
- Header parsed with `struct mtk_connsys_rom_patch_hdr` (48 bytes,
  `static_assert`), bounds checked, `memcpy_toio()`.
- Firmware files staged under
  `initramfs/lib/firmware/mediatek/mt6789/` (now 9 firmware files staged
  into `/run/firmware`, including the Wi-Fi RAM code and configs added
  for the Wi-Fi phase).
- Hardware `dmesg-3` (build `Sat Dec 19 14:51:23 UTC 2026`) confirmed:
  `CONNSYS ready: ver=0x100c0000 ... adie=0x6631`, all three images
  loaded with payload sizes 197960 / 687612 / 241372 bytes at the
  expected EMI offsets, MCU reset released and idle poll succeeded.
- Also confirmed MP01 `btmtk_mt66xx.c` uses the same EMI header layout
  (`EMI_BT_START` computed from `emi_addr` in header = 0x170000; the
  header + payload copying matched).

### 5. BTIF PIO driver (`0006`)

- New `drivers/soc/mediatek/mtk-btif.c`, binding
  `mediatek,mt6789-btif`: 16550-style FIFO setup (FIFO clear, fake LCR
  normal, new handshake, TX threshold 8, RX threshold 1, loopback off,
  PIO mode, AUTORST, RX interrupt enabled), clocks `btifc`/`apdmac`,
  threaded IRQ RX handler, polled TX, open/close/write API.
- Kconfig `MTK_BTIF`; `MTK_CONNSYS` selects it; header
  `include/linux/soc/mediatek/mtk-btif.h`.
- checkpatch fixes: Kconfig help paragraph length, mutex comments,
  `udelay`→`usleep_range`, `msleep`→`usleep_range`.
- **Later discovered gap:** vendor `btif_plat.c` uses
  `btif_reg_sync_writeb()` = `writeb()` + `mb()` for each byte; our
  PIO loop wrote bytes with no barrier.

### 6. STP/WMT initialization, API and HCI-over-STP (`0007`–`0009`)

- `0007`: STP protocol in `mtk-connsys`:
  - mandatory mode → WMT query STP (command `01 04 01 00 04`),
  - WMT set STP (`01 04 05 00 03 db 0e 68 01`) then switch to BTIF full
    mode (CRC16, 4-byte header, ACK/sequence window),
  - full-mode query STP and set chip ID (`CONN_WMT_CHIP_ID 0x6789`),
  - WMT function on/off over STP task 4 (`WMT_OPCODE_FUNC_CTRL 0x06`),
    timeout raised from 1000 ms to 3000 ms (reference comments say BT
    function on takes ~830 ms; 1000 ms was too short),
  - `WIFI` WMT driver type corrected from 4 to 3
    (`WMTDRV_TYPE_WIFI = 3`, BT = 0).
- `0008`: kept BTIF open and CONNSYS powered after WMT init; exported
  `mtk_connsys_is_ready()`, `mtk_connsys_wmt_func_ctrl()`,
  `mtk_connsys_stp_send()`, `mtk_connsys_stp_register_rx()` via
  `include/linux/soc/mediatek/mtk-connsys.h`.
- `0009`: `drivers/bluetooth/hci_mtk_stp.c`:
  - `hdev->send` wraps HCI frames in STP BT task 0 (H4 type byte pushed),
  - RX callback parses H4 in STP payload, `hci_recv_frame()`,
  - `hdev->open` registers RX and calls WMT BT function-on; close calls
    function-off; auto-registers at `late_initcall` if CONNSYS ready,
    module params `enable`, optional `bdaddr`,
  - quirks `NON_PERSISTENT_SETUP` and
    `BROKEN_LOCAL_EXT_FEATURES_PAGE_2`.
- Config fragment fix: arm64 defconfig has `CONFIG_RFKILL=m`, which
  downgraded `CONFIG_BT=y` to `m`; added `CONFIG_RFKILL=y` so
  `CONFIG_BT=y`, `CONFIG_BT_BREDR=y`, `CONFIG_BT_LE=y`,
  `CONFIG_BT_HCI_MTK_STP=y` survive olddefconfig.
- Validation: patch series applied cleanly on v7.4-rc6; checkpatch
  clean; modules compiled.

### 7. Hardware STP boots (`dmesg-4`, `dmesg-5`, `console-ramoops-0-8`)

- Early STP boot (`dmesg-4`): WMT function-on timed out at 1000 ms;
  fixed to 3000 ms (above).
- Next boot (`dmesg-5`, build `15:43:59 UTC 2026`; later captured
  console as `console-ramoops-0-8`):
  - WMT init and WMT BT function-on succeeded.
  - `hci_mtk_stp` registered `hci0` at ~0.81 s.
  - HCI init failed partway:
    - `Bluetooth: hci0: Failed to read local supported codecs (-95)`
    - `Bluetooth: hci0: unexpected event for opcode 0x100d`
    - repeated `command 0x0c52 tx timeout` / `Opcode 0x0c52 failed: -110`
    - `STP send failed (len=7, err=-110)` once 7 unacknowledged TX
      frames filled the STP window
    - repeated `mtk-connsys ...: STP sequence mismatch: got 3, expected 4`
      every ~0.361 s
    - kernel `Unable to handle kernel NULL pointer dereference` in
      `unix_stream_read_generic` (gdbus) at ~26 s, followed by RCU stall
      and soft lockup in unix socket send; causality to the BT driver
      was not established.
  - Important: the HCI failure happened at the large HCI command
    `0x0c52` (Write EIR, ~246-byte STP payload); earlier smaller HCI
    commands succeeded.  This pointed to a loss/corruption of one host
    STP frame and no TX retransmission.
- A first hypothesis was a wrong timeout (fixed) and then reasoning
  about HCI codecs; this did not solve the STP stall.

### 8. MP01 pivot to raw BTIF (wrong turn; commit `ab14db9`)

- The user said: "Stop with the pointless thinking there's literally
  vendor mp01 to reference."
- Reading the MP01 `btif` driver (`connectivity/bt/mt66xx/btif/` and
  `btmtk_btif_main.c`) showed a different architecture:
  - HCI H4 frames written raw over BTIF (`mtk_wcn_btif_write`), no
    STP framing;
  - WMT BT function control sent as vendor HCI command `0xfc6f`
    (`WMT_OVER_HCI_CMD_HDR = 01 6f fc 06`, WMT dir 1/opcode 6/len 2/
    subsys 0/on 1) and completed by vendor HCI event `0xe4`;
  - power-on paths `bgfsys_power_on()` etc. for connac20 platforms.
- Based on this, patches `0007`–`0009` (STP) were replaced by:
  - `0007-soc-mediatek-mtk-connsys-expose-the-BTIF-Bluetooth-transport.patch`:
    keep CONNSYS powered after probe self-test, open BTIF raw and export
    `mtk_connsys_bt_send()`, `mtk_connsys_bt_register_rx()`,
    `mtk_connsys_is_ready()`;
  - `0008-Bluetooth-hci_mtk_btif-add-MT6789-CONNSYS-BTIF-HCI-transport.patch`:
    new `drivers/bluetooth/hci_mtk_btif.c`, raw H4 HCI and WMT over
    HCI (`0xfc6f`/`0xe4`), config `CONFIG_BT_HCI_MTK_BTIF=y`, MAINTAINERS
    and docs updated.
- Validation: series applied cleanly, checkpatch clean on 0006–0008,
  modules compiled; force-pushed as `ab14db9`.
- Hardware result (`dmesg-6`, build `16:22:22 UTC 2026`):
  - `hci_mtk_btif: registered hci0 over CONNSYS BTIF` at 0.811 s.
  - `Bluetooth: hci0: WMT BT function on timed out` at 4.063 s
    (`WMT BT function-on failed: -110`); no `0xe4` event ever arrived,
    so HCI init never ran.

### 9. MP01 post-mortem: why raw BTIF was the wrong MT6789 path

After `dmesg-6`, MP01 source was checked more carefully:

- MP01 `bluetooth_product_package-kernel.mk` states for the kernel
  product package:
  `# Connac1x Chip: mt6855, mt6789` → `bt_drv_connac1x.ko`.
  The connac1x BT driver is
  `connectivity/bt/mt66xx/wmt/stp_chrdev_bt.c` + `common_main` WMT/STP
  (`mtk_wcn_wmt_func_on(WMTDRV_TYPE_BT)`,
  `mtk_wcn_stp_send_data(..., BT_TASK_INDX)`).
- The raw-BTIF + WMT-over-HCI `btif/` driver (`btmtk_btif_main.c`,
  `btmtk_mt66xx.c`) is the **connac20** path selected for platforms
  6885/6893/6877/6983/6879/6895 (`mtk_btif` / `bt_drv_6879.ko` etc.),
  not mt6789.  MT6789 is MT6631 A-die connac1x, so the raw HCI bytes
  sent in `dmesg-6` never matched the STP parser and no WMT event was
  produced.
- Other useful MP01/connac details found while checking:
  - `btif_plat.c` `hal_btif_hw_init`: FIFO reset, normal fake LCR, new
    handshake, thresholds 8/1, PIO/DMA off, AUTORST, RX IRQ on.
  - `plat_common.h`: `btif_reg_sync_writeb()` = `writeb()` followed by
    `mb()` for every byte.
  - MP01/`advan-x1-mainline` `common_main/core/stp_core.c`:
    - initial full-mode state: `txseq=0`, `txack=7`, `rxack=7`,
      `expected_rxseq=0`, `winspace=7`;
    - ACK frame header `0x80 | (0 << 3) | txack`, checksum byte 3;
    - on sequence mismatch, ACK using previous `txack` (NAK bit only if
      `fgEnableNak`, which is 0);
    - TX retransmission: timer 180 ms; on timeout sends 4 bytes `0x7f`
      resync, refreshes queued frame ACK/header checksum, retransmits
      unacknowledged frames in order, retry limit 10;
    - ACK update validates progress within window and frees TX queue.
  - MP01 connac20 `bgfsys_power_on()` is a full BT-subsystem power
    sequence (BGFSYS CPU reset, `BGFSYS_ON_TOP_PWR_CTL` 0x42540080,
    ISO_EN poll, `BT_PWRCTLCR0` enable, GALS sleep protection, BGF IP
    version `0x02060000`, MCU release/poll 0x1d1e, etc.).  This is
    relevant only if a connac20 path is ever used; it was not part of
    the MT6789 connac1x STP path.
  - MP01 platform MT6789 WMT/connsys config has
    `pda_dl_patch_flag = 1` and loads ROM patches to EMI at offsets
    derived from the patch header, consistent with our `0005` loader.

### 10. Restored STP fixes (hardware-verified)

To correct the two identified STP bugs, the old STP patches were
restored in scratch (`/opt/data/cache/scratch/seriesbase`) and edited:

- `drivers/soc/mediatek/mtk-btif.c`: added `mb()` after each
  `writeb()` to THR.
- `drivers/soc/mediatek/mtk-connsys.c`:
  - added per-`txseq` TX slots holding unacknowledged frames;
  - added `mtk_connsys_stp_tx_pending()` based on
    `((txseq - rxack - 1) & 7) != 0`;
  - reworked `mtk_connsys_stp_update_ack()` to accept only ACKs inside
    the outstanding window, free acknowledged slots, reset retry count
    and cancel the retry work when empty;
  - added `mtk_connsys_stp_tx_retry_work()` (180 ms timeout, 4×`0x7f`
    resync, refresh ACK field/header checksum, retransmit in order,
    retry limit 10);
  - stored full-mode TX frames in slots without freeing until ACKed;
    mandatory-mode frames still freed after send;
  - init delayed work in probe and cancel/free slots in remove.
- Compilation: `mtk-connsys.c`, `mtk-btif.c`, `hci_mtk_stp.c` all
  compiled cleanly with clang-r614150 (only the scratch modpost
  `Module.symvers` warnings).
- checkpatch on the generated scratch patches still reported:
  - memory barrier without comment in `mtk-btif.c`,
  - spelling `acknowledgement` in a comment,
  - MAINTAINERS warning for the new `mtk-connsys.h` header entry.
- These fixes are now carried by `wip/consys`: the raw-BTIF patches
  were replaced by the restored STP/WMT transport and `hci_mtk_stp`,
  with the barrier comment and `acknowledgment` spelling fixes folded
  in. Old blobs from the reflog state are in `/tmp/old0007.patch`–
  `/tmp/old0009.patch`; the pre-rewrite STP state is preserved at
  `906d472`.
- Hardware boot of this restored state is now **verified**: `dmesg-9`
  and `dmesg-10` show complete HCI init and working BR/EDR discovery;
  see section 12.

### 11. Documentation and history management

- While stopping the raw-BTIF line, a findings note was committed as
  `e4eefd6` (`docs/consys-bt-bringup-findings.md`); it only covered the
  late findings and was subsequently considered too narrow.
- History rewriting repeatedly amended `wip/consys` and force-pushed
  with `--force-with-lease`.  This made the earlier STP state
  (`906d472`) and intermediate states reachable only through reflog and
  dangling objects, which wasted time and obscured the pre-MP01 state.
  The STP state at `906d472` is verified to contain:
  - series entries with `consys/0007` STP/WMT init, `consys/0008` STP
    API, `consys/0009` `hci_mtk_stp.c`,
  - `CONFIG_BT_HCI_MTK_STP=y`,
  - 3000 ms WMT timeout and Wi-Fi WMT type 3.
- Current published state: `wip/consys` carries the restored STP/WMT
  path (`consys/0007`, `consys/0008` `hci_mtk_stp`) with the barrier and
  TX retransmit fixes; the raw-BTIF path was removed. Hardware boot of
  this restored state is verified (`dmesg-9`, `dmesg-10`, section 12).
  `main` has no CONNSYS changes. Parked branch `wip/modem-ccci` holds
  modem/CCCI work.

### 12. Bluetooth hardware verification (`dmesg-9`, `dmesg-10`)

- `dmesg-9` (HCI init check): `hci0` reset, `Read Local Supported
  Features`, BD address `00:00:46:67:61:01`, LE advertising setup and
  `Set Powered` all succeed.  The firmware sends a malformed Command
  Complete for `Read Local Supported Codecs V2` (`0x100d`, text
  `Invalid number of codecs.`) and a delayed Command Status with
  `Unsupported Feature or Parameter Value (0x11)`; the kernel logs
  `Failed to read local supported codecs (-95)` and
  `unexpected event for opcode 0x100d`, but init continues.  This is a
  controller firmware quirk, not an STP failure.
- `dmesg-10` (discovery): `Start Discovery` succeeds.  BlueZ enables
  `LE Set Extended Scan Parameters/Enable` (both `Success`) and
  `Inquiry` (`Status: Success`); `Extended Inquiry Result` /
  `MGMT Device Found` reports `A750` at `74:6B:AB:E7:B4:A3` with RSSI
  `-53`/`-51`/`-55 dBm`, repeated across discovery cycles.  No STP
  sequence-mismatch or TX-retransmit messages appeared in this boot.
  LE scan setup is accepted but the capture shows no LE Advertising
  Report events (the A750 was found over BR/EDR; test LE with a
  BLE-only advertiser).
- Earlier STP stall: the STP sequence-mismatch/retransmit logs and HCI
  timeout seen in the earlier failing boot (`dmesg-8`) did not reproduce
  in `dmesg-9`/`dmesg-10`; the per-byte BTIF barrier and full-mode STP TX
  retransmission remain in place.
- **Plasma Mobile UI:** the Bluetooth panel/page does not show up in
  Plasma Mobile on this image.  The kernel `hci0` and BlueZ are working
  (`bluetoothctl`/`btmon` show devices), so this is a UI/BlueZ
  integration issue, not the CONNSYS transport.  Documented for the
  next session; not blocking Wi-Fi bring-up.

## What is verified vs unverified

Verified on hardware:
- CONNSYS power-on/clock/reset/PMIC/power-domain sequencing.
- Chip/version readback (`0x100c0000`, `0x008a`, `0x6631`); the RF SPI
  A-die detection flow is still TODO.
- ROM patch loading into EMI at MCU/BT/Wi-Fi offsets.
- BTIF clocking/FIFO/IRQ/PIO TX and STP/WMT initialization.
- HCI init completes on `hci0`, `Set Powered` succeeds, and BR/EDR
  discovery (Inquiry + Extended Inquiry Result) works (`dmesg-9`,
  `dmesg-10`).
- LE extended scan setup is accepted; no LE advertiser was observed in
  the capture.

Not verified / still open:
- LE advertising-report reception (need a BLE advertiser; transport
  path looks healthy).
- `0x100d` is understood as a firmware response quirk (malformed
  Command Complete + delayed 0x11 Command Status) and is non-fatal;
  optional narrow quirk later if the two log lines should be hidden.
- The `dmesg-8` STP mismatch/retransmit case was not reproduced; root
  cause is not proven, but working captures show no STP errors.
- Wi-Fi: ROM patch placement and the WFSYS probe are verified; the
  `wifi/0002` firmware loader adds `WIFI_RAM_CODE` download and MCU
  start but its boot test is still pending (`docs/wifi-bringup.md`).
- Plasma Mobile Bluetooth UI visibility.
- Modem/CCCI: parked; U-Boot owns modem firmware.
- The `unix_stream_read_generic` crash/soft lockup from the earlier
  STP boot (not reproduced in the working boots).

## Lessons / next-session checklist

1. Do not use raw BTIF/WMT-over-HCI (`0xfc6f`/`0xe4`) on MT6789;
   MT6789 is connac1x STP/WMT (MP01 `bt_drv_connac1x`).  That code is
   connac20 only.
2. Restore the exact STP state from `906d472` (or the saved
   `/tmp/old0007..0009.patch`) and apply the two vendor-derived fixes:
   - BTIF PIO `writeb()` + `mb()` per byte;
   - STP full-mode TX slot queue/retransmission (180 ms timeout,
     4×`0x7f` resync, refresh ACK/checksum, retry limit 10).
3. Fix checkpatch comments (`mb()` rationale comment, spelling, add
   `mtk-connsys.h` to MAINTAINERS) before building.
4. Keep history append-only going forward: commit each tested state or
   tag it rather than amending/force-pushing `wip/consys`; keep old
   branches/tags as checkpoints.
5. Bluetooth is now verified; use `bluetoothctl`/`btmon` from the shell
   when the Plasma Mobile UI does not show the adapter.  A BLE-only
   advertiser is still needed to confirm LE report reception.
6. Wi-Fi next: follow `docs/wifi-bringup.md` - boot-test the `wifi/0002`
   `WIFI_RAM_CODE` download/MCU start, then bring up the host path
   (mt76 glue vs new cfg80211 driver) using the staged firmware under
   `initramfs/lib/firmware/mediatek/mt6789/`.

# MT6789 Wi-Fi bring-up plan

Status: **WFSYS probe hardware-verified; firmware load implemented but
boot verification pending.  No wiphy or Wi-Fi data path exists yet.**
Bluetooth is hardware-verified (`docs/consys-bt-bringup-findings.md`
section 12) and the Wi-Fi firmware files are staged in the initramfs.
This note is the source-level map for the host driver work, derived from
the vendor gen4m reference (`ref/advan-x1-mainline/.../wlan/core/gen4m`)
and mainline mt76 (`ref/linux/.../mediatek/mt76`).  The probe (`wifi/0001`)
now reads the WFSYS registers on hardware:

```text
mt6789-wmac 18000000.wifi: WFSYS probe: hif_on=0x00030001 host_csr=0x272f7006 hvr=0x00008a00 fvr=0x00008a00 hcr=0x00000000 strap=0x100c0000 on_misc=0x00000000
mt6789-wmac 18000000.wifi: WFSYS DMA pool: 0x00000000bf000000 size 0x0000000000600000
```

`wifi/0002` adds the RAM-code download and WLAN MCU start path on top of
the probe.  The first hardware boot of that path parsed all five regions,
received `DOWNLOAD_CONFIG` ACKs for the three MCU regions, wrote the two
EMI regions, then timed out waiting for `WIFI_START` (seq 12) after 2 s.
`wifi/0003` adds RX ring 0 beside ring 1, matches the vendor 3 s response
timeout, waits for the last scatter descriptor per region and dumps the
WFDMA/LPCTL/`ON_MISC`/`HOST_CSR` and WFSYS RAM state on timeout.  Its
boot showed tx_done 12/12, tx_didx 12, `on_misc=0x4` (N9_DONE without
INIT_DONE), a MCU programming counter of 139230, no RX event on either
ring and the same unchanged counter across boots, so the MCU did not
complete init.  `RAM[0x77000]` reads on the shared AP window vary per
boot and are not reliable proof that the scatter wrote there.
`wifi/0004` fixes the PDMA global config bit: BIT(25) is
`force_tx_eof`, not `pdma_addr_ext_en` (BIT(26)), and adds the host CSR
counter/RGU/power/FW-own/mailbox words to the timeout dump.  Its two
hardware boots showed `glo_cfg=0x54001a75` and the same `WIFI_START`
timeout with no RX event.  `wifi/0005` zeroes the second-header PQ ID of
PDA scatter packets to match the vendor TX header, sends
`QUERY_PENDING_ERROR` after the scatter and before `WIFI_START` to check
whether the ROM command path is still alive, and logs `on_misc`, the MCU
programming counter and the AP window before the download, after the
scatter and before the start.  Its hardware boot (2026-12-20) answered
the ping (eid=3, status=0), so the ROM command path is alive after the
scatter, but `WIFI_START` (seq 13) still timed out after 3 s with
`on_misc` moving `0x2 -> 0x4` (INIT_DONE cleared, N9_DONE set), no
CMD_RESULT and the programming counter frozen at 139230.  A vendor
gen4m trace confirmed the sequence matches on region order, EMI
offsets, download mode, start payload and CMD_RESULT wait, with no
extra step between scatter and start and no EMI MPU toggle on MT6789.
`wifi/0006` readback-verifies both DL_TO_EMI regions against the
firmware image and logs the EMI remap register immediately before
`WIFI_START`, diagnostic only.  A mismatch points at the EMI write
path; a match exonerates EMI content and leaves the start transition
itself as the suspect, with the second-header PQ ID (vendor 0, ours
`0x8000`) as the next separate one-variable test.  Do not claim Wi-Fi
support in status tables until the MCU start log is confirmed on
hardware.

## What is already in place

- CONNSYS power/clock/reset, EMI window, ROM patch loading, BTIF and
  STP/WMT live in `consys/0004`-`0008` on `wip/consys`.  The `wifi@` DT
  node (`consys/0003`, `mediatek,mt6789-wmac`, `reg = 0x18000000 +
  0x100000`, IRQ 409, `power-domains = CONN`) is enabled in the board
  DTS and is bound by the WFSYS bring-up driver (`wifi/0001`,
  `wifi/0002`).  `consys/0009` exports `mtk_connsys_emi_write()` so the
  WFSYS driver can write the DL_TO_EMI firmware regions through the EMI
  window that `mtk-connsys` already mapped and bounds-checks.
- ROM patches: `consys/0005` loads
  `soc2_2_ram_wifi_1d_1_hdr.bin` into the CONNSYS EMI window at offset
  `0x2a0000` before releasing the conn-MCU reset.
- Newly staged in `initramfs/lib/firmware/mediatek/mt6789/`:
  - `WIFI_RAM_CODE_soc2_2_1d_1.bin` (698052 bytes, sha256
    `0256c500fc7fef2542422fc93125097661ba79a43166c4dc412478dfbdd2a66b`)
  - `WMT_SOC.cfg` (195 bytes, sha256
    `1ac1fc887ed82ae1cfe03c2784ea8e28fb6131841e7858b955ce2a810bf084b5`)
  - `wifi.cfg` (93 bytes, sha256
    `a9cb96883cde9614b1b42d2fcb32e791a3ea28b44a2b6ed06755a1549f8d589d`)
  These are local bring-up staging artifacts; firmware redistribution
  permission is still unresolved (same as the other staged blobs).

## Hardware/firmware facts from the reference sources

- Wi-Fi is a **separate WFSYS block with its own MCU**, not WMT's
  Bluetooth task.  Vendor `wmt_func_wifi_on()` on non-combo SoCs calls
  the WLAN driver's probe callback (`mtk_wcn_wlan_probe`), it does not
  send a WMT `FUNC_CTRL` packet over STP.  Do not try to bring Wi-Fi up
  by extending the BT STP function-control path.
- Host access is direct memory-mapped AXI: `wifi@18000000` is a 1 MiB
  window into the CONNSYS/WFSYS address space, with a vendor bus2chip
  translation table (`soc2_2x2_bus2chip_cr_mapping`) that maps chip
  windows to fixed bus offsets:
  MCU_CFG `0x80000000 -> 0x2000`, CONN_HIF PDMA `0x50000000 -> 0x4000`,
  PLE `0x82060000 -> 0x8000`, PSE `0x82068000 -> 0xc000`,
  PP `0x8206c000 -> 0xe000`, PHY `0x82070000 -> 0x10000`,
  LMAC `0x820f0000 -> 0x20000`, WTBL `0x820e0000 -> 0x30000`,
  WF_SYSRAM `0x40000000 -> 0x70000`, MCU_SYSRAM `0x00300000 -> 0x80000`,
  CONN_TOP_MISC_OFF `0x80020000 -> 0xb0000`, CONN_TOP_MISC_ON
  `0x81020000 -> 0xc0000`, WFSYS_ON `0x820d0000 -> 0xae000`.
- The vendor firmware loader is connac2-style: a 36-byte
  `mt76_connac2_fw_trailer` is at the end of
  `WIFI_RAM_CODE_soc2_2_1d_1.bin` with `chip_id = 0xe`, `eco_code = 0`,
  `n_region = 5`, format version 2, and five 40-byte
  `mt76_connac2_fw_region` descriptors:
  - `0x77000`, 3728 bytes, feature_set `0x27` (encrypted, override
    RAM address)
  - `0x2013400`, 272 bytes, feature_set `0x07` (encrypted)
  - `0x40100000`, 9824 bytes, feature_set `0x07` (encrypted)
  - `0xf02f0000`, 520464 bytes, feature_set `0x80`
  - `0xf0386000`, 163392 bytes, feature_set `0x80`
  Vendor `FW_FEATURE_DL_TO_EMI` is bit 7 (`0x80`), so the last two
  regions are **not** sent over the MCU scatter path: gen4m writes them
  with `wlanDownloadEMISection()` into the CONNSYS EMI mapping at
  `addr & 0xFFFFFF` = offsets `0x2f0000` (520464 bytes) and `0x386000`
  (163392 bytes) inside the 5 MiB `consys_emi_mem` window (the ROM patch
  at `0x2a0000` ends before `0x2f0000`).  The first three use the
  connac2 encrypted `FW_SCATTER` download over the WFSYS MCU path.
  Mainline `mt76_connac2_load_ram()` does not handle the DL_TO_EMI
  feature bit, so an mt76-based path needs an EMI-write helper (or
  `mtk-connsys` can load them before releasing the WFSYS MCU).
- Vendor init sequence (from `hifAxiProbe()` and `wlanDownloadFW()`):
  WFSYS power/reset (in our kernel this is the CONN power domain plus
  the `mtk-connsys` reset/rails sequence), then wait for WFSYS ready,
  download the RAM code region by region with MCU `FW_SCATTER`/PDA
  commands over the TX ring, start the MCU, then issue the WLAN
  init/scan commands.  Vendor `CFG_SUPPORT_CONNINFRA` decides whether
  `asicConnac2xPwrOnWmMcu()` is used; on this board the chip info has no
  `wmmcupwron` callback, so the actual Wi-Fi bring-up relies on the
  CONNSYS/CONN domain plus the WLAN driver's own HIF programming.
- The vendor driver is single-band 2x2 (`SOC2_2X2`, no CR4/WA split,
  `is_support_cr4 = FALSE`) and uses gen4m's `wlanConnacFormatDownload`
  for `WIFI_RAM_CODE_soc2_2_1d_1.bin`; there is no separate WA firmware
  file like mt7915/mt7986.

## Host path choice after the probe

The probe readback shows `hvr/fvr = 0x8a00`, not mt7915's
`MT_HW_REV = 0x70010204`, and the SOC2_2 host interface uses the legacy
connac layout: a 64-byte init header (32-byte hardware-TXD placeholder plus
`INIT_HIF_TX_HEADER`), WFDMA TX ring 3 shared by init commands and RAM-code
scatter, and RX event ring 1, with no CR4/WA split.  That differs from
mt7915's connac2x MCU TXD and ring layout, so the bring-up firmware loader
stays in the small `mt6789-wmac` driver for now.  The final upstream shape
(mt76 glue with dedicated legacy-connac HIF ops vs. a standalone cfg80211
driver) is still open.

## Upstream-shaped host path options

1. **Preferred: extend mt76's mt7915/connac2 code** with an MT6789 SoC
   glue (a `mediatek,mt6789-wmac` platform entry in the mt7915/connac2
   family).  The mt7915 `reg_map` and the vendor soc2_2 bus2chip table
   cover the same kinds of windows (MCU_CFG at `0x2000`, PLE/PSE/PP at
   `0x8000/0xc000/0xe000`, PHY at `0x10000`, WTBL/LMAC, SYSRAM), so a
   new `mt6789_reg_map` plus chip-specific PLE/PP bases is the likely
   starting point.  Open questions before writing code: single RAM-code
   boot vs mt7915's WM+WA split; register offsets for the MT6789 IP
   revision (PLE/PSE/PP chip bases differ from mt7915: `0x8206...` vs
   `0x820c...`); whether MT6789 uses the same MCU command/TX header
   format and IRQ/WFDMA layout; whether the upstream `mt7915` MMIO
   probe's TOP/INFRA accesses are valid for this CONN power domain.
2. **Fallback: a small new cfg80211 driver** for the WFSYS/connac2
   subset if the mt7915 register/command differences are too deep.
   Much larger effort; only choose after a hardware register/ID probe
   proves the mt76 family mismatch.

## Bring-up patches (`wifi/0001`, `wifi/0002`, `consys/0009`)

`patches/wifi/0001-net-wireless-mediatek-add-MT6789-WFSYS-probe.patch`
adds `drivers/net/wireless/mediatek/mt6789/mt6789-wmac.c`
(`CONFIG_MT6789_WMAC=y`).  It defers until `mtk_connsys_is_ready()`,
maps the 1 MiB `wifi@18000000` AXI window without requesting the region
exclusively (the window contains CONNSYS sub-blocks already requested by
`mtk-connsys`, so `devm_platform_ioremap_resource()` fails with
`-EBUSY`), runs the `CONN_HIF_ON` clock-check handshake, logs `HOST_CSR`
(`0x710c`), `TOP_HVR/FVR/HCR`, `STRAP` and `CONN_ON_MISC` (`0xc1140`),
and reports the `wifi_dma_mem` pool.  This probe is hardware-verified
(log at the top of this file).

`patches/consys/0009-soc-mediatek-mtk-connsys-expose-the-CONNSYS-EMI-window.patch`
adds `mtk_connsys_emi_write()`, which copies data into the `consys_emi_mem`
mapping that `mtk-connsys` already owns and bounds-checks.

`patches/wifi/0002-net-wireless-mediatek-load-MT6789-WFSYS-RAM-code.patch`
extends the driver with the RAM-code loader and MCU start, mirroring the
SOC2_2 vendor gen4m path:

- requests `mediatek/mt6789/WIFI_RAM_CODE_soc2_2_1d_1.bin`, parses the
  36-byte trailer and five 40-byte region descriptors, and validates the
  region table;
- allocates a 128 KiB coherent block from `wifi_dma_mem` for a 16-entry
  TX ring on hardware ring 3 (shared by init commands and RAM-code
  scatter), a 16-entry RX event ring on ring 1, and 2 KiB command buffers;
- takes driver ownership through `CONN_HIF_ON` LPCTL (`BIT(1)` clear own,
  poll `BIT(0) == 0`), programs the CONN_HIF DMASHDL at bus offset
  `0x6000`, resets WFDMA under sleep protect and enables it with
  `bypass_dmashdl_txring3`;
- writes the two `FW_FEATURE_DL_TO_EMI` regions (`0xf02f0000`/520464 and
  `0xf0386000`/163392) through `mtk_connsys_emi_write()` at EMI offsets
  `0x2f0000` and `0x386000`;
- sends `DOWNLOAD_CONFIG` (CID 1, ACK bit in `0x8000000f` for encrypted
  regions) and 2 KiB scatter chunks (CID 0/PDA, 64-byte legacy connac init
  header) over ring 3, then `WIFI_START` (CID 2, override `0x77000`),
  polling RX ring 1 for `CMD_RESULT` with the matching sequence number;
- polls `CONN_ON_MISC` bits `[2:1]` for up to 5 s and logs
  `WFSYS firmware started: on_misc=... host_csr=...`.

Deliberate bring-up simplifications: polling only (no IRQ handler or mask
bits), no ROM-patch download or patch semaphore (consys/0005 already
loaded the WFSYS ROM patch at EMI+`0x2a0000`), no `WMT_SOC.cfg`/`wifi.cfg`
parsing, and no `wiphy` or 802.11 data path.

`patches/wifi/0003-net-wireless-mediatek-extend-the-MT6789-WFSYS-load-diagnostics.patch`
addresses the first hardware run: it allocates a 256 KiB DMA block and
initializes the RX ring 0 beside the ring 1 download-status ring, raises
the MCU response timeout to 3 s, drains the last scatter TX descriptor
before the next region, and logs unexpected RX events plus WFDMA,
LPCTL, `ON_MISC`, `HOST_CSR`, mailbox and `WFSYS RAM[0x77000]` state when
a command times out.

`patches/wifi/0004-net-wireless-mediatek-fix-the-MT6789-WFSYS-PDMA-global-config.patch`
fixes the PDMA global config bit that was set as `force_tx_eof` (BIT(25))
instead of `pdma_addr_ext_en` (BIT(26)) and extends the timeout dump with
the host CSR programming counter sampled twice, RGU, power, FW-own and
mailbox words.

`patches/wifi/0005-net-wireless-mediatek-probe-the-MT6789-WFSYS-MCU-after-the-scatter.patch`
zeros the second-header PQ ID of PDA scatter packets to match the vendor
init header, sends `QUERY_PENDING_ERROR` after the scatter and before
`WIFI_START`, and logs `on_misc`, the programming counter and the AP
window around the download and start transitions.  Hardware-verified
2026-12-20: ping answered, `WIFI_START` still timed out (see status
above).

`patches/wifi/0006-net-wireless-mediatek-verify-MT6789-WFSYS-EMI-regions-before-start.patch`
readback-verifies the DL_TO_EMI regions and logs the EMI remap state
before `WIFI_START`.  All six patches pass `checkpatch --strict`;
hardware verification of `wifi/0006` is done (2026-12-20): both
regions `EMI verify ok`, `emi_map 0x7f00` matching the `0x7f000000`
base, ping answered, `WIFI_START` still timed out.  EMI content is
exonerated.

`patches/wifi/0007-net-wireless-mediatek-send-MT6789-WIFI_START-with-second-PQ-ID-0.patch`
matches vendor on the one header field that still differed: vendor
never sets the second-header PQ ID (zeroed buffer sends 0), we sent
`0x8000`.  `WIFI_START` only, one variable.  If it answers, the PQ ID
was the blocker; if it still times out, the header is exonerated and
HIF/ring init breadth is next.  Hardware verification pending.

## First implementation steps

1. ~~Add a minimal WFSYS probe~~ (done in `wifi/0001`; hardware-verified:
   `hif_on=0x00030001`, `hvr/fvr=0x8a00`, `strap=0x100c0000`).
2. ~~Compare the probe readback with mt7915's `MT_HW_REV`/`CONN_CFG`
   definitions~~ (done; the readback and legacy connac HIF layout do not
   match mt7915's connac2x assumptions, so the bring-up loader stays in
   `mt6789-wmac` for now; final upstream shape still open).
3. ~~Implement the RAM-code load path~~ (`wifi/0002`, boot test pending):
   `request_firmware()` + trailer/regions, WFDMA TX ring 3 / RX ring 1,
   `DL_TO_EMI` writes at `0x2f0000`/`0x386000`, `WIFI_START`.
4. Boot-test the firmware download on the Advan X1 and fix any MCU/ring
   protocol issues from the dmesg.
5. Bring up `wiphy` registration and scan/connect; add the WMT_SOC.cfg /
   wifi.cfg handling only if the driver actually reads them (mt76 does
   not; gen4m does).
6. Update `Documentation/devicetree/bindings/net/wireless/mediatek,mt76.yaml`
   when the final driver shape is settled.

## Test contract

For the firmware-load commit, build and boot `wip/consys`, then collect:

```sh
dmesg | grep -E 'mtk-connsys|mt6789-wmac|WFSYS'
```

Expect the CONNSYS core lines (`CONNSYS ready`, `WMT ... ok`,
`CONNSYS STP/WMT ready`), the verified probe lines:

```text
mt6789-wmac 18000000.wifi: WFSYS probe: hif_on=0x00030001 host_csr=0x272f7006 hvr=0x00008a00 fvr=0x00008a00 hcr=0x00000000 strap=0x100c0000 on_misc=0x00000000
mt6789-wmac 18000000.wifi: WFSYS DMA pool: 0x00000000bf000000 size 0x0000000000600000
```

then the firmware-load sequence:

```text
mt6789-wmac 18000000.wifi: WFSYS DMA rings: 0x00000000bf000000 (262144 bytes)
mt6789-wmac 18000000.wifi: WFSYS firmware: tk__000200 build 20240715113257, 5 regions
mt6789-wmac 18000000.wifi: region 0: addr 0x00077000 len 3728 feature 0x27
...
mt6789-wmac 18000000.wifi: region 3: addr 0xf02f0000 len 520464 feature 0x80
mt6789-wmac 18000000.wifi: region 4: addr 0xf0386000 len 163392 feature 0x80
mt6789-wmac 18000000.wifi: WFSYS firmware started: on_misc=0x00000006 host_csr=...
```

If probing fails, look for `register 0x... timeout`, `MCU response
timeout (seq ...)`, `MCU command failed: status ... cid ...`, `TX ring
slot ... stuck` or `WFSYS firmware load failed: ...`.  `on_misc` ready
bits are `0x6` (`DRV_FM_STAT_SYNC` bits `[2:1]`).  Save the full dmesg.
No Wi-Fi interface is expected yet.

# MT6789 Wi-Fi bring-up plan

Status: **Wi-Fi phase started; a read-only WFSYS probe binds the
`mediatek,mt6789-wmac` DT node, but no Wi-Fi data path exists yet.**
Bluetooth is hardware-verified (`docs/consys-bt-bringup-findings.md`
section 12) and the Wi-Fi firmware files are staged in the initramfs.
This note is the source-level map for the host driver work, derived from
the vendor gen4m reference (`ref/advan-x1-mainline/.../wlan/core/gen4m`)
and mainline mt76 (`ref/linux/.../mediatek/mt76`).  The first hardware
boot reached the probe but failed with `-EBUSY` because its 1 MiB AXI
window overlaps the CONNSYS sub-block resources claimed by `mtk-connsys`;
`wifi/0001` now maps the window shared.  The register readback is still
pending a boot with that fix; do not claim Wi-Fi support in status tables
until a boot log confirms it.

## What is already in place

- CONNSYS power/clock/reset, EMI window, ROM patch loading, BTIF and
  STP/WMT live in `consys/0004`-`0008` on `wip/consys`.  The `wifi@` DT
  node (`consys/0003`, `mediatek,mt6789-wmac`, `reg = 0x18000000 +
  0x100000`, IRQ 409, `power-domains = CONN`) is enabled in the board
  DTS and is bound by the read-only WFSYS probe (`wifi/0001`).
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

## WFSYS probe patch (`wifi/0001` on `wip/consys`)

`patches/wifi/0001-net-wireless-mediatek-add-MT6789-WFSYS-probe.patch`
adds `drivers/net/wireless/mediatek/mt6789/mt6789-wmac.c`
(`CONFIG_MT6789_WMAC=y`).  It is deliberately a bring-up probe only:

- defers probe until `mtk_connsys_is_ready()` reports that the CONNSYS
  core has powered the CONN domain and finished STP/WMT initialization;
- maps the 1 MiB `wifi@18000000` AXI window without requesting the
  memory region exclusively, because that window contains the CONNSYS
  MCU/HIF/top-misc sub-blocks already requested by `mtk-connsys`
  (requesting it with `devm_platform_ioremap_resource()` fails with
  `-EBUSY`);
- performs the `CONN_HIF_ON` clock-check handshake (write `0x30000` at
  offset `0x7000`, read back HCLK/OSCCLK bits 16 and 17);
- logs the `HOST_CSR_HIF_BUSY_CORQ_WFSYS_ON` (`0x710c`), `TOP_HVR`
  (`0xb1000`), `TOP_FVR` (`0xb1004`), `TOP_HCR` (`0xb1008`), `STRAP`
  (`0xb1010`) and `CONN_ON_MISC` (`0xc1140`) registers; and
- logs the `wifi_dma_mem` reserved-memory pool from `memory-region`.

It does not program PDMA rings, write the RAM code, or register a
wiphy.  No register write is issued other than the clock-check handshake.

## First implementation steps

1. ~~Add a minimal WFSYS probe~~ (done in `wifi/0001`; first hardware
   boot hit an `-EBUSY` region overlap, fixed by mapping the AXI window
   shared; register readback boot pending).
2. Compare the probe readback with mt7915's `MT_HW_REV`/`CONN_CFG`
   register definitions and choose option 1 or 2.
3. Implement the RAM-code load path (`request_firmware()` +
   `MODULE_FIRMWARE("mediatek/mt6789/WIFI_RAM_CODE_soc2_2_1d_1.bin")`,
   connac2 trailer/regions, PDMA TX ring, `DL_TO_EMI` writes at
   `0x2f0000`/`0x386000`) and start the WLAN MCU.
4. Bring up `wiphy` registration and scan/connect; add the WMT_SOC.cfg /
   wifi.cfg handling only if the driver actually reads them (mt76 does
   not; gen4m does).
5. Update `Documentation/devicetree/bindings/net/wireless/mediatek,mt76.yaml`
   when the final driver shape is settled.

## Test contract

For the probe commit, build and boot `wip/consys`, then collect:

```sh
dmesg | grep -E 'mtk-connsys|mt6789-wmac|WFSYS'
```

Expect lines from the CONNSYS core (`CONNSYS ready`, `WMT ... ok`,
`CONNSYS STP/WMT ready`) followed by:

```text
mt6789-wmac 18000000.wifi: WFSYS probe: hif_on=0x0003.... host_csr=... hvr=... fvr=... hcr=... strap=... on_misc=...
mt6789-wmac 18000000.wifi: WFSYS DMA pool: 0xbf000000 size 0x600000
```

The probe requires both `hif_on` bits 16 and 17 (`HCLK`/`OSCCLK`) to be
set; if they are missing it logs `WFSYS clocks not ready` and fails
with `-ETIMEDOUT`.  Save the full dmesg as the register-map evidence for
choosing between the mt76 glue and a standalone cfg80211 driver.  No
Wi-Fi interface is expected yet.

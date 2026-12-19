# MT6789 CONNSYS (Wi-Fi / Bluetooth) - upstream design notes

Status: WIP design notes for the clean LKML-shaped series. The working
out-of-tree port in `advan-x1-mainline` is a behavioural reference only
(register sequences, firmware names, STP protocol), not code to import.

## What upstream already does

- **Integrated Wi-Fi:** mt76 `-wmac` nodes (`mediatek,mt7622-wmac`,
  `mediatek,mt7981-wmac`, `mediatek,mt7986-wmac`) documented in
  `Documentation/devicetree/bindings/net/wireless/mediatek,mt76.yaml`.
  The DT node has `reg`, `interrupts`, `clocks`/`clock-names`, optional
  `resets`/`reset-names = "consys"`, and `memory-region` pointing to a
  static `/reserved-memory` carveout. The driver (e.g.
  `drivers/net/wireless/mediatek/mt76/mt7915/soc.c`) owns the connsys
  power-up: resets, clocks, ADIE/SKU setup, EMI window registers
  (`MT_INFRA_BUS_EMI_START/END`, `MT_TOP_MCU_EMI_BASE`) and firmware
  loading via `request_firmware()` + `MODULE_FIRMWARE()`. No vendor
  `emi-*` properties, no userspace loader, no custom character devices.
- **Bluetooth:** standard HCI drivers and bindings - `btmtksdio`
  (SDIO, MT7663/MT7668/MT7921/MT7902), `btmtkuart` (serdev,
  `mediatek,mt7622-bluetooth`), `btmtk` common firmware helper.
- **Gap:** upstream has no integrated MediaTek consys/conninfra/WMT/STP
  driver or binding. mt6789 uses a memory-mapped BTIF transport and WMT
  multiplexing shared between Wi-Fi/BT, which is not represented in
  mainline today. New bindings and at least one new driver are needed.

## MT6789 findings (SOC2_2 + MT6631 A-die)

- Vendor driver: gen4m WLAN (`SOC2_2X2`), connac1x BT, WMT over BTIF.
- **Firmware formats match existing mt76 loaders:**
  - `soc2_2_ram_wifi_1d_1_hdr.bin`, `soc2_2_ram_mcu_1d_1_hdr.bin` and
    `soc2_2_ram_bt_1d_1_hdr.bin` begin with the 30-byte patch header
    parsed by `mt7615_load_patch()` (`build_date[16]`, `platform` "ALPS",
    `hw_sw_ver` 0x8a008a00 BE, `patch_ver` 0x11002af0 BE, checksum);
    the vendor loader treats them as format v1 at patch address 0x1c000.
  - `WIFI_RAM_CODE_soc2_2_1d_1.bin` ends with a 36-byte trailer matching
    `struct mt76_connac2_fw_trailer` (chip_id 0xe, eco_code 0, n_region 5,
    format_ver 2, fw_ver "tk__000200") followed by five 40-byte
    `struct mt76_connac2_fw_region` entries (addresses 0x77000,
    0x2013400, 0x40100000, 0xf02f0000, 0xf0386000), i.e. the layout
    consumed by `mt76_connac2_load_ram()`.
  - Conclusion: the Wi-Fi IP is a connac-class Wi-Fi 5 2x2 block.
    Extending mt76 with an MT6789 SoC/wmac glue (in the style of
    mt7622-wmac / mt7986-wmac, adding connsys power/EMI and the AXI HIF)
    is the upstream-shaped path. The MCU command set, ring layout and
    HIF registers still have to be compared against mt7615/mt76_connac
    before committing to it; if they diverge, a new cfg80211 driver is
    the fallback (much larger effort).
- **BT:** BTIF (AP<->CONNSYS DMA link) + WMT STP. The reference
  `hci_mtk_stp.c` (465 lines) proves HCI over the WMT STP BT channel
  works, but a clean driver must integrate kernel-side WMT firmware
  download/power (no `/dev/stpwmt`, `/dev/wmtdetect`, `/dev/wmtWifi`,
  no `mtk-wmt-init` daemon) and use `hci_register_dev()` plus
  `request_firmware()`/`MODULE_FIRMWARE()`.
- **EMI MPU:** regions 27 (0x7f000000 + 5 MiB) and 18 (0xbf000000 +
  6 MiB) are programmed by Loki-U-Boot's `fw_late_emimpu[]` replay of the
  stock LK `0x82000415` calls. Linux needs no SMC; `0xC200050B` is
  `MTK_SIP_EMIDBG_CONTROL` (returns -2), not an EMI MPU call.
  Consequently these are ordinary static `/reserved-memory` carveouts
  referenced by `memory-region`; the driver programs its own EMI window
  registers from the resource.

## Proposed upstream series (incremental)

1. **DTS/bindings, clean:**
   - `/reserved-memory`: `consys_emi_mem` `0x7f000000` +5 MiB `no-map`;
     `wifi_dma_mem` `0xbf000000` +6 MiB `shared-dma-pool`/`no-map`
     (WIP patch `patches/arm64-dts/0015-...`).
   - MT6366 supplies `vcn18`, `vcn28`, `vcn33` labels in the board DTS.
   - `wifi@18000000` node with `compatible = "mediatek,mt6789-wmac"`
     (or the final name chosen when the driver is ready), `reg`,
     `interrupts`, `power-domains = <&spm MT6789_POWER_DOMAIN_CONN>`,
     `memory-region = <&wifi_dma_mem>`; extend
     `net/wireless/mediatek,mt76.yaml` in the mt7986 style.
   - `btif@1100c000` node + binding for the BT transport; `consys`
     core node only if a shared WMT core is split out (architecture
     point to settle on linux-mediatek first).
   - No `emi-addr`/`emi-size`/`emi-alignment`/`emi-max-addr`, no vendor
     `mediatek,consys_emi_reserved` compatible, no `mtk-wmt-init`
     userspace ABI. Bindings authored/maintained by the series author.
2. **WMT/connsys core** (kernel-side power, clock, reset, EMI window,
   conn-MCU patch/RAM download). Decide how Wi-Fi and BT share it
   (platform core + child devices vs. glue inside the Wi-Fi driver);
   this is the main design question for reviewers.
3. **Bluetooth:** HCI-over-BTIF/STP driver on top of the core, verified
   with `hci0`.
4. **Wi-Fi:** mt76 extension for MT6789 (preferred, firmware formats
   already match) or new cfg80211 driver if the protocol differs.
5. **Firmware:** `request_firmware("mediatek/...")`; check the vendor
   blob redistribution licence before proposing linux-firmware. Local
   initramfs staging remains a bring-up aid, not part of the series.

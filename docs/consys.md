# MT6789 CONNSYS (Wi-Fi / Bluetooth) - upstream design notes

> **Status:** this file records the original design notes. The
> mainline-shaped series is now in `patches/consys/` (0001-0007), with the
> reset data in `watchdog/0002`, CONN sequencing in `pmdomain/0007` and
> DTS nodes in `arm64-dts/0029`. Patch numbers in the historical sections
> below refer to the pre-landing WIP layout. The working out-of-tree port
> in `advan-x1-mainline` remains a behavioural reference only (register
> sequences, firmware names, STP protocol), not code to import.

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
    is the upstream-shaped path.  The hardware probe reads `HVR/FVR =
    0x8a00` (not mt7915's `MT_HW_REV`) and the SOC2_2 host path uses the
    legacy connac 64-byte init header and WFDMA ring 3, so the current
    bring-up boot path stays in a small `mt6789-wmac` driver; the final
    mt76-glue vs. cfg80211-driver decision is still open.
- **BT:** MT6789 is the connac1x STP/WMT path (MP01 `bt_drv_connac1x`),
  not the connac20 raw-BTIF/`0xfc6f` path. BTIF carries STP-framed HCI
  in WMT Bluetooth task 0; WMT handles BT function on/off. A clean
  mainline driver integrates kernel-side power and firmware loading (no
  `/dev/stpwmt` or `mtk-wmt-init` daemon) and uses `hci_register_dev()`
  plus `request_firmware()`/`MODULE_FIRMWARE()`.
- **BT hardware status:** verified on the Advan X1. HCI init completes
  (`Set Powered` succeeds), BR/EDR `Inquiry` gets `Extended Inquiry
  Result` / `MGMT Device Found`, and LE extended scan setup succeeds.
  Plasma Mobile's UI does not show Bluetooth yet (a BlueZ/UI integration
  issue, not the kernel transport); use `bluetoothctl`/`btmon` from the
  shell to test. The firmware `0x100d` (Read Local Supported Codecs V2)
  malformed Command Complete + delayed Command Status quirk still logs
  two lines but does not block init or discovery.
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

## Historical WIP patch layout

- `arm64-dts/0015-...`: CONNSYS EMI and Wi-Fi DMA reserved-memory carveouts.
- `consys/0001-...`: `mediatek,mt6789-consys`, `mediatek,mt6789-btif`
  bindings, the `mediatek,mt6789-wmac` addition to `mediatek,mt76.yaml`
  and `mediatek,mt6789-wdt.h` (TOPRGU CONNSYS reset id 12).
- `consys/0002-...`: MT6789 TOPRGU reset data in `mtk_wdt.c` so the
  watchdog reset controller accepts reset id 12.
- `pmdomain/0006-...`: CONN power-domain policy - INFRACFG AXI bus
  protection entries, `KEEP_DEFAULT_OFF | ACTIVE_WAKEUP |
  NO_ATTACH_POWER_ON`, and the generic `GENPD_FLAG_NO_ATTACH_POWER_ON`
  so the domain stays off until the CONNSYS driver has sequenced the
  rails/clock.
- `consys/0003-...`: DT nodes (consys, wifi, btif), MT6366 `vcn18`/
  `vcn28`/`vcn33` regulator labels, board supplies, `memory-region`
  wiring, extra CONNSYS reg windows (ap-gpio, iocfg-rt, conn-rgu-on),
  SCPSYS/PMIC phandles and `access-controllers = <&infracfg_ao>` on
  the power controller.
- `consys/0004-...` (`drivers/soc/mediatek/mtk-connsys.c`): CONNSYS core
  driver - programs the EMI window, sequences VCN18/VCN28/VCN33 rails
  and PMIC LDO registers, pinmux, TOPRGU reset, CCIF clock and the
  CONN power domain, then validates the chip-id/version registers and
  polls the MCU ROM idle loop. Probe runs the full power-on/off sequence
  once as a self-test. MT6631 primary A-die is assumed (detection flow
  still TODO).
- `consys/0005-...`: load the MT6789 ROM patch images
  (`mediatek/mt6789/soc2_2_ram_{mcu,bt,wifi}_1d_1_hdr.bin`) into the
  reserved CONNSYS EMI window (offsets 0x0, 0x170000, 0x2a0000) before
  releasing the MCU reset. Initramfs stages them under
  `initramfs/lib/firmware/mediatek/mt6789/`.
- `consys/0006-...` (`drivers/soc/mediatek/mtk-btif.c`): BTIF PIO
  transport driver (clocks, FIFO setup, RX interrupt, TX polling, and a
  per-byte memory barrier after each THR write).
- `consys/0007-...`: STP/WMT transport in `mtk-connsys` (mandatory and
  full mode init, WMT query/set/chip-ID sequence, STP TX window with
  180 ms retransmit and 4x`0x7f` resync, BT/Wi-Fi WMT function control
  and exported STP/RX helpers).
- `consys/0008-...` (`drivers/bluetooth/hci_mtk_stp.c`): native `hci0`
  over STP Bluetooth task 0 with WMT BT function on/off, replacing the
  earlier raw-BTIF dead end. Auto-registers at late_initcall when
  CONNSYS is ready (`enable` module param, optional `bdaddr` param).
- `consys/0009-...`: export `mtk_connsys_emi_write()` so the WFSYS
  driver can copy firmware `FW_FEATURE_DL_TO_EMI` regions into the
  `consys_emi_mem` mapping owned and bounds-checked by `mtk-connsys`.
- `wifi/0001-...` (`drivers/net/wireless/mediatek/mt6789/mt6789-wmac.c`):
  WFSYS bring-up driver bound to `mediatek,mt6789-wmac`. It waits for
  `mtk_connsys_is_ready()`, maps the 1 MiB AXI window shared (the window
  overlaps the CONNSYS sub-block resources), runs the `CONN_HIF_ON`
  clock-check handshake and logs `TOP_HVR/FVR/HCR`, `STRAP`, `HOST_CSR`
  and `CONN_ON_MISC` through the SOC2 bus2chip mapping plus the
  `wifi_dma_mem` pool. Hardware-verified on the Advan X1:
  `hif_on=0x00030001`, `host_csr=0x272f7006`, `hvr=0x00008a00`,
  `fvr=0x00008a00`, `hcr=0x00000000`, `strap=0x100c0000`,
  `on_misc=0x00000000`.
- `wifi/0002-...`: extend the driver with the RAM-code loader and WLAN
  MCU start: request `WIFI_RAM_CODE_soc2_2_1d_1.bin`, parse the connac2
  trailer/regions, write the two `DL_TO_EMI` regions through
  `mtk_connsys_emi_write()`, download the three encrypted regions over
  the legacy connac MCU/FWDL ring 3, set `WIFI_START` and poll
  `CONN_ON_MISC` ready bits. The first hardware boot parsed all five
  regions, got `DOWNLOAD_CONFIG` ACKs for regions 0..2, wrote the EMI
  regions and then timed out on `WIFI_START` (seq 12) after 2 s.
- `wifi/0003-...`: initialize RX ring 0 beside the ring 1 download
  status ring, use the vendor 3 s response timeout, drain the last
  scatter TX descriptor per region, and log unexpected RX events,
  WFDMA/LPCTL/`ON_MISC`/`HOST_CSR`/mailbox state and
  `WFSYS RAM[0x77000]` on timeout. Hardware boot showed tx_done 12/12,
  tx_didx 12, `on_misc=0x4` (N9_DONE only), nonzero MCU programming
  counter, no RX event and nonzero `RAM[0x77000]`.
- `wifi/0004-...`: fix the PDMA global config bit (`force_tx_eof` at
  BIT(25) was set instead of `pdma_addr_ext_en` at BIT(26)) and add the
  host CSR programming counter (sampled twice), RGU, power, FW-own and
  mailbox words to the timeout dump. Two hardware boots still timed out
  on `WIFI_START` with `glo_cfg=0x54001a75`.
- `wifi/0005-...`: zero the PDA scatter second-header PQ ID, ping the
  ROM with `QUERY_PENDING_ERROR` after the scatter, and log `on_misc`,
  the programming counter and the AP window around download and start.
  Compiles cleanly and passes checkpatch; hardware boot verification
  pending.

Not yet implemented (next, in order):
1. Hardware-verify the WFSYS firmware load (`wifi/0002`..`wifi/0005`)
   with a boot log, fix any MCU/ring protocol issues, then add wiphy
   registration and scan/connect. `WMT_SOC.cfg` and `wifi.cfg` are
   staged in the initramfs but not parsed by the driver yet. See
   `docs/wifi-bringup.md` for the source-level plan and test contract.

The DT/binding node details (interrupt names, reg-names, whether CONNSYS
is a separate core node or folded into the wmac driver) may change once
the drivers are written; these patches are a boot-testable DT baseline,
not the final upstream shape.

Verification so far: the restored STP/WMT patches apply cleanly on top
of the main series and checkpatch --strict is clean on the modified
CONNSYS, EMI-helper and WFSYS patches. The WFSYS probe (`wifi/0001`) is
hardware-verified on the Advan X1 (`hif_on=0x00030001 host_csr=0x272f6006
hvr/fvr=0x00008a00 strap=0x100c0000 on_misc=0x00000000`, DMA pool
`0xbf000000` + 6 MiB). The `wifi/0002` RAM-code loader reached all five
regions and got `DOWNLOAD_CONFIG` ACKs for the three MCU regions on
hardware, then timed out on `WIFI_START`; `wifi/0003` added RX ring 0,
scatter pacing and timeout state dumps (tx_done 12/12,
`on_misc=0x4`, MCU counter 139230, no RX event, `RAM[0x77000]` varying
per boot); `wifi/0004` fixes the PDMA config bit (`force_tx_eof` vs
`pdma_addr_ext_en`) and its two boots still timed out on `WIFI_START`;
`wifi/0005` zeroes the PDA scatter header PQ ID and pings the ROM after
the scatter (boot pending). `consys/0009`,
`wifi/0002`..`wifi/0005` compile cleanly with the series config
(LLVM=1, W=1) and pass checkpatch --strict. Hardware
status: CONNSYS power/clock/reset/ROM-patch loading, BTIF, STP/WMT, HCI
init and BR/EDR discovery are verified on the Advan X1 (`dmesg-9`,
`dmesg-10`). Plasma Mobile's UI does not show Bluetooth; the transport
itself works from the shell (`bluetoothctl` scan finds devices, `btmon`
shows `Extended Inquiry Result`). Wi-Fi firmware download and the Wi-Fi
host path are not hardware-verified yet. This branch is WIP and not
LKML-ready.

# Bootloader and firmware-state dependence (Phase 2)

Base: pinned Linux v7.4-rc6 (`292ac9b693fa0ccb541abb54c60a8507507ce364`).
Audit only; no board is available, so every "breaks" statement below is
either what the patch/docs explicitly record or is marked
`UNKNOWN - needs board test`.

The boot chain is Loki-U-Boot (`README.md:38-41`); stock LK is chainloaded by
Loki.  The tree contains both **kernel-side compensation** and **assumed
bootloader state**.  Because the bootloader is controllable, the last column
states whether the fix belongs in the kernel or in U-Boot.

## Inventory

| # | Place (patch:line / tree:line) | Assumed bootloader or firmware state | What breaks on a cold boot with that state absent | Fix belongs in |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `patches/clk/0005-...:10-18` (six infracfg gates; 66M AP bus gate marked critical) | Bootloader leaves six gates enabled outside the clock framework; 66M AP peripheral bus gate is enabled in the vendor bring-up list/stock DT | The message says unused-clock cleanup must not gate the 66M bus; exact failure if the gate is off at cold boot is `UNKNOWN - needs board test` | Kernel clock data/flags (avoid relying on a pre-enabled gate) or U-Boot as bring-up policy |
| 2 | `patches/clk/0005-...:14-18` (thermal and UFS reset pairs) | Reset wiring/state cross-checked against bootloader/stock DT; UFS host owns resets once probed | Not stated; `UNKNOWN - needs board test` | Kernel (reset ownership) |
| 3 | `patches/arm64-dts/0004-...:6-7` (UART0 pinctrl) | Explicitly **does not** depend on bootloader pinmux; kernel applies UART0 RX/TX mux | No break expected; this is a de-dependence fix; board confirmation needed | Kernel (already done) |
| 4 | `patches/arm64-dts/0005-...:6-10,37-54` (ramoops at `0x48090000`) | Bootloader/Android ramoops window `0xe0000` at `0x48090000` (console `0x40000`, ftrace `0x1000`, pmsg `0x10000`, no ECC); confirmed via `/proc/cmdline`, `/proc/iomem`, `/sys/fs/pstore` | Kernel still reserves the range; if U-Boot uses a different window, pstore reads/writes the wrong memory; old logs are not carried across boots | Bootloader or kernel DT must agree on one window; decide in U-Boot |
| 5 | `patches/arm64-dts/0006-...:6-8,25-63` (reserved `spm_mem`, `md_c_smem`, `md_nc_smem`, `md1_rom`, `md_mem1`, `md_mem2`, `md1_drdi`, `md1_dsp`) | Bootloader loads and protects SPM, modem firmware and CCCI shared memory before Linux | If absent/unprotected, kernel could allocate over firmware; if firmware is not loaded, modem/SPM functionality is absent (no kernel consumer in this series) | U-Boot owns firmware loading/protection; kernel must keep the memory reserved |
| 6 | `patches/arm64-dts/0009-...:33-44` (UFS clock table) | Without `freq-table-hz`, host ran on clocks the bootloader left enabled; `clk_disable_unused` then gated them while IRQ was live, causing a synchronous external abort on `REG_INTERRUPT_STATUS` (`docs/kernel.md:121-126`) | If bootloader does not leave the gates enabled, UFS does not enumerate; the DT now gives the host ownership of all seven clocks | Kernel (freq-table fix is present); U-Boot must not be relied on for UFS clocks |
| 7 | `patches/arm64-dts/0010-...:6-9` (watchdog node) | Bootloader may leave TOPRGU watchdog enabled; kernel node lets watchdog driver probe and kick it | Documented: hardware watchdog resets the board shortly after boot if the node/driver is absent | Kernel (node present); U-Boot could also stop/disable the watchdog |
| 8 | `patches/display/0020-...:63-68` (head component background input) | Bootloader may leave the external background-colour input selected; a gated upstream block stalls the overlay | Kernel now forces internal background colour on the head component; if bootloader leaves external selected without the fix, undefined/gated stall (`UNKNOWN` exact symptom) | Kernel (already forced) / U-Boot can stop display |
| 9 | `patches/display/0021-...:6-10,159-...` (OVL relay/probe takeover) | Bootloader can hand over an active overlay scanout of its splash; driver stops the overlay at probe | If an active splash exists, kernel stops it; if bootloader leaves no active scanout, probe path has nothing to stop. Cold-boot safety is not board-tested | Kernel (probe stop) and/or U-Boot should stop its display before ExitBootServices |
| 10 | `patches/display/0027-...:132-169` (PHY locked-PLL handover) | Bootloader LK already programs and locks the DSI PLL at the panel rate; `mtk_mipi_tx_pll_already_locked()` trusts a matching locked PLL and skips reprogramming | If PLL is not locked, the driver falls through to its full PLL programming path (`:171-223`); cold-boot behavior of that path is `UNKNOWN - needs board test` | Kernel (fallback exists) / U-Boot may leave PHY initialized |
| 11 | `patches/display/0029-...:15,185,649-671,727-728,920` (DSI takeover) | Bootloader leaves DSI streaming in video mode; takeover stops stream, waits idle, masks/clears IRQs, resets engine and D-PHY | Documented symptom of inheriting streaming state: intermittent hang of first commit (`:655-660`). If state absent, code still writes stop/idle/reset; cold-boot confirmation is `UNKNOWN - needs board test` | Kernel (takeover) and/or U-Boot stop DSI |
| 12 | `patches/power/0004-...:6-10` (bq25890 VINDPM) | Bootloader leaves charger in relative-to-VREG VINDPM mode; quirk selects absolute VINDPM (4.3 V/5 V, 8.2 V/9 V PD) | Without absolute mode, charger throttles input on cable droop because relative VINDPM moves with VREG (documented in message); if bootloader already programs absolute mode, the default-off quirk can be dropped | U-Boot charger init or kernel quirk; decide policy |
| 13 | `patches/pwrap/0001-...:6-13,25-31,38-58` (skip `pwrap_init()` and watchdog-source writes on arbiter SoCs) | Arbiter SoCs rely on the bootloader-initialized PMIC wrapper; legacy `PWRAP_WRAP_EN/INIT_DONE2` path is skipped; watchdog-source registers absent (zero offset in old code) | Message says skipping avoids relying on bootloader and a zero-offset write; `pwrap/0003:17-19` says the wrapper "is already initialized by the bootloader, so the Linux init path that uses it does not run on this board." Cold boot without U-Boot wrapper init: PMIC/regulator access state is `UNKNOWN - needs board test` | U-Boot (keep wrapper/PMIC initialisation) and/or kernel implement WACS2 arbiter init; this is bootloader-owned state per the current tree |
| 14 | `patches/pwrap/0003-...:11-19` (MT6789 wrapper map) | Live values: `INIT_DONE2=1`, `TIMER_EN=3`, `INT_EN=0x180000`, `WACS2_RDATA=0x8441` (arbiter idle, `INIT_DONE1` set); running vendor kernel uses same map; priority mask from vendor BSP | Same as #13; if wrapper/PMIC is not pre-initialized, Linux does not run `pwrap_init()` on this SoC | U-Boot (initialise/validate) plus kernel handling if cold-boot required |
| 15 | `README.md:60-67`; `patches/scp/0002-...:318-325`; `patches/arm64-dts/0015-...:24-32,62-75`; `patches/arm64-dts/0016-...:62-75` | README says SCP, SPM, DPM and modem firmware is "loaded by Loki-U-Boot before the kernel starts"; SCP driver also requests `mediatek/mt6789/scp_rv55.bin` + `scp_rv55_dram.bin` via remoteproc and uses reserved `scp_mem` (`0xbf800000`, `0x600000`) and `scp_share_mem` (`0x8f000000`, `0x7a0000`); sensorhub uses `scp_share_mem` | Conflicting ownership: if U-Boot preloads/keeps SCP running while kernel remoteproc loads/starts it, double load/state corruption is possible; if firmware files are absent, `mtk_scp_rv55_probe()` fails with `missing main/DRAM firmware-name` (`scp/0002:321-325`); exact cold-boot symptom `UNKNOWN - needs board test` | Decide in U-Boot + kernel remoteproc handover (out of Phase 2 scope); do not assume kernel compensates |
| 16 | `patches/arm64-dts/0014-...:57-72`; `patches/touch/0001...:61,91`; `patches/touch/0002...:130,801`; `dts/mt6789-advan-x1.dts:1101` | Touch firmware `chipone/icnl9922c.bin` is a firmware-name property and kernel loads it (`request_firmware`); not a U-Boot-loaded state | If firmware file is missing from rootfs, touch probe/firmware upload fails; bootloader need not load it | Kernel/rootfs packaging (not U-Boot) |
| 17 | `patches/arm64-dts/0006-...:25-28`; `dts/mt6789-advan-x1.dts:76` (SPM/VREF `spm_mem` at `0x77ff0000`) | Reserved for SPM firmware loaded/protected by bootloader | Kernel reserves range; if U-Boot/SMP firmware not loaded, SPM functionality absent (no consumer in this series); collision avoided by `no-map` | U-Boot owns firmware; kernel reservation stays |
| 18 | Prerequisite firmware/reserved regions not loaded by kernel: SPM/DPM/modem regions (#5, #15, #17) | U-Boot loads SPM, DPM and modem firmware before Linux (`README.md:64-67`) | No kernel driver here consumes them; if absent, corresponding coprocessors do not run; no kernel error path in this tree | U-Boot |
| 19 | `patches/arm64-dts/0012-...` display nodes + `dts` panel/bias (`lcd_bias` TPS65132, `display_panel`) | Panel driver controls reset/regulators itself; `lcd_bias` has no `regulator-boot-on`; deferred TPS65132 "bootloader left bias disabled" workaround is **not** in the current series (`docs/kernel.md:155`) | Panel probe/prepare may fail if TPS65132 is not ready; the old tree's wakeup/retry workaround is deferred, so cold-boot behavior `UNKNOWN - needs board test` | Kernel panel/regulator driver; U-Boot can also leave bias in a known state |

## Places that deliberately remove bootloader dependence

- UART0 pinctrl (`arm64-dts/0004:6-7`) explicitly states it no longer depends
  on the bootloader pinmux.
- UFS clock table (`arm64-dts/0009:33-44`) transfers clock ownership to Linux.
- Watchdog node (`arm64-dts/0010:6-9`) lets Linux own/kick the watchdog.
- Touch firmware is loaded by the kernel (`touch/0002`), not preloaded by
  U-Boot.

## What remains bootloader-owned or undecided

1. SCP/SPM/DPM/modem firmware loading and SCP handover: `README.md:60-67` and
   `scp/0002`/`arm64-dts/0015` disagree on who loads/runs it.  This must be
   resolved between U-Boot and the kernel remoteproc driver.
2. pwrap/PMIC wrapper initialization on arbiter MT6789: Linux skips
   `pwrap_init()` and relies on the bootloader (`pwrap/0001`,
   `pwrap/0003:17-19`).  If a cold boot without that U-Boot state must work,
   the kernel needs a WACS2 init path; otherwise document it as a U-Boot
   prerequisite.
3. Display handover: PHY/DSI/OVL assume LK left a live display pipeline.
   Kernel takeover is implemented, but the fallback when the bootloader
   leaves everything off is not board-tested (`display/0027`, `0029`,
   `0021`, `0020`).
4. Charger VINDPM: kernel quirk compensates for bootloader-left relative
   mode (`power/0004`); decide whether U-Boot should set absolute VINDPM and
   the quirk be dropped.
5. TPS65132 bias and panel exit sequence are deferred items in
   `docs/kernel.md:155-156`, not currently in the series.

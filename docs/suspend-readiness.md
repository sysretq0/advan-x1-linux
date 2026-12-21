# Suspend / runtime-PM readiness inventory (Phase 2)

Read-only inventory of the tested series on pinned Linux v7.4-rc6
(`292ac9b693fa0ccb541abb54c60a8507507ce364`).  No suspend test was run and no
board is available; statements below are from code inspection and the
tree's own documentation.  Line citations prefixed "base" are from the pinned
v7.4-rc6 tree, not a newer tag.

## Per-driver and per-DTS-node inventory

| Driver / DTS node(s) | Suspend/resume or runtime PM in code | What it assumes / risks |
| :--- | :--- | :--- |
| **mmsys** (`mtk-mmsys.c`; `mmsys@14000000`, `power-domains = DISP`, `dts/mt6789.dtsi:638-646`) | No `dev_pm_ops` or `pm_runtime` calls in this driver; syscon/regmap platform driver. | Registers are assumed live while the DISP genpd is on.  The deferred cold-restore work (MMSYS MISC/SODI_REQ_MASK/EMI_REQ_CTL after DISP reset) is not in this series (`docs/kernel.md:154`). |
| **mutex** (`mtk-mutex.c`; `mutex@14001000`, `power-domains = DISP`, `dts/mt6789.dtsi:648-655`) | No PM callbacks/runtime PM; regmap based; `display/0001` adds only probe-deferral. | Assumes DISP domain retains mutex state; DSI0 `MOD0` restore (`need_dsi_mod`) is deferred (`docs/kernel.md:154`).  Interrupt/GCE event state is not suspended explicitly. |
| **ovl** (`mtk_disp_ovl.c`; `ovl0@14005000`, `power-domains = DISP`) | Base has `pm_runtime_enable()` at base `mtk_disp_ovl.c:645`; the MT6789 patch adds probe-time stop of an active overlay and relay/shadow quirks; no explicit runtime-suspend/resume callbacks. | Relies on DRM/component and DISP genpd.  Probe time `display/0021:159` assumes a bootloader splash may be scanning out; reset/power-cycle restore of relay/shadow settings is not evidenced. |
| **rdma** (`mtk_disp_rdma.c`; `rdma0@14007000`, `power-domains = DISP`) | Base `pm_runtime_enable()` at base `mtk_disp_rdma.c:361`; no explicit runtime callbacks added; `display/0022` adds soft-reset before reconfig and GMC golden settings. | Assumes the DISP domain and its clocks are restored by the DRM/component path.  RDMA reconfiguration after a domain power cycle (shadow bypass/`READ_WORK_REG`, golden thresholds) is **suspected** power-transition-sensitive but not board-tested. |
| **color** (`mtk_disp_color.c`; `color0@14009000`, DISP) | No PM callbacks/runtime PM in base or patch. | `display/0023` starts bypassed and relays frames; assumes block state is re-applied on atomic commit after domain resume; **suspected** need for cold-restore validation. |
| **ccorr** (`mtk_disp_ccorr.c`; `ccorr0@1400b000`, DISP) | No PM callbacks/runtime PM. | `display/0024` bypasses shadow/relays from config and switches to engine mode when CTM is set; domain-cycle state restore **suspected** untested. |
| **gamma** (`mtk_disp_gamma.c`; `gamma0@1400d000`, DISP) | No PM callbacks/runtime PM. | `display/0025` bypasses shadow/relay and uses 1024-entry 12-bit LUT; LUT/state after DISP domain power cycle **suspected** untested. |
| **aal** (`mtk_disp_aal.c`; `aal0@1400c000`, DISP) | No PM callbacks/runtime PM. | `display/0026` bypasses shadow and relays frames; cold-restore after DISP reset **suspected** untested. |
| **dither / postmask / dsc** (`dither0`, `postmask0`, `dsc0` DTS nodes; handled as DDP components in `mtk_ddp_comp.c`, not separate PM drivers) | No separate driver PM callbacks; component ops invoked by the DRM commit path. | Assumes DISP genpd/runtime state; DSC config is programmed per atomic commit (`display/0020`); no explicit suspend/resume restore. **Suspected** state-loss risk across domain cycles. |
| **dsi** (`mtk_dsi.c`; `dsi0@14013000`, DISP) | Series adds `pm_runtime_resume_and_get()` in `mtk_dsi_poweron()` (`display/0029:681`), `pm_runtime_put()` in poweroff (`:756,799`), `devm_pm_runtime_enable()` (`:894`), and keeps the device runtime-active across its powered lifetime; no `dev_pm_ops` in the driver; base DRM has `.prepare/.complete` (`base mtk_drm_drv.c:1245-1270`). | Assumes DRM's `drm_mode_config_helper_suspend/resume` and component runtime PM sequence; takeover path assumes bootloader-streaming state (`display/0029:655-671`).  DSI suspend/resume/DPMS cold-restore is explicitly listed as needing hardware validation (`docs/kernel.md:162`). |
| **phy** (`phy-mtk-mipi-dsi.c`, `phy-mtk-mipi-dsi-mt6789.c`, `phy-mipi-dphy.h`; `mipi_tx0` node) | No PM callbacks/runtime PM; clock enable/disable and `phy_power_on/off`; `display/0027` adds locked-PLL handover and submode interface. | Assumes bootloader-locked PLL is preserved if already at rate; fallback reprograms PLL (`display/0027:165-223`).  No suspend-resume callbacks; after DISP power cycle the PHY clock/state must be restored by the DSI/PHY path; **suspected** untested. |
| **iommu** (`mtk_iommu.c`; `disp_iommu@14016000`, DISP) | Runtime suspend/resume + late-system force-suspend/resume in base `mtk_iommu.c:1489-1563`; series fixes `reg->saved` tracking (`display/0004`) and adds MT6789 data (`display/0033`). | Assumes clock/register restore works even when `wr_len_ctrl` is 0; this is the one explicitly evidenced power-transition fix (`display/0004:1-25`).  Full s2idle still needs board validation. |
| **smi** (`mtk-smi.c`; `smi_common`, `larb0`, `larb1`, sub-commons; DISP) | Base larb/common PM ops at `base mtk-smi.c:726-760,973-1005`; series adds common-block init table for runtime resume (`display/0032:10-16`). | Message explicitly says the init table restores `L1LEN`, `M4U/FIFO` thresholds, `DCM` and `DUMMY` after the DISP power domain cycles (`display/0032:12-15`).  Only display larbs are modelled; full MT6789 SMI topology/ostd table is deferred (`docs/kernel.md:153`). |
| **pmdomain** (`mtk-pm-domains.c`, `mt6789-pm-domains.h`; `scpsys@10006000` / `spm`) | Generic MediaTek genpd driver; no MT6789-specific suspend callbacks; `pmdomain/0003` adds 15 domains, `0004` adds MFG supplies/bus protection. | Assumes genpd's domain power-on/off sequencing and the limited MFG fields present; full MT6789 PM-domain data (INFRACFG AXI chains, `ext_buck_iso`, MD active-wakeup, CONN policy) is deferred (`docs/kernel.md:152`).  Default-off domains need resume/wakeup validation. |
| **mailbox / GCE** (`mtk-cmdq-mailbox.c`; `gce@10228000`) | Base runtime/system PM and cmdq suspend/resume at `base mtk-cmdq-mailbox.c:382-428,788-791`; series adds only MT6789 platform data (`display/0034`). | Assumes GCE runtime resume restores registers and that GCE is powered when DRM/mutex/IOMMU callbacks resume.  `mtk_crtc.c` uses `pm_runtime_resume_and_get` on the mailbox device (`display/0020` additions); no MT6789-specific suspend test. |
| **i2c** (`i2c-mt65xx.c`; `i2c0/i2c5/i2c6`) | Base `NOIRQ_SYSTEM_SLEEP_PM_OPS` at `base i2c-mt65xx.c:1524-1556`; series adds MT6789 data and vbus-supply fix. | Assumes I2C controller/clock/PMIC rails are available during noirq resume; no MT6789-specific runtime PM added.  Touch/charger/gauge depend on I2C/SPI resume ordering. |
| **pwm / backlight** (`pwm-mtk-disp.c`, `disp_pwm0@1100e000`; `backlight_lcd` `pwm-backlight` `dts/mt6789-advan-x1.dts:116-122`) | No PM callbacks in `pwm-mtk-disp.c`; generic `pwm-backlight` has no MT6789-specific suspend handling; `display/0031` adds MT6789 data. | Assumes PWM clock/register state across DISP/clock cycles; deferred PWM double-buffer workaround notes brightness updates after DISP cycles need validation (`docs/kernel.md:157`).  **Suspected** power-transition risk. |
| **panel** (`panel-chipone-icnl9922c.c`; `display_panel`, `dts/mt6789-advan-x1.dts:1306-1320`) | No `dev_pm_ops`/runtime PM in the panel driver; panel uses DRM panel prepare/unprepare, reset GPIO and vsp/vsn regulators. | Assumes unprepare/prepare re-does reset/power sequencing on suspend/DPMS.  Panel exit sequence `0xac 0x0a 0x00` is deferred (`docs/kernel.md:156`), so real suspend/DPMS behavior is **suspected** untested. |
| **touch** (`chipone_icnl9922c.c`; `touchscreen@0`, `dts/mt6789-advan-x1.dts:1091-1106`) | No suspend/resume or runtime PM callbacks in the driver; uses SPI, IRQ, workqueues and firmware upload via DRM panel follower. | Assumes the SPI device and panel-shared reset/firmware remain valid across system suspend; no explicit suspend quiesce/work cancellation.  Suspend support is **missing**; board validation is required. |
| **charger** (`bq25890_charger.c`; `charger@6a`, `dts/mt6789-advan-x1.dts:1187-1208`) | Base system-sleep `bq25890_suspend/resume` (`base bq25890_charger.c:1588-1628`): disables ADC in suspend, reads state/re-enables ADC and notifies power supply in resume; no runtime PM. | Assumes I2C is usable during resume; quirk code (`VINDPM`, skip-reset, workqueue parent tracking) is not suspend-tested (`docs/submission.md` pre-send checklist).  Suspend path on SC89601A needs board boot/test. |
| **gauge** (`cw2217_battery.c`; `fuel-gauge@64`, `dts/mt6789-advan-x1.dts:1141-1166`) | No suspend/resume or runtime PM callbacks; I2C regmap reads. | Assumes battery gauge keeps state/power across suspend; no sleep entry/exit or cache restore.  Suspend support is **missing**; only probe/read path exists. |
| **pwrap** (`mtk-pmic-wrap.c`; `pwrap@10026000`, `dts/mt6789.dtsi:273-...`) | No PM callbacks/runtime PM; base driver has none; `pwrap/0001` skips `pwrap_init()` and watchdog writes on arbiter SoCs; `0003/0004` add MT6789/MT6366 data. | Assumes bootloader-initialized wrapper (`pwrap/0003:17-19`) and persistent PMIC wrapper state across suspend; no suspend/resume hooks.  PMIC regulators/keys depend on it; **suspected** requirement for a wrapper restore/suspend hook if the wrapper is reset. |
| **SCP / sensorhub** (`mtk_scp_rv55.c`, `mtk_scp_sensorhub.c`; `scp`, `scp_sensorhub` nodes) | Sensorhub has simple system-sleep `suspend/resume` sending notify mask/unmask (`sensorhub/0002:1057-1077`); SCP remoteproc driver has no suspend/resume/runtime PM ops. | Sensorhub assumes SCP firmware remains online across suspend; no SCP stop/restore sequence.  Conflict with U-Boot firmware handover remains (`docs/bootloader-dependence.md`). |
| **Other touched drivers** | `lvts_thermal.c` has `NOIRQ_SYSTEM_SLEEP_PM_OPS` (base `lvts_thermal.c:1570-1588,2203-2204`); `spi-mt65xx.c` has system/runtime PM (base `:1325,1369-1475`); `mtk-pmic-keys.c` has simple system PM (base `:265-281,420`); `pinctrl-mt6789.c` uses `pm_sleep_ptr(&mtk_paris_pinctrl_pm_ops)` (`pinctrl/0002:1379`, base mt8183 pattern `pinctrl-mt8183.c:580`); `mt6366_thermal.c`, `mt6358-efuse.c`, `mtk-regulator-coupler.c`, `leds-sgm3140.c`, `mtk-socinfo.c`, `mtk-mmsys.c`, `mtk-mutex.c` have no new PM callbacks. | LVTS/SPI/keys inherit base suspend handling; LVTS calibration/register restore after power cycle needs board validation.  Gauge/panel/touch/clock domain state remain the gaps. |

## Quirks and workarounds that look power-transition-related

| Quirk/workaround (source) | Evidenced or suspected | Evidence / note |
| :--- | :--- | :--- |
| IOMMU `reg->saved` restore fix (`display/0004:1-25`) | **evidence** | Message states every runtime resume returned early when `wr_len_ctrl == 0`, skipping `REG_MMU_PT_BASE_ADDR`/interrupt/control restore across power domain cycles/s2idle. |
| SMI common init table to restore `L1LEN`, thresholds, `DCM`, `DUMMY` after DISP domain cycles (`display/0032:10-16`) | **evidence** | Message explicitly ties it to runtime resume after the DISP domain cycles. |
| MFGCFG clock re-applies external CG/AXI bridge after MFG1 power-off (`clk/0008:3-9,99-103`) | **evidence** | Message/code comment says MFG1 power-off resets `MFG_TOP_CONFIG`; keep prepared across runtime suspend. |
| DSI runtime-PM get/put/keep-active lifetime and ULPS submode handover (`display/0029:681,756,799,894`; `display/0027:132-169`) | **evidence** (code/message); suspend behavior **suspected** | Runtime-PM changes and locked-PLL/bootloader handover are documented; cold-restore/DPMS validation is explicitly open (`docs/kernel.md:162`). |
| OVL relay mode/bootloader splash stop (`display/0021:6-10,159`), head background input forcing (`display/0020:63-68`), shadow bypass/relay across display blocks (`display/0020`–`0026`) | **evidence** of workaround; **suspected** power-transition dependence | Code/messages describe cold/reset handover and shadow/relay behavior; no suspend test exists. |
| Mutex/MMSYS cold-restore quirks (`MOD0 need_dsi_mod`, MISC/SODI_REQ_MASK/EMI_REQ_CTL) | **suspected** / deferred | Deferred item `docs/kernel.md:154`; not implemented in this series. |
| TPS65132 wakeup / bias defaults | **suspected** / deferred | Deferred item `docs/kernel.md:155`; bootloader-left bias state not handled in current series. |
| Panel exit sequence `0xac 0x0a 0x00` | **suspected** / deferred | Deferred item `docs/kernel.md:156`; needs suspend/DPMS hardware test. |
| PWM double-buffer workaround | **suspected** / deferred | Deferred item `docs/kernel.md:157`; brightness after DISP domain cycles untested. |
| DSI long-packet CMDQ sizing / DSI suspend-resume refinements | **suspected** / deferred | `docs/kernel.md:158,162`; hardware confirmation explicitly missing. |
| bq25890 charger suspend/resume plus VINDPM/skip-reset quirks | **evidence** of base suspend callbacks; quirks **suspected** untested | Base callbacks `base bq25890_charger.c:1588-1628`; unwind/skip-reset/VINDPM checklist items open (`docs/submission.md`). |
| Sensorhub suspend/resume notify mask (`sensorhub/0002:1057-1077`) | **evidence** (implemented) / SCP handover **suspected** | Sends `SCP_TO_SPM_REG` changes; assumes SCP online; bootloader handover unresolved. |
| pwrap skip init/watchdog on arbiter SoC (`pwrap/0001:6-13,25-58`) | **evidence** of bootloader dependence; suspend restore **suspected** | No suspend hooks; wrapper state assumed bootloader-init and persistent. |

## Smallest suspend scope (proposal, not implemented)

**Goal:** exercise the display device-suspend path without requiring full
system suspend or platform firmware support.

1. Configure a debug kernel with `CONFIG_SUSPEND=y`, `CONFIG_PM_SLEEP=y`,
   `CONFIG_PM_DEBUG=y`, `CONFIG_PM_SLEEP_DEBUG=y`
   (`base kernel/power/Kconfig:2,140,230,257-259`) and the existing display,
   IOMMU, SMI, GCE, I2C, SPI, LVTS and panel drivers.  Keep the debug UART
   console and a writable rootfs; `CONFIG_DPM_WATCHDOG` is optional
   (`base kernel/power/Kconfig:261-269`).
2. Boot to the Plasma Mobile desktop or a DRM test pattern so the full
   pipeline is active.  Set `/sys/power/pm_test` to `devices`
   (`base kernel/power/main.c:323-334` defines `devices`), then write
   `mem` to `/sys/power/state` (or use `/sys/power/pm_test` + suspend).
   This runs the device suspend/resume callbacks and aborts before
   processor/platform suspend; it is **not** a real s2idle test.
3. Capture serial/`dmesg` before and after, check `drm` commit/atomic errors,
   IOMMU faults, SMI/GCE timeouts, panel backlight and touch/charger probe
   state.  Repeat with the display off (`DPMS off`) and with a bootloader
   splash left active if testing takeover.

**Options needed:** `CONFIG_PM_SLEEP_DEBUG`, `CONFIG_PM_DEBUG`,
`CONFIG_SUSPEND`, `CONFIG_PM_SLEEP`, `CONFIG_DRM_MEDIATEK`,
`CONFIG_DRM_MEDIATEK_*` panel/DSI/DPHY options, `CONFIG_MTK_IOMMU`,
`CONFIG_MTK_SMI`, `CONFIG_MTK_CMDQ`, `CONFIG_I2C_MT65XX`,
`CONFIG_PWM_MTK_DISP`, `CONFIG_BACKLIGHT_PWM`, and the touch/charger/gauge
drivers under test; `CONFIG_DEBUG_KERNEL` is implied by `PM_DEBUG`.

**Missing for real s2idle (not established by this tree):**
- Full MT6789 PM-domain data (bus-protection chains, `ext_buck_iso`,
  MD/CONN wakeup/power policy) is deferred (`docs/kernel.md:152`); only the
  reduced 15-domain table is present.
- Full MT6789 SMI topology/ostd/throttle data is deferred (`docs/kernel.md:153`).
- Mutex/MMSYS cold-restore, DSI cold-restore/DPMS sequencing, panel exit
  sequence, TPS65132 wakeup/bias policy and PWM double-buffer workaround are
  deferred (`docs/kernel.md:154-157,162`).
- No suspend/resume implementation exists for `cw2217_battery.c`, touch
  `chipone_icnl9922c.c`, panel driver, pwrap, mmsys/mutex, PWM/backlight or
  the display DDP components; only base framework callbacks exist for
  DRM/IOMMU/SMI/GCE/I2C/SPI/LVTS/keys/charger/sensorhub.
- The SCP/SPM/DPM/modem firmware handover with Loki-U-Boot is unresolved
  (`docs/bootloader-dependence.md:15`), which blocks a reliable s2idle test
  of SCP-backed sensors.

## Recommendation: suspend testing before or after display rework

**Recommended: run the minimal `pm_test=devices` display-path matrix before
Phase 4, then repeat it after Phase 4.**  Evidence in the current tree:
`display/0029` already contains the DSI runtime-PM acquisition/put lifetime
(`display/0029:681,756,799,894`) and takeover/ULPS paths; `display/0004`
already carries the IOMMU restore fix for power-domain cycles; and
`display/0032` already restores SMI common state after DISP domain cycles.
Testing these now gives a baseline against the current quirks and isolates
whether any failure is in the existing display/IOMMU/SMI stack.  After the
Phase 4 rebuild (quirks default-off, split series, DTS last), the same matrix
must be repeated because dropping or reordering quirks changes the exact
power-transition behavior being measured.  This is a test-plan
recommendation only; no suspend code was changed.

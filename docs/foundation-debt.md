# Stable-foundation debt

Snapshot: `main`, base `a79543c10b20`, 21 series / 117 patches.
Hardware-verified blocks are listed in `README.md`; `pstore/ramoops` is
confirmed working (console-ramoops persists across reset).

## Runtime foundation debt

| Item | State | Approach / next test |
| :--- | :--- | :--- |
| USB data/OTG | Binding + DTS plumbing only; role switch/host/peripheral data not validated; `usb/0002` VBUS/session workaround removed | Exercise gadget enumeration, host mode, cable/orientation events, TCPM logs and T-PHY/VBUS state. Fix role-switch/VBUS through the mainline TCPC/TCPM + generic T-PHY path; no force workaround. Validate both roles and suspend/resume. |
| Display suspend/resume | Consistently fails to re-init after suspend (gray screen); boot works without `bl2_ext` display init or after full cold init, but is intermittent after `bl2_ext` display init | Trace resume: DISP/SMI/MM clocks, power-domain state, SMI-LARB sleep control and OVL `-22`. Add/test missing bus protection and power-domain restore ordering in the proper kernel path; no shadow bypass. Re-test repeated `s2idle` and screen on/off. Keep display init out of the production `bl2_ext` boot path. |
| CPU idle / suspend | Deeper shared idle states present; `pm_test=devices` and peripheral suspend/resume not validated | Disable deeper idle states one by one, run `pm_test=devices` phases, then full `s2idle` cycles with UFS, USB, touch, PMIC, charger and display. Keep only states that pass repeated cycles. |
| Power-domain bus protection | Missing bus protection / `ext_buck_iso` on some domains | Diff vendor SCPSYS protection tables against mainline `mtk-pm-domains` data; add missing bits and validate domain transitions plus suspend/resume. |
| Watchdog | Compatible + DT node only; timeout/reset and optional `reboot-mode` not hardware-validated | Use `/dev/watchdog` and `wdctl` to verify timeout/reset and clean stop on reboot; add `reboot-mode` only after basic behavior is confirmed. |
| pwrap bootloader dependency | Linux skips `pwrap_init()` on MT6789 and relies on bootloader-initialized wrapper | Establish the U-Boot/pwrap contract and test cold boot from an uninitialized wrapper; document the requirement or implement a WACS2 init path. |
| bq25890 error paths | Charging/PD works; probe-unwind/fault-injection paths untested | Use bind/unbind and a temporary fault-injection harness to fail probe/notifier paths; verify regulators, IRQs and power-supply notifiers unwind cleanly, then remove the injector. |

## Deferred / not in this tree

- SCP/sensorhub: previously hardware-verified, series removed pending handover
  cleanup.
- Modem: parked; no validated CCIF/data transport in this tree.
- Camera, MMC (no SD card owned), audio: not included.

## Upstream hygiene (after runtime foundation)

- Rerun the per-patch `bisect-build` workflow (`workflow_dispatch`, needs an
  authenticated trigger).
- Display patch splitting/code-debt items in `TODO.md`.
- Provenance, permissions and redistribution rights for vendor-derived files
  and initramfs firmware blobs.

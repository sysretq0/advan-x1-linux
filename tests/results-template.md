# Display quirk test results template
Fill one row per image and step. Use `docs/display-test-protocol.md` for the exact commands, capture rules, and the rule that failures in drivers without suspend callbacks (gauge, touch, panel, pwrap, PWM, mmsys, mutex, DDP) are data, not regressions.
## Per-image metadata
| image | series commit | U-Boot commit | bootloader display state | SCP firmware state | cold frame y/n | cold time s | capture method / files | tester/date |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| control |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q01 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q02 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q03 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q04 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q05 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q06 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q07 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q08 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q09 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q10 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q11 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q12 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q13 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q14 |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |
| Q-ALL |  |  | handed-over / off |  |  |  | ramoops/pstore + dmesg |  |

## Results
| image | step | result | symptom | dmesg lines | keep/drop verdict |
| :--- | :--- | :--- | :--- | :--- | :--- |
| control | S1 — cold boot to first stable frame |  |  |  |  |
| control | S2 — DPMS off/on x10 |  |  |  |  |
| control | S3 — 5-minute idle with screen on |  |  |  |  |
| control | S4 — blank/unblank via power key |  |  |  |  |
| control | S5 — blank/unblank via touch |  |  |  |  |
| control | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| control | S7 — capture close-out |  |  |  |  |
| Q01 | S1 — cold boot to first stable frame |  |  |  |  |
| Q01 | S2 — DPMS off/on x10 |  |  |  |  |
| Q01 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q01 | S4 — blank/unblank via power key |  |  |  |  |
| Q01 | S5 — blank/unblank via touch |  |  |  |  |
| Q01 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q01 | S7 — capture close-out |  |  |  |  |
| Q02 | S1 — cold boot to first stable frame |  |  |  |  |
| Q02 | S2 — DPMS off/on x10 |  |  |  |  |
| Q02 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q02 | S4 — blank/unblank via power key |  |  |  |  |
| Q02 | S5 — blank/unblank via touch |  |  |  |  |
| Q02 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q02 | S7 — capture close-out |  |  |  |  |
| Q03 | S1 — cold boot to first stable frame |  |  |  |  |
| Q03 | S2 — DPMS off/on x10 |  |  |  |  |
| Q03 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q03 | S4 — blank/unblank via power key |  |  |  |  |
| Q03 | S5 — blank/unblank via touch |  |  |  |  |
| Q03 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q03 | S7 — capture close-out |  |  |  |  |
| Q04 | S1 — cold boot to first stable frame |  |  |  |  |
| Q04 | S2 — DPMS off/on x10 |  |  |  |  |
| Q04 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q04 | S4 — blank/unblank via power key |  |  |  |  |
| Q04 | S5 — blank/unblank via touch |  |  |  |  |
| Q04 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q04 | S7 — capture close-out |  |  |  |  |
| Q05 | S1 — cold boot to first stable frame |  |  |  |  |
| Q05 | S2 — DPMS off/on x10 |  |  |  |  |
| Q05 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q05 | S4 — blank/unblank via power key |  |  |  |  |
| Q05 | S5 — blank/unblank via touch |  |  |  |  |
| Q05 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q05 | S7 — capture close-out |  |  |  |  |
| Q06 | S1 — cold boot to first stable frame |  |  |  |  |
| Q06 | S2 — DPMS off/on x10 |  |  |  |  |
| Q06 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q06 | S4 — blank/unblank via power key |  |  |  |  |
| Q06 | S5 — blank/unblank via touch |  |  |  |  |
| Q06 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q06 | S7 — capture close-out |  |  |  |  |
| Q07 | S1 — cold boot to first stable frame |  |  |  |  |
| Q07 | S2 — DPMS off/on x10 |  |  |  |  |
| Q07 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q07 | S4 — blank/unblank via power key |  |  |  |  |
| Q07 | S5 — blank/unblank via touch |  |  |  |  |
| Q07 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q07 | S7 — capture close-out |  |  |  |  |
| Q08 | S1 — cold boot to first stable frame |  |  |  |  |
| Q08 | S2 — DPMS off/on x10 |  |  |  |  |
| Q08 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q08 | S4 — blank/unblank via power key |  |  |  |  |
| Q08 | S5 — blank/unblank via touch |  |  |  |  |
| Q08 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q08 | S7 — capture close-out |  |  |  |  |
| Q09 | S1 — cold boot to first stable frame |  |  |  |  |
| Q09 | S2 — DPMS off/on x10 |  |  |  |  |
| Q09 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q09 | S4 — blank/unblank via power key |  |  |  |  |
| Q09 | S5 — blank/unblank via touch |  |  |  |  |
| Q09 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q09 | S7 — capture close-out |  |  |  |  |
| Q10 | S1 — cold boot to first stable frame |  |  |  |  |
| Q10 | S2 — DPMS off/on x10 |  |  |  |  |
| Q10 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q10 | S4 — blank/unblank via power key |  |  |  |  |
| Q10 | S5 — blank/unblank via touch |  |  |  |  |
| Q10 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q10 | S7 — capture close-out |  |  |  |  |
| Q11 | S1 — cold boot to first stable frame |  |  |  |  |
| Q11 | S2 — DPMS off/on x10 |  |  |  |  |
| Q11 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q11 | S4 — blank/unblank via power key |  |  |  |  |
| Q11 | S5 — blank/unblank via touch |  |  |  |  |
| Q11 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q11 | S7 — capture close-out |  |  |  |  |
| Q12 | S1 — cold boot to first stable frame |  |  |  |  |
| Q12 | S2 — DPMS off/on x10 |  |  |  |  |
| Q12 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q12 | S4 — blank/unblank via power key |  |  |  |  |
| Q12 | S5 — blank/unblank via touch |  |  |  |  |
| Q12 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q12 | S7 — capture close-out |  |  |  |  |
| Q13 | S1 — cold boot to first stable frame |  |  |  |  |
| Q13 | S2 — DPMS off/on x10 |  |  |  |  |
| Q13 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q13 | S4 — blank/unblank via power key |  |  |  |  |
| Q13 | S5 — blank/unblank via touch |  |  |  |  |
| Q13 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q13 | S7 — capture close-out |  |  |  |  |
| Q14 | S1 — cold boot to first stable frame |  |  |  |  |
| Q14 | S2 — DPMS off/on x10 |  |  |  |  |
| Q14 | S3 — 5-minute idle with screen on |  |  |  |  |
| Q14 | S4 — blank/unblank via power key |  |  |  |  |
| Q14 | S5 — blank/unblank via touch |  |  |  |  |
| Q14 | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q14 | S7 — capture close-out |  |  |  |  |
| Q-ALL | S1 — cold boot to first stable frame |  |  |  |  |
| Q-ALL | S2 — DPMS off/on x10 |  |  |  |  |
| Q-ALL | S3 — 5-minute idle with screen on |  |  |  |  |
| Q-ALL | S4 — blank/unblank via power key |  |  |  |  |
| Q-ALL | S5 — blank/unblank via touch |  |  |  |  |
| Q-ALL | S6 — pm_test=devices suspend/resume x3 with display active |  |  |  |  |
| Q-ALL | S7 — capture close-out |  |  |  |  |

## Verdict key
- `keep`: image behaved as control and the quirk being reverted is not needed for this path.
- `drop`: image reproduced the documented failure with the quirk removed, supporting the quirk for the tested state.
- `inconclusive`: result confounded by an unrelated missing driver/suspend callback or an unrecorded bootloader state; quote the evidence.

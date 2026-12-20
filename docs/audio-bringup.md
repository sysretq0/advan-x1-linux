# Advan X1 (MT6789) mainline audio bring-up

## Current status (`bringup/audio` boot)

The 9-patch `patches/audio/` series plus `maintainers/0002` boots on the Advan
X1. The boot log shows all kernel audio components probing and binding:

```
fs1599 2-0034: FourSemi FS1599 detected (id=0x0021 rev=0x24a1)
mt6358-sound mt6358-sound: mt6358_platform_driver_probe(), dev name mt6358-sound
mt8186-audio 11210000.audio-controller: no reserved memory found, pre-allocating buffers instead
mt8186-audio 11210000.audio-controller: mtk_afe_combine_sub_dai(), num of dai 41
input: mt6789-mt6366 Headset Jack as /devices/platform/sound/sound/card0/input3
ALSA device list:
  #0: mt6789-mt6366
```

The first userspace playback attempt (PipeWire opening `Playback_1`) then
failed with:

```
Playback_1: ASoC: no backend DAIs enabled for Playback_1, possibly missing ALSA mixer-based routing or UCM profile
```

The kernel side probed cleanly; the failure is the missing ALSA mixer-based
routing profile on the test rootfs. The MediaTek AFE mixer switches
(`ADDA_DL_CH1 DL1_CH1 Switch`, `ADDA_DL_CH2 DL1_CH2 Switch`, ...) and the
MT6366 codec muxes default off, so no DAPM path connects `DL1` to `ADDA`
until userspace enables them. As with the upstream MT8186/MT6366 machine
driver, the card expects a UCM profile instead of hardwiring those switches
in the machine driver.

Install the HiFi UCM2 profile from `tools/ucm2/MediaTek/mt6789-mt6366/`
(see `tools/ucm2/README.md`) and optionally the PipeWire drop-ins under
`tools/pipewire/`. `Lineout Volume` is capped at 8 (-200 mB) in the profile
for FS1599 speaker protection; see
[`docs/audio-speaker-protection.md`](audio-speaker-protection.md).

## Verified and pending

- Verified from the hardware boot log: FS1599 detection (id `0x0021`, rev
  `0x24a1` on `i2c6@0x34`), `mt6358-sound` codec probe, MT6789 AFE probe with
  41 DAIs, `mt6789-mt6366` card0 registration and the ACCDET `Headset Jack`
  input device.
- Pending on this branch: end-to-end speaker/headphone/capture playback with
  the UCM2 profile installed, headset button/insertion checks, AFE restore
  across system sleep (`audio/0008`), and `dt_binding_check`/`dtbs_check`
  for the new audio bindings and `audio/0009`.
- The predecessor stack had playback and headset controls working with the
  same UCM routing; its HiFi profile is ported here unchanged.

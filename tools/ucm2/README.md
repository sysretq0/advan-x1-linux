# ALSA UCM2 profile for the Advan X1 sound card

The `mt6789-mt6366` ASoC sound card uses Dynamic PCM (DPCM). The MediaTek AFE
mixer switches (`ADDA_DL_CH1 DL1_CH1 Switch`, `ADDA_DL_CH2 DL1_CH2 Switch`,
etc.) and the MT6366 codec muxes are off after boot, so opening `Playback_1`
without a routing profile fails with:

```
ASoC: no backend DAIs enabled for Playback_1, possibly missing ALSA mixer-based routing or UCM profile
```

This UCM2 profile enables the DL1/UL1 path and routes:

- **Speaker:** `DL1` (`hw:CardId,0`) -> `ADDA` -> MT6366 `LOL` (`LINEOUT L`)
  -> FourSemi FS1599 on `i2c6@0x34`.
- **Headphones:** `DL1` -> `ADDA` -> MT6366 `HPL`/`HPR`, switched through the
  `Headphone Jack` control from `mt6358-accdet`.
- **Earpiece:** `DL1` -> `ADDA` -> MT6366 `RCV` (`Receiver`).
- **Internal Mic:** `AIN0` -> MT6366 `PGA`/`ADC` -> `ADDA_UL` -> `UL1`
  (`hw:CardId,3`).
- **Headset Mic:** `AIN1` -> MT6366 `PGA`/`ADC` -> `ADDA_UL` -> `UL1`,
  switched through the `Headset Mic Jack` control from `mt6358-accdet`.

`Lineout Volume` is capped at 8 (-200 mB) in both the verb and the Speaker
device because the FS1599 driver applies a fixed nominal 8-ohm profile; see
[`docs/audio-speaker-protection.md`](../../docs/audio-speaker-protection.md).

The modem `PCM 2` / `Hostless_Speech` voice-call crossbar and its `VoiceCall`
profile are not part of this branch; add them with the CCCI/modem series.

## Install

```sh
install -d /usr/share/alsa/ucm2/MediaTek/mt6789-mt6366 \
           /usr/share/alsa/ucm2/conf.d/mt6789-mt6366
install -m 644 MediaTek/mt6789-mt6366/mt6789-mt6366.conf \
               MediaTek/mt6789-mt6366/HiFi.conf \
               /usr/share/alsa/ucm2/MediaTek/mt6789-mt6366/
ln -sf ../../MediaTek/mt6789-mt6366/mt6789-mt6366.conf \
       /usr/share/alsa/ucm2/conf.d/mt6789-mt6366/mt6789-mt6366.conf
```

Verify with `alsaucm -c mt6789-mt6366 list _verbs` and
`alsaucm -c mt6789-mt6366 set _verb HiFi`; PipeWire/WirePlumber should then
use the built-in `HiFi` verb for the card.

The optional PipeWire latency drop-ins from the predecessor stack can be
installed from the repository root:

```sh
install -Dm 644 tools/pipewire/wireplumber/50-mt6789-alsa.conf \
    /etc/wireplumber/wireplumber.conf.d/50-mt6789-alsa.conf
install -Dm 644 tools/pipewire/pipewire-pulse/50-mt6789-latency.conf \
    /etc/pipewire/pipewire-pulse.conf.d/50-mt6789-latency.conf
```

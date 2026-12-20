# MT6789 device-tree snapshot

`mt6789.dtsi` and `mt6789-advan-x1.dts` are the final device-tree files
reached by applying `patches/series` to Linux 7.4 (`v7.4`,
`87b69755cfd30f028f8f8822a7f1ea88036f7d88`).

The authoritative copy lives in the applied kernel tree under
`arch/arm64/boot/dts/mediatek/`; this directory is a tracked snapshot kept
in sync with the series so the board and SoC description can be reviewed
without applying the patches.  Regenerate it after changing any DTS patch:

```sh
cp <applied-tree>/arch/arm64/boot/dts/mediatek/mt6789.dtsi dts/
cp <applied-tree>/arch/arm64/boot/dts/mediatek/mt6789-advan-x1.dts dts/
```

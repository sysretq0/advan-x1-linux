# MT6789 device-tree snapshot

`mt6789.dtsi` and `mt6789-advan-x1.dts` are the final device-tree files
reached by applying `patches/series` to the mainline commit recorded in
`BASE` (`a79543c10b2022bbe6bc557a4c2f945f3b959e9e`).

The authoritative copy lives in the applied kernel tree under
`arch/arm64/boot/dts/mediatek/`; this directory is a tracked snapshot kept
in sync with the series so the board and SoC description can be reviewed
without applying the patches.  Regenerate it after changing any DTS patch:

```sh
cp <applied-tree>/arch/arm64/boot/dts/mediatek/mt6789.dtsi dts/
cp <applied-tree>/arch/arm64/boot/dts/mediatek/mt6789-advan-x1.dts dts/
```

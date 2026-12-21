import argparse
import os
import re
import subprocess
import sys

TREE = None

def run(cmd, check=True):
    r = subprocess.run(cmd, cwd=TREE, text=True, capture_output=True)
    if check and r.returncode:
        raise RuntimeError(f'{cmd}: {r.stderr}')
    return r.stdout

def read(f):
    return open(os.path.join(TREE, f)).read()

def write(f, s):
    open(os.path.join(TREE, f), 'w').write(s)

def rep(s, old, new, count=1):
    if s.count(old) != count:
        raise AssertionError(f'expected {count} occurrences, got {s.count(old)}: {old[:80]!r}')
    return s.replace(old, new)

def base_func(path, sig):
    text = run(['git', 'show', '292ac9b693fa:' + path])
    # capture function starting at sig up to matching closing brace at column 0
    i = text.index(sig)
    j = text.index('\n}\n', i) + 3
    return text[i:j]

def q01():
    f = 'drivers/gpu/drm/mediatek/mtk_crtc.c'
    s = read(f)
    old = '''\t\t/*
\t\t * The head component has no upstream block to take its
\t\t * background colour from, but the bootloader may leave the
\t\t * external background colour input selected; a gated
\t\t * upstream block then stalls the overlay. Force the
\t\t * internal background colour on the head and only select
\t\t * the input for the second component.
\t\t */
\t\tif (i == 0)
\t\t\tmtk_ddp_comp_bgclr_in_off(comp);
\t\telse if (i == 1)
\t\t\tmtk_ddp_comp_bgclr_in_on(comp);
'''
    new = '''\t\tif (i == 1)
\t\t\tmtk_ddp_comp_bgclr_in_on(comp);
'''
    write(f, rep(s, old, new))

def q02():
    f = 'drivers/gpu/drm/mediatek/mtk_ddp_comp.c'
    s = read(f)
    s = rep(s, '''\tif (priv->quirks && priv->quirks->need_obuf_sw &&
\t    pic_width < DSC_OBUF_SW_MAX_WIDTH)
\t\tmtk_ddp_write_relaxed(cmdq_pkt, DSC_OBUF_SW_VAL, &priv->cmdq_reg,
\t\t\t\t      priv->regs, DISP_REG_DSC_OBUF);

''', '')
    s = rep(s, '''\tif (priv->dsc)
\t\tmtk_ddp_write_mask(NULL, DSC_FORCE_COMMIT, &priv->cmdq_reg,
\t\t\t\t   priv->regs, DISP_REG_DSC_SHADOW,
\t\t\t\t   DSC_FORCE_COMMIT);

''', '')
    write(f, s)

def q03():
    f = 'drivers/gpu/drm/mediatek/mtk_ddp_comp.c'
    s = read(f)
    s = rep(s, '''\tif (priv->quirks && priv->quirks->dither_bypass_shadow)
\t\tmtk_ddp_write_mask(cmdq_pkt, DITHER_BYPASS_SHADOW,
\t\t\t\t   &priv->cmdq_reg, priv->regs,
\t\t\t\t   DISP_REG_DITHER_SHADOW,
\t\t\t\t   DITHER_BYPASS_SHADOW);

''', '')
    start = s.index('\tif (priv->quirks && priv->quirks->postmask_dram_mode) {')
    end = s.index('\n\t}\n', start) + 4  # include closing brace and blank line? check
    # find end of if block by matching brace
    depth = 0
    i = start
    while i < len(s):
        if s[i] == '{':
            depth += 1
        elif s[i] == '}':
            depth -= 1
            if depth == 0:
                end = i + 1
                break
        i += 1
    # include following newline
    while end < len(s) and s[end] == '\n':
        end += 1
    s = s[:start] + s[end:]
    write(f, s)

def q04():
    f = 'drivers/gpu/drm/mediatek/mtk_disp_ovl.c'
    s = read(f)
    # restore start function to base
    old_start = base_func(f, 'void mtk_ovl_start(struct device *dev)')
    new_start = s[s.index('void mtk_ovl_start(struct device *dev)'):]
    new_start = new_start[:new_start.index('\n}\n') + 3]
    s = rep(s, new_start, old_start)
    # restore stop writel
    s = rep(s, '''\twritel_relaxed(ovl->data->bypass_shadow ? DISP_OVL_BYPASS_SHADOW : 0x0,
\t\t       ovl->regs + DISP_REG_OVL_EN);''', '''\twritel_relaxed(0x0, ovl->regs + DISP_REG_OVL_EN);''')
    # remove config bypass block
    s = rep(s, '''\tif (ovl->data->bypass_shadow)
\t\tmtk_ddp_write_mask(cmdq_pkt, DISP_OVL_BYPASS_SHADOW,
\t\t\t\t   &ovl->cmdq_reg, ovl->regs,
\t\t\t\t   DISP_REG_OVL_EN, DISP_OVL_BYPASS_SHADOW);

''', '')
    # remove probe block
    start = s.index('\t/*\n\t * The bootloader can hand over an active overlay scanout')
    end = s.index('\tret = devm_request_irq', start)
    s = s[:start] + s[end:]
    # remove golden static and set data flags false/NULL
    s = rep(s, '''static const struct mtk_ovl_rdma_golden mt6789_ovl_rdma_golden = {
\t.gmc = 0x03ff03ff,
\t.fifo_ctrl = 0x01200000,
\t.gdrdy_prd = 0xffffffff,
};

''', '')
    s = rep(s, '''\t.force_relay_mode = true,
\t.bypass_shadow = true,
\t.rdma_golden = &mt6789_ovl_rdma_golden,
''', '')
    write(f, s)

def q05():
    f = 'drivers/gpu/drm/mediatek/mtk_disp_rdma.c'
    s = read(f)
    # remove bypass_shadow block
    start = s.index('\tif (rdma->data->bypass_shadow) {')
    depth = 0; i = start
    while i < len(s):
        if s[i] == '{': depth += 1
        elif s[i] == '}':
            depth -= 1
            if depth == 0:
                end = i + 1; break
        i += 1
    while end < len(s) and s[end] == '\n': end += 1
    s = s[:start] + s[end:]
    # restore threshold
    s = rep(s, '''\t * the threshold will not overflow.  In video mode the vendor
\t * driver programs a zero output threshold instead, so the RDMA
\t * starts forwarding bytes as soon as they arrive.
\t */
''', '''\t * the threshold will not overflow
\t */
''')
    s = re.sub(r'threshold = rdma->data->zero_fifo_threshold \? 0 :\n\s+rdma_fifo_size \* 7 / 10;', 'threshold = rdma_fifo_size * 7 / 10;', s)
    # remove golden block
    start = s.index('\tif (rdma->data->pre_ultra_low_us) {')
    depth = 0; i = start
    while i < len(s):
        if s[i] == '{': depth += 1
        elif s[i] == '}':
            depth -= 1
            if depth == 0:
                end = i + 1; break
        i += 1
    while end < len(s) and s[end] == '\n': end += 1
    s = s[:start] + s[end:]
    # remove quirk data init lines except pixel_10bit
    s = rep(s, '''\t.fifo_size = 48992,
\t.pixel_10bit = true,
\t.bypass_shadow = true,
\t.zero_fifo_threshold = true,
\t.pre_ultra_low_us = 250,
\t.pre_ultra_high_us = 260,
\t.ultra_low_us = 230,
''', '''\t.fifo_size = 48992,
\t.pixel_10bit = true,
''')
    write(f, s)

def q06():
    # color
    f = 'drivers/gpu/drm/mediatek/mtk_disp_color.c'; s = read(f)
    s = rep(s, '''\tif (color->data->bypass_shadow)
\t\tmtk_ddp_write_mask(cmdq_pkt, COLOR_BYPASS_SHADOW,
\t\t\t\t   &color->cmdq_reg, color->regs,
\t\t\t\t   DISP_COLOR_SHADOW_CTRL(color),
\t\t\t\t   COLOR_BYPASS_SHADOW);

''', '')
    s = rep(s, '''\tif (color->data->bypass_mode) {
\t\twritel(0x0, color->regs + DISP_COLOR_CM1_EN(color));
\t\twritel(0x0, color->regs + DISP_COLOR_CM2_EN(color));
\t\twritel(COLOR_START | COLOR_OUT_SEL,
\t\t       color->regs + DISP_COLOR_START(color));
\t} else {
\t\twritel(COLOR_START, color->regs + DISP_COLOR_START(color));
\t}''', '''\twritel(0x1, color->regs + DISP_COLOR_START(color));''')
    s = rep(s, '''\t.color_offset = DISP_COLOR_START_MT6789,
\t.bypass_mode = true,
\t.bypass_shadow = true,
''', '''\t.color_offset = DISP_COLOR_START_MT6789,
''')
    write(f, s)
    # ccorr
    f = 'drivers/gpu/drm/mediatek/mtk_disp_ccorr.c'; s = read(f)
    s = rep(s, '''\tif (ccorr->data->bypass_shadow)
\t\tmtk_ddp_write_mask(cmdq_pkt, CCORR_BYPASS_SHADOW,
\t\t\t\t   &ccorr->cmdq_reg, ccorr->regs,
\t\t\t\t   DISP_CCORR_SHADOW, CCORR_BYPASS_SHADOW);

''', '')
    s, n = re.subn(r'\tmtk_ddp_write\(cmdq_pkt,\n\t\t      ccorr->data->bypass_shadow \? CCORR_RELAY_MODE :\n\s+CCORR_ENGINE_EN,\n\t\t      &ccorr->cmdq_reg, ccorr->regs, DISP_CCORR_CFG\);',
                   '\tmtk_ddp_write(cmdq_pkt, CCORR_ENGINE_EN, &ccorr->cmdq_reg, ccorr->regs,\n\t\t      DISP_CCORR_CFG);', s)
    assert n == 1
    s = rep(s, '''\tif (!blob) {
\t\tif (ccorr->data->bypass_shadow)
\t\t\tmtk_ddp_write(cmdq_pkt, CCORR_RELAY_MODE,
\t\t\t\t      &ccorr->cmdq_reg, ccorr->regs,
\t\t\t\t      DISP_CCORR_CFG);
\t\treturn;
\t}''', '''\tif (!blob)
\t\treturn;''')
    s = rep(s, '''\tif (ccorr->data->bypass_shadow)
\t\tmtk_ddp_write(cmdq_pkt, CCORR_ENGINE_EN, &ccorr->cmdq_reg,
\t\t\t      ccorr->regs, DISP_CCORR_CFG);
''', '')
    s = rep(s, '''\t/* live identity CTM coefficient 0x800 = 1.0 with 11 fractional bits */
\t.matrix_bits = 11,
\t.bypass_shadow = true,
''', '''\t/* live identity CTM coefficient 0x800 = 1.0 with 11 fractional bits */
\t.matrix_bits = 11,
''')
    write(f, s)
    # gamma relay default
    f = 'drivers/gpu/drm/mediatek/mtk_disp_gamma.c'; s = read(f)
    s = rep(s, '''\telse if (gamma->data && gamma->data->relay_default)
\t\tmtk_ddp_write(cmdq_pkt, GAMMA_RELAY_MODE, &gamma->cmdq_reg,
\t\t\t      gamma->regs, DISP_GAMMA_CFG);
''', '')
    s = rep(s, '''\t.lut_size = 1024,
\t.relay_default = true,
''', '''\t.lut_size = 1024,
''')
    write(f, s)
    # aal
    f = 'drivers/gpu/drm/mediatek/mtk_disp_aal.c'; s = read(f)
    s = rep(s, '''\tif (aal->data && aal->data->bypass_shadow) {
\t\tmtk_ddp_write_mask(cmdq_pkt, AAL_BYPASS_SHADOW,
\t\t\t\t   &aal->cmdq_reg, aal->regs,
\t\t\t\t   DISP_AAL_SHADOW_CTRL, AAL_BYPASS_SHADOW);
\t\tmtk_ddp_write_mask(cmdq_pkt, AAL_RELAY_MODE,
\t\t\t\t   &aal->cmdq_reg, aal->regs,
\t\t\t\t   DISP_AAL_CFG, AAL_RELAY_MODE);
\t}

''', '')
    s = rep(s, '''static const struct mtk_disp_aal_data mt6789_aal_driver_data = {
\t.bypass_shadow = true,
};''', '''static const struct mtk_disp_aal_data mt6789_aal_driver_data = {
};''')
    write(f, s)

def q07():
    f = 'drivers/gpu/drm/mediatek/mtk_dsi.c'; s = read(f)
    # remove takeover function only (leave link_pixel_clock and its comment)
    start = s.index('static void mtk_dsi_takeover(struct mtk_dsi *dsi)')
    end = s.index('\n}\n', start) + 3
    while end < len(s) and s[end] == '\n': end += 1
    s = s[:start] + s[end:]
    s = rep(s, '''\tif (dsi->driver_data->takeover_from_bootloader)
\t\tmtk_dsi_takeover(dsi);
''', '')
    s = rep(s, '''\t.takeover_from_bootloader = true,
''', '')
    write(f, s)

def q08():
    f = 'drivers/gpu/drm/mediatek/mtk_dsi.c'; s = read(f)
    # restore lane_ready body to base
    b = base_func(f, 'static void mtk_dsi_lane_ready(struct mtk_dsi *dsi)')
    start = s.index('static void mtk_dsi_lane_ready(struct mtk_dsi *dsi)')
    end = s.index('\n}\n', start) + 3
    s = s[:start] + b + s[end:]
    # restore poweroff ULPS branch
    pat = r'\tif \(dsi->driver_data->need_sleepout_ulps\) \{.*?\n\t\} else \{\n\t\tmtk_dsi_lane0_ulp_mode_enter\(dsi\);\n\t\tmtk_dsi_clk_ulp_mode_enter\(dsi\);\n\t\}'
    s, n = re.subn(pat, '\tmtk_dsi_lane0_ulp_mode_enter(dsi);\n\tmtk_dsi_clk_ulp_mode_enter(dsi);', s, flags=re.S)
    assert n == 1, n
    s = rep(s, '''\t.need_sleepout_ulps = true,
''', '')
    write(f, s)

def q09():
    f = 'drivers/gpu/drm/mediatek/mtk_dsi.c'; s = read(f)
    # restore phy_timconfig from base
    b = base_func(f, 'static void mtk_dsi_phy_timconfig(struct mtk_dsi *dsi)')
    start = s.index('static void mtk_dsi_phy_timconfig(struct mtk_dsi *dsi)')
    end = s.index('\n}\n', start) + 3
    s = s[:start] + b + s[end:]
    # restore enable
    b = base_func(f, 'static void mtk_dsi_enable(struct mtk_dsi *dsi)')
    start = s.index('static void mtk_dsi_enable(struct mtk_dsi *dsi)')
    end = s.index('\n}\n', start) + 3
    s = s[:start] + b + s[end:]
    # restore rxtx_control
    b = base_func(f, 'static void mtk_dsi_rxtx_control(struct mtk_dsi *dsi)')
    start = s.index('static void mtk_dsi_rxtx_control(struct mtk_dsi *dsi)')
    end = s.index('\n}\n', start) + 3
    s = s[:start] + b + s[end:]
    # restore switch_to_cmd_mode
    b = base_func(f, 'static s32 mtk_dsi_switch_to_cmd_mode(struct mtk_dsi *dsi, u8 irq_flag, u32 t)')
    start = s.index('static s32 mtk_dsi_switch_to_cmd_mode')
    end = s.index('\n}\n', start) + 3
    s = s[:start] + b + s[end:]
    # restore host_send_cmd
    b = base_func(f, 'static ssize_t mtk_dsi_host_send_cmd(struct mtk_dsi *dsi,\n\t\t\t\t     const struct mipi_dsi_msg *msg, u8 flag)')
    start = s.index('static ssize_t mtk_dsi_host_send_cmd')
    end = s.index('\n}\n', start) + 3
    s = s[:start] + b + s[end:]
    # poweron: restore shadow write and remove set_cmd_mode
    s = rep(s, '''\tmtk_dsi_reset_engine(dsi);
\tmtk_dsi_set_cmd_mode(dsi);
\tmtk_dsi_phy_timconfig(dsi);''', '''\tmtk_dsi_reset_engine(dsi);
\tmtk_dsi_phy_timconfig(dsi);''')
    old_shadow = '''\tif (dsi->driver_data->has_shadow_ctl) {
\t\tu32 shadow = FORCE_COMMIT | BYPASS_SHADOW;

\t\t/*
\t\t * MT6789 bypasses the shadow registers and reads back the
\t\t * working set instead of force-committing, matching the
\t\t * vendor driver's shadow programming for this SoC.
\t\t */
\t\tif (dsi->driver_data->shadow_read_working)
\t\t\tshadow = BYPASS_SHADOW | READ_WORKING;
\t\twritel(shadow, dsi->regs + dsi->driver_data->reg_shadow_dbg_off);
\t}'''
    new_shadow = '''\tif (dsi->driver_data->has_shadow_ctl)
\t\twritel(FORCE_COMMIT | BYPASS_SHADOW,
\t\t       dsi->regs + dsi->driver_data->reg_shadow_dbg_off);'''
    s = rep(s, old_shadow, new_shadow)
    # remove quirk data initializer lines
    for line in [
        '\t.need_wait_fifo = true,\n',
        '\t.mm_rst_sel = true,\n',
        '\t.mt6789_dphy_timing = true,\n',
        '\t.disable_video_eot = true,\n',
        '\t.wm_conti = true,\n',
        '\t.poll_for_idle = true,\n',
        '\t.shadow_read_working = true,\n',
    ]:
        s = rep(s, line, '')
    write(f, s)

def q10():
    f = 'drivers/phy/mediatek/phy-mtk-mipi-dsi-mt6789.c'; s = read(f)
    # remove locked PLL function + comment
    start = s.index('/*\n * The bootloader (LK) already programs')
    end = s.index('\n}\n', s.index('static bool mtk_mipi_tx_pll_already_locked')) + 3
    while end < len(s) and s[end] == '\n': end += 1
    s = s[:start] + s[end:]
    s = rep(s, '''\tif (mtk_mipi_tx_pll_already_locked(mipi_tx)) {
\t\tdev_dbg(mipi_tx->dev, "pll already locked at %u bps\\n",
\t\t\tmipi_tx->data_rate);
\t\treturn 0;
\t}

''', '')
    s = s.replace('udelay(DSI_PHY_BG_SETTLE_US);',
                  'usleep_range(DSI_PHY_BG_SETTLE_US, DSI_PHY_BG_SETTLE_US + 100);')
    s = s.replace('udelay(DSI_PHY_PLL_SETTLE_US);',
                  'usleep_range(DSI_PHY_PLL_SETTLE_US, DSI_PHY_PLL_SETTLE_US + 100);')
    write(f, s)

def q11():
    f = 'drivers/iommu/mtk_iommu.c'
    s = read(f)
    s = rep(s, '\tbool\t\t\tsaved;\n', '')
    s = rep(s, '\tbool has_dom = false;\n', '')
    s = rep(s, '''\t\treg->ivrp_paddr[i] = readl_relaxed(base + REG_MMU_IVRP_PADDR);
\t\tif (data->bank[i].m4u_dom)
\t\t\thas_dom = true;
\t} while (++i < data->plat_data->banks_num);
\treg->saved = has_dom;
''', '''\t\treg->ivrp_paddr[i] = readl_relaxed(base + REG_MMU_IVRP_PADDR);
\t} while (++i < data->plat_data->banks_num);
''')
    s = rep(s, '''\t/*
\t * Upon first resume before any bank has been initialized and suspended,
\t * only enable the clk and return, since the values of the registers are
\t * not yet saved. Do not key on reg->wr_len_ctrl, which may be 0 after
\t * WR_THROT_EN clears F_MMU_WR_THROT_DIS_MASK on MT6789.
\t */
\tif (!reg->saved)
''', '''\t/*
\t * Uppon first resume, only enable the clk and return, since the values of the
\t * registers are not yet set.
\t */
\tif (!reg->wr_len_ctrl)
''')
    write(f, s)

def q12():
    f = 'drivers/memory/mtk-smi.c'; s = read(f)
    s = rep(s, '''\t.config_port                = mtk_smi_larb_config_port_gen2_general,
\t.larb_direct_to_common_mask = BIT(3) | BIT(5) | BIT(6) | BIT(8) |
\t\t\t\t      BIT(10) | BIT(11) | BIT(12) | BIT(15) |
\t\t\t\t      BIT(18) | BIT(19) | BIT(21) | BIT(22),
''', '''\t.config_port                = mtk_smi_larb_config_port_gen2_general,
''')
    s = rep(s, '''static const struct mtk_smi_reg_pair mtk_smi_common_mt6789_init[SMI_COMMON_INIT_REGS_NR] = {
\t{SMI_L1LEN, 0xb},
\t{SMI_M4U_TH, 0xe100e10},
\t{SMI_FIFO_TH1, 0x90a090a},
\t{SMI_FIFO_TH2, 0x506090a},
\t{SMI_DCM, 0x4f1},
\t{SMI_DUMMY, 0x1},
};

''', '')
    s = rep(s, '''\t.bus_sel  = F_MMU1_LARB(1) | F_MMU1_LARB(2) | F_MMU1_LARB(4) |
\t\t    F_MMU1_LARB(5) | F_MMU1_LARB(7),
\t.init     = mtk_smi_common_mt6789_init,
''', '''\t.bus_sel  = F_MMU1_LARB(1) | F_MMU1_LARB(2) | F_MMU1_LARB(4) |
\t\t    F_MMU1_LARB(5) | F_MMU1_LARB(7),
''')
    write(f, s)

def q13():
    f = 'drivers/i2c/busses/i2c-mt65xx.c'; s = read(f)
    # revert generic vbus lookup change
    s = rep(s, '''\tif (of_property_present(pdev->dev.of_node, "vbus-supply")) {
\t\ti2c->adap.bus_regulator = devm_regulator_get_optional(&pdev->dev, "vbus");
\t\tif (IS_ERR(i2c->adap.bus_regulator)) {
\t\t\tif (PTR_ERR(i2c->adap.bus_regulator) == -ENODEV)
\t\t\t\ti2c->adap.bus_regulator = NULL;
\t\t\telse
\t\t\t\treturn dev_err_probe(&pdev->dev,
\t\t\t\t\t\t     PTR_ERR(i2c->adap.bus_regulator),
\t\t\t\t\t\t     "failed to get vbus regulator\\n");
\t\t}
\t}''', '''\ti2c->adap.bus_regulator = devm_regulator_get_optional(&pdev->dev, "vbus");
\tif (IS_ERR(i2c->adap.bus_regulator)) {
\t\tif (PTR_ERR(i2c->adap.bus_regulator) == -ENODEV)
\t\t\ti2c->adap.bus_regulator = NULL;
\t\telse
\t\t\treturn PTR_ERR(i2c->adap.bus_regulator);
\t}''')
    # revert MT6789 dma_sync quirk flag
    old = '''static const struct mtk_i2c_compatible mt6789_compat = {
\t.regs = mt_i2c_regs_v3,
\t.pmic_i2c = 0,
\t.dcm = 0,
\t.auto_restart = 1,
\t.aux_len_reg = 1,
\t.timing_adjust = 1,
\t.dma_sync = 1,
\t.ltiming_adjust = 1,
\t.apdma_sync = 1,
\t.max_dma_support = 36,
};'''
    new = old.replace('\t.dma_sync = 1,\n', '\t.dma_sync = 0,\n')
    s = rep(s, old, new)
    write(f, s)

def q14():
    f = 'drivers/gpu/drm/panel/panel-chipone-icnl9922c.c'
    lines = read(f).splitlines(True)
    out = []
    pat = re.compile(r'^\s*(usleep_range\(.*\)|msleep\([^;]*\)|mipi_dsi_msleep\(.*\));\s*$')
    for l in lines:
        if pat.match(l):
            continue
        out.append(l)
    write(f, ''.join(out))

QUIRK_FUNCS = {
    'Q01': q01,
    'Q02': q02,
    'Q03': q03,
    'Q04': q04,
    'Q05': q05,
    'Q06': q06,
    'Q07': q07,
    'Q08': q08,
    'Q09': q09,
    'Q10': q10,
    'Q11': q11,
    'Q12': q12,
    'Q13': q13,
    'Q14': q14,
}
ALL_QUIRKS = [f'Q{i:02d}' for i in range(1, 15)]


def parse_ids(text):
    ids = []
    for raw in text.split(','):
        item = raw.strip().upper()
        if not item:
            continue
        m = re.fullmatch(r'Q?0*([1-9][0-9]*)', item)
        if not m or not (1 <= int(m.group(1)) <= 14):
            raise SystemExit(f'invalid quirk id: {raw!r}')
        qid = f'Q{int(m.group(1)):02d}'
        if qid not in ids:
            ids.append(qid)
    return ids


def parse_apply_spec(spec):
    text = (spec or '').strip()
    if not text or text.lower() in ('none', 'no', 'n'):
        return []
    if text.lower() in ('all', 'q-all'):
        return list(ALL_QUIRKS)
    m = re.match(r'^all-except[:=](.*)$', text, re.I)
    if m:
        excluded = parse_ids(m.group(1))
        return [q for q in ALL_QUIRKS if q not in excluded]
    return parse_ids(text)


def main():
    global TREE
    ap = argparse.ArgumentParser(description='Apply the selected MT6789 display quirks by reverting all unselected quirks in an applied-series tree')
    ap.add_argument('tree', help='kernel tree with patches/series already applied')
    ap.add_argument('--apply', required=True,
                    help='quirks to keep/apply: none, all, Q09, Q09,Q10, or all-except:Q09,Q10')
    args = ap.parse_args()
    TREE = os.path.abspath(args.tree)
    keep = parse_apply_spec(args.apply)
    revert = [q for q in ALL_QUIRKS if q not in keep]
    for qid in revert:
        QUIRK_FUNCS[qid]()
    print(f'applied={",".join(keep) if keep else "none"} reverted={",".join(revert) if revert else "none"}')


if __name__ == '__main__':
    main()

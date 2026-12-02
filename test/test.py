# SPDX-FileCopyrightText: © 2026 Alexander Co Abad
# SPDX-License-Identifier: Apache-2.0
"""PILIPINAS text (micro tile): VGA timing and the whole picture, RTL and gate level.

Everything is derived from the output pins. After reset the counters start at 0, so the first vsync pulse is at a known
clock and the text lines follow it. `text_pixel` below is the picture specified in docs/info.md (nine cells of 64 x 80
pixels made of 8-pixel blocks, letters lit one per 8 frames, then the whole word).

The RTL-only test deposits into the frame counter and the line counter to jump straight to the interesting letter stages
instead of simulating 128 frames; the gate-level run (GATES=yes) only has the natural start-up test.
"""

import os

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge

H_TOTAL, V_TOTAL = 800, 525
HS_FALL = 640              # hsync falls this many clocks after the start of a line (hx = 32 * u + c)
VS_LINE = 100              # vsync is low on lines vy = 100, 101
TEXT_LINES = 90            # vy = 0 .. 89 are visible text rows
BLACK, GREEN = (0, 0, 0), (0, 1, 0)

GLYPHS = [0b1110011, 0b0000110, 0b0111000, 0b0000110, 0b1110011, 0b0000110, 0b0110111, 0b1110111, 0b1101101]  # P I L I P I N A S, bit0 = a .. bit6 = g
WORD = "PILIPINAS"


def text_pixel(hx, vy, fc, show_all=False):
    """colour (r, g, b) at counter position hx = 32 * u + c, vy, with frame counter value fc"""
    u, c = hx >> 5, hx & 31
    dg = u >> 1
    if dg > 8 or vy >= 128:
        return BLACK
    stage = (fc >> 3) & 15
    if not (stage >= 9 or show_all or stage == dg):
        return BLACK
    k, r = (((u & 1) << 5 | c) >> 3), vy >> 3
    xl, xh, xr = k == 2, 3 <= k <= 6, k == 7
    yu, yd = 2 <= r <= 4, 6 <= r <= 8
    seg = [xh and r == 1, xr and yu, xr and yd, xh and r == 9, xl and yd, xl and yu, xh and r == 5]
    g = GLYPHS[dg]
    return GREEN if any(seg[i] and (g >> i) & 1 for i in range(7)) else BLACK


def pins(v):
    """(hsync, vsync, (r, g, b)) from a uo_out value = {hsync, B0, G0, R0, vsync, B1, G1, R1}"""
    assert ((v >> 4) & 7) == (v & 7), "both bits of each colour must be equal"
    return (v >> 7) & 1, (v >> 3) & 1, (v & 1, (v >> 1) & 1, (v >> 2) & 1)


async def reset(dut, ui=0):
    cocotb.start_soon(Clock(dut.clk, 40, unit="ns").start())       # 25 MHz
    dut.ui_in.value = ui
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1


async def sample(dut, n):
    """read uo_out on n consecutive falling clock edges"""
    out = []
    for _ in range(n):
        await FallingEdge(dut.clk)
        out.append(int(dut.uo_out.value))
    return out


def check_frame(dut, P, base, fc, show_all, label, lines=V_TOTAL):
    """compare the lines that start at index base with the model; returns the rows 0..89 of the picture"""
    bad, rows = 0, []
    for vy in range(lines):
        L = base + vy * H_TOTAL
        row = []
        for hx in range(H_TOTAL):
            rgb = P[L + hx][2]
            exp = text_pixel(hx, vy, fc, show_all)
            if rgb != exp:
                bad += 1
                if bad < 6:
                    dut._log.error(f"{label} line {vy} hx {hx}: got {rgb}, expected {exp}")
            row.append(rgb)
        if vy < TEXT_LINES:
            rows.append(row)
    assert bad == 0, f"{bad} pixels differ from the specified picture ({label})"
    return rows


def save_png(rows, name):
    """crop of the bottom of the screen: screen x = (hx + 16) mod 800, screen y = 390 + vy"""
    try:
        from PIL import Image
    except ImportError:
        return
    im = Image.new("RGB", (640, 100))
    for vy, row in enumerate(rows):
        for hx, (r, g, b) in enumerate(row):
            x = (hx + 16) % H_TOTAL
            if x < 640:
                im.putpixel((x, 10 + vy), (255 * r, 255 * g, 255 * b))
    im.save(name)


def check_sync(dut, P, n):
    hs = [p[0] for p in P]
    vs = [p[1] for p in P]
    falls = [i for i in range(1, n) if vs[i - 1] == 1 and vs[i] == 0]
    assert len(falls) >= 2, falls
    assert falls[1] - falls[0] == H_TOTAL * V_TOTAL, "frame period"
    for f in falls[:2]:
        assert all(v == 0 for v in vs[f:f + 2 * H_TOTAL]) and vs[f + 2 * H_TOTAL] == 1, "vsync must be low for exactly 2 lines"
    hfalls = [i for i in range(1, n) if hs[i - 1] == 1 and hs[i] == 0]
    assert set(b - a for a, b in zip(hfalls, hfalls[1:])) == {H_TOTAL}, "hsync period"
    for f in hfalls:
        assert all(v == 0 for v in hs[f:f + 96]) and hs[f + 96] == 1, "hsync must be low for exactly 96 clocks"
    assert (hfalls[0] - falls[0]) % H_TOTAL == HS_FALL, "hsync position relative to the line start"
    return falls


@cocotb.test()
async def test_timing_and_first_letter(dut):
    """from reset: sync timing, and the whole of frame 1 (only the P is lit, frame counter 1)"""
    await reset(dut)
    n = int(2.3 * H_TOTAL * V_TOTAL)
    P = [pins(v) for v in await sample(dut, n)]
    falls = check_sync(dut, P, n)
    dut._log.info(f"vsync falls at clocks {falls}")
    rows = check_frame(dut, P, falls[0] + (V_TOTAL - VS_LINE) * H_TOTAL, 1, False, "frame 1")
    assert any(GREEN in r for r in rows), "the first letter must be visible"
    # only the first cell (screen x 16..79) has anything in it
    xs = {(hx + 16) % H_TOTAL for r in rows for hx, px in enumerate(r) if px != BLACK}
    assert min(xs) >= 16 + 16 and max(xs) < 16 + 64, sorted(xs)[:3]


@cocotb.test(skip=bool(os.environ.get("GATES")))
async def test_letter_stages(dut):
    """RTL only: jump the frame counter to each interesting stage and check two frames of each"""
    shown = {}
    for fc0, ui in ((7, 0), (39, 0), (71, 0), (127, 0), (20, 1)):
        await reset(dut, ui)
        dut.user_project.fc.value = fc0 - 1          # frame 1 will have fc0
        dut.user_project.vy.value = 500              # so that frame 1 starts after 25 lines
        n = (125 + 525 + 90) * H_TOTAL
        P = [pins(v) for v in await sample(dut, n)]
        falls = [i for i in range(1, n) if P[i - 1][1] == 1 and P[i][1] == 0]
        assert falls, "no vsync"
        f1 = falls[0] - VS_LINE * H_TOTAL
        assert f1 >= 0
        for j, base in enumerate((f1, falls[0] + (V_TOTAL - VS_LINE) * H_TOTAL)):
            fc = (fc0 + j) & 127
            rows = check_frame(dut, P, base, fc, bool(ui), f"fc={fc} ui={ui}", V_TOTAL if j == 0 else TEXT_LINES + 10)
            lit = sum(px != BLACK for r in rows for px in r)
            stage = (fc >> 3) & 15
            dut._log.info(f"fc={fc} stage={stage} ui_in={ui}: {lit} lit pixels")
            if ui or stage >= 9:
                shown["word"] = rows
            assert lit > 0
    save_png(shown["word"], "pilipinas_frame.png")

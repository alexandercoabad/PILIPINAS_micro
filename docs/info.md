<!---
This file is used to generate your project datasheet.
-->

## How it works

The word **PILIPINAS** in green seven-segment letters on a standard VGA monitor (640x480 at 60 Hz, 25.175 MHz pixel clock).

This is the **text half** of the earlier 1x2 "PILIPINAS waving" design (the flag is a separate micro tile). A micro tile has
only `clk`, `rst_n`, `ui_in` and `uo_out`, so the slanted-segment geometry of the original is replaced by blocks:

- nine cells of **64 x 80 pixels**, one per letter, with the word **centred on the screen** (x = 40..599, y = 204..275);
- each segment is a block of 8-pixel units: bars are 8 pixels thick, horizontal bars 32 pixels long, vertical bars 24 pixels;
- the letters appear **one at a time, one every 8 frames** (P, I, L, I, P, I, N, A, S), then the **whole word stays lit for
  7 x 8 frames**, then it starts again (the 4-bit stage is bits 6..3 of a 7-bit frame counter; stage 9 and up = whole word);
- letters: P = a b e f g, I = b c, L = d e f, N = a b c e f, A = a b c e f g, S = a c d f g (the same glyph table as the original).

The line is counted in 100 blocks of 8 pixels (`p` = pixel, `kk` = block in the cell, `dg` = cell number), so there is no 10-bit
horizontal counter: hsync is exactly 12 blocks (77..88) and a glyph is the first 6 blocks of its cell. `hx` = 0 is screen x = 40.
The row counter `vy` counts 0..524, `vy` = 0 is screen line 196, vsync is low at `vy` = 294, 295. The outputs are registered, so everything is delayed by one clock.

## How to test

Connect a VGA monitor through a Tiny VGA PMOD (uo[0..2] = R1 G1 B1, uo[3] = VSync, uo[4..6] = R0 G0 B0, uo[7] = HSync) and
supply a 25.175 MHz clock. After reset the letters appear one after the other. Set `ui[0]` = 1 to show the whole word at once.

`cd test && make -B` captures about two frames after reset and checks sync timing and every pixel against a Python model of
this description, then (RTL only) jumps the frame counter to stages 0, 1, 4, 5, 8, 9, 15 and 0 again, and to "show all", and
checks those frames too (about three minutes).

![PILIPINAS](pilipinas_preview.png)

## External hardware

Tiny VGA PMOD (or another resistor-ladder VGA DAC) and a VGA monitor.

/*
 * Copyright (c) 2026 Alexander Co Abad
 * SPDX-License-Identifier: Apache-2.0
 *
 * PILIPINAS in 7-segment letters in the centre of a VGA monitor (640x480 @ 60 Hz), for the Tiny Tapeout micro tile (GF180MCU).
 * This is the text half of the "PILIPINAS waving" design (the other half is the flag micro tile).
 * Nine cells of 64 pixels. The letters appear one at a time, one every 8 frames (P, I, L, I, P, I, N, A, S), then the whole
 * word stays lit for 7 x 8 frames and it starts over. Letters are green.
 * Every segment is a block of 8 x 8 pixels, so a letter is just a few bit-field compares on the position in its cell.
 *
 * uo_out = {hsync, B, G, R, vsync, B, G, R}  (Tiny VGA PMOD, both bits of each colour equal)
 * ui_in[0] = 1 shows the whole word at once.
 *
 * Counter origin: a line is counted in 8-pixel blocks, 100 per line: p = pixel in the block, kk = block in the cell (0..7),
 * dg = cell number (0..12, the last one is only 4 blocks long). hx = 0 is screen x = 40, the first glyph column. A glyph is the
 * first 6 blocks of its cell (48 pixels), so the word spans x = 40..599: centred. hsync is blocks 77..88 (12 whole blocks).
 * vy counts 0..524. vy = 0 is screen line 196, the glyph rows are vy = 8..79 = screen lines 204..275: centred.
 * Visible rows are vy = 0..283, vsync is low at vy = 294, 295.
 */

`default_nettype none

module tt_um_alexandercoabad_pilipinas_micro (
    input  wire [7:0] ui_in,    // [0] = show the whole word
    output wire [7:0] uo_out,   // {hsync, B, G, R, vsync, B, G, R}
    input  wire       clk,      // 25.175 MHz pixel clock
    input  wire       rst_n
);

    // ---------------------------------------------------------------- video timing
    reg [2:0] p;                // pixel inside the 8-pixel block
    reg [2:0] kk;               // block inside the 64-pixel cell
    reg [3:0] dg;               // cell number 0..12; 9 and up are blank
    reg [9:0] vy;               // line, 0..524
    reg [6:0] fc;               // frame counter, letter stage = fc[6:3]

    wire pmax = &p;
    wire hmax = pmax & dg[3] & dg[2] & ~kk[2] & kk[1] & kk[0];   // dg = 12, kk = 3, p = 7: last pixel of the line (block 99)
    wire vmax = vy[9] & vy[3] & vy[2];                           // vy = 524

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            p  <= 3'd0;
            kk <= 3'd0;
            dg <= 4'd0;
            vy <= 10'd0;
            fc <= 7'd0;
        end else begin
            p  <= p + 3'd1;
            kk <= hmax ? 3'd0 : kk + {2'd0, pmax};
            dg <= hmax ? 4'd0 : dg + {3'd0, pmax & (&kk)};
            vy <= (hmax & vmax) ? 10'd0 : vy + {9'd0, hmax};
            fc <= fc + {6'd0, hmax & vmax};
        end
    end

    // ---------------------------------------------------------------- which segments are lit in this cell
    wire [3:0] stage = fc[6:3];
    wire       full  = (stage >= 4'd9) | ui_in[0];
    wire       mine  = full | (stage == dg);

    reg [6:0] glyph;                                      // segment bits a..g = bit 0..6
    always @(*) begin
        case (dg)
            4'd0, 4'd4: glyph = 7'b1110011;   // P
            4'd1, 4'd3,
            4'd5:       glyph = 7'b0000110;   // I
            4'd2:       glyph = 7'b0111000;   // L
            4'd6:       glyph = 7'b0110111;   // N
            4'd7:       glyph = 7'b1110111;   // A
            4'd8:       glyph = 7'b1101101;   // S
            default:    glyph = 7'b0000000;
        endcase
    end
    wire [6:0] lit = mine ? glyph : 7'd0;

    // ---------------------------------------------------------------- segment blocks
    // column unit k = block in the cell, row unit r = vy / 8
    wire [2:0] k = kk;
    wire [3:0] r = vy[6:3];
    wire in_y = ~(vy[9] | vy[8] | vy[7]);

    wire xl = (k == 3'd0);                                // left bars   cell pixels 0..7
    wire xh = (k >= 3'd1) & (k <= 3'd4);                  // horizontal  8..39
    wire xr = (k == 3'd5);                                // right bars  40..47
    wire yu = (r >= 4'd2) & (r <= 4'd4);                  // upper bars  rows 16..39
    wire yd = (r >= 4'd6) & (r <= 4'd8);                  // lower bars  rows 48..71

    wire sa = xh & (r == 4'd1);                           // rows 8..15
    wire sb = xr & yu;
    wire sc = xr & yd;
    wire sd = xh & (r == 4'd9);                           // rows 72..79
    wire se = xl & yd;
    wire sf = xl & yu;
    wire sg = xh & (r == 4'd5);                           // rows 40..47

    wire px = in_y & ((sa & lit[0]) | (sb & lit[1]) | (sc & lit[2]) | (sd & lit[3]) |
                      (se & lit[4]) | (sf & lit[5]) | (sg & lit[6]));

    // ---------------------------------------------------------------- outputs (registered)
    reg g_r, hs_r, vs_r;
    always @(posedge clk) begin
        g_r  <= px;
        hs_r <= ~(((dg == 4'd9) & (kk >= 3'd5)) | (dg == 4'd10) | ((dg == 4'd11) & (kk == 3'd0)));   // blocks 77..88
        vs_r <= ~(vy[9:1] == 9'd147);                     // vy = 294, 295
    end

    assign uo_out = {hs_r, 1'b0, g_r, 1'b0, vs_r, 1'b0, g_r, 1'b0};

    wire _unused = &{ui_in[7:1], 1'b0};

endmodule

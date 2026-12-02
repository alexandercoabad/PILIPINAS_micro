/*
 * Copyright (c) 2026 Alexander Co Abad
 * SPDX-License-Identifier: Apache-2.0
 *
 * PILIPINAS in 7-segment letters on a VGA monitor (640x480 @ 60 Hz), for the Tiny Tapeout micro tile (GF180MCU).
 * This is the text half of the "PILIPINAS waving" design (the other half is the flag micro tile).
 * Nine cells of 64 pixels sit near the bottom of the screen. The letters appear one at a time, one every 8 frames
 * (P, I, L, I, P, I, N, A, S), then the whole word stays lit for 7 x 8 frames and it starts over. Letters are green.
 * Every segment is a block of 8-pixel units, so a letter is just a few bit-field compares on the position in its cell.
 *
 * uo_out = {hsync, B, G, R, vsync, B, G, R}  (Tiny VGA PMOD, both bits of each colour equal)
 * ui_in[0] = 1 shows the whole word at once.
 *
 * Counter origin: a line is counted as u = 0..24 units of 32 pixels and c = 0..31 inside a unit (25 * 32 = 800), so there
 * is no 10-bit horizontal counter. u = 0, c = 0 is screen x = 16. hsync is exactly three units (u = 20..22), a 64-pixel cell
 * is two units (cell = u / 2), the nine cells are u = 0..17 (screen x = 16..591) and the glyph is cell pixels 16..63.
 * vy counts 0..524. vy = 0 is screen line 390, rows 0..89 are visible, vsync is low at vy = 100, 101.
 */

`default_nettype none

module tt_um_alexandercoabad_pilipinas_micro (
    input  wire [7:0] ui_in,    // [0] = show the whole word
    output wire [7:0] uo_out,   // {hsync, B, G, R, vsync, B, G, R}
    input  wire       clk,      // 25.175 MHz pixel clock
    input  wire       rst_n
);

    // ---------------------------------------------------------------- video timing
    reg [4:0] u;                // 32-pixel unit of the line, 0..24
    reg [4:0] c;                // pixel inside the unit
    reg [9:0] vy;               // line, 0..524
    reg [6:0] fc;               // frame counter, letter stage = fc[6:3]

    wire cmax = &c;
    wire hmax = cmax & u[4] & u[3];                       // u = 24 and c = 31: last pixel of the line
    wire vmax = vy[9] & vy[3] & vy[2];                    // vy = 524

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            u  <= 5'd0;
            c  <= 5'd0;
            vy <= 10'd0;
            fc <= 7'd0;
        end else begin
            c  <= c + 5'd1;
            u  <= hmax ? 5'd0 : u + {4'd0, cmax};
            vy <= (hmax & vmax) ? 10'd0 : vy + {9'd0, hmax};
            fc <= fc + {6'd0, hmax & vmax};
        end
    end

    // ---------------------------------------------------------------- which segments are lit in this cell
    wire [3:0] dg    = u[4:1];                            // cell number; 9 and up are blank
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
    // column unit k = pixel in cell / 8 (cell pixel = {u[0], c}), row unit r = vy / 8
    wire [2:0] k = {u[0], c[4:3]};
    wire [3:0] r = vy[6:3];
    wire in_y = ~(vy[9] | vy[8] | vy[7]);

    wire xl = (k == 3'd2);                                // left bars   16..23
    wire xh = (k >= 3'd3) & (k <= 3'd6);                  // horizontal  24..55
    wire xr = (k == 3'd7);                                // right bars  56..63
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
        hs_r <= ~((u[4:2] == 3'b101) & ~(u[1] & u[0]));   // u = 20, 21, 22
        vs_r <= ~(vy[9:1] == 9'd50);                      // vy = 100, 101
    end

    assign uo_out = {hs_r, 1'b0, g_r, 1'b0, vs_r, 1'b0, g_r, 1'b0};

    wire _unused = &{ui_in[7:1], 1'b0};

endmodule

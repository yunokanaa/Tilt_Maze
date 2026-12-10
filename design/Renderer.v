`timescale 1ns / 1ps

module renderer #(
    parameter GOAL_X = 38, GOAL_Y = 28
)(
    input  clk,
    input  pix_en,
    input  [9:0] x,
    input  [9:0] y,
    input  hs_in,
    input  vs_in,
    input  active,
    input  [1:0] state,
    input  dark,
    input  [1:0] level_sel,
    input  [5:0] px,
    input  [4:0] py,
    output [4:0] rom_row,
    input  [39:0] rom_data,
    input  [39:0] got_row,
    input  [15:0] score_bcd,
    input  [2:0]  item_type,
    input  lantern,
    input  [1:0]  biome,
    input  [39:0] spc_row,
    input  lava_hot,
    input  monster,
    input  [1:0]  hearts,
    input  safe,
    input  dead,
    input  girl,
    input  [1:0] stars,
    input  mover,
    input  trap,
    input  chal,
    output reg star_ding,
    output reg [3:0] vga_r,
    output reg [3:0] vga_g,
    output reg [3:0] vga_b,
    output reg vga_hs,
    output reg vga_vs
);
    localparam S_MENU = 2'd0, S_PLAY = 2'd1, S_WIN = 2'd2, S_TIMEOUT = 2'd3;
    localparam [11:0] PURPLE = 12'h86D, NAVY = 12'h112, AMBER = 12'hFA2,
                      GREEN  = 12'h2B7, BLACK = 12'h000, GRAY = 12'h334,
                      COIN   = 12'hFE8;

    wire [5:0] tx = x[9:4];
    wire [4:0] ty = y[8:4];
    assign rom_row = ty;

    wire is_wall = (tx < 6'd40) && rom_data[tx];
    wire is_spc  = (tx < 6'd40) && spc_row[tx];
    wire is_goal = (tx == GOAL_X) && (ty == GOAL_Y);

    wire signed [5:0] dx = $signed({2'b00, x[3:0]}) - 6'sd8;
    wire signed [5:0] dy = $signed({2'b00, y[3:0]}) - 6'sd8;
    wire [11:0] d2 = dx*dx + dy*dy;

    wire is_coin = (tx < 6'd40) && !rom_data[tx] && !got_row[tx] && (d2 < 12'd6) &&
                   !(biome == 2'd0 && is_spc);

    wire in_dig_y = (y >= 10'd232) && (y < 10'd312);
    wire [9:0] sx = x - 10'd200;
    wire [1:0] dsel = sx[7:6];
    wire [5:0] u = sx[5:0];
    wire [6:0] v = y - 10'd232;
    wire in_dig = in_dig_y && (x >= 10'd200) && (x < 10'd456) && (u < 6'd48);
    reg  [3:0] dval;
    always @(*) case (dsel)
        2'd0: dval = score_bcd[15:12];
        2'd1: dval = score_bcd[11:8];
        2'd2: dval = score_bcd[7:4];
        default: dval = score_bcd[3:0];
    endcase
    reg [6:0] seg;
    always @(*) case (dval)
        4'd0: seg = 7'b0111111;  4'd1: seg = 7'b0000110;
        4'd2: seg = 7'b1011011;  4'd3: seg = 7'b1001111;
        4'd4: seg = 7'b1100110;  4'd5: seg = 7'b1101101;
        4'd6: seg = 7'b1111101;  4'd7: seg = 7'b0000111;
        4'd8: seg = 7'b1111111;  4'd9: seg = 7'b1101111;
        default: seg = 7'b0000000;
    endcase
    wire top_h = v < 7'd40;
    wire is_digit = in_dig && (
        (seg[0] && v < 7'd8) ||
        (seg[1] && u >= 6'd40 && top_h) ||
        (seg[2] && u >= 6'd40 && !top_h) ||
        (seg[3] && v >= 7'd72) ||
        (seg[4] && u < 6'd8 && !top_h) ||
        (seg[5] && u < 6'd8 && top_h) ||
        (seg[6] && v >= 7'd36 && v < 7'd44));

    wire [5:0] adx = (tx > px) ? tx - px : px - tx;
    wire [5:0] ady = ({1'b0,ty} > {1'b0,py}) ? {1'b0,ty} - {1'b0,py} : {1'b0,py} - {1'b0,ty};
    wire [5:0] view = lantern ? 6'd8 : 6'd4;
    wire near = (adx <= view) && (ady <= view);

    wire [3:0] ax = dx[5] ? -dx[3:0] : dx[3:0];
    wire [3:0] ay = dy[5] ? -dy[3:0] : dy[3:0];

    wire clk_face  = (d2 < 12'd42);
    wire clk_ring  = clk_face && (d2 >= 12'd16);
    wire clk_hand  = (dx == 0 && dy >= -6'sd4 && dy <= 0) || (dy == 0 && dx >= 0 && dx <= 6'sd3);

    wire gem_body  = ({1'b0, ax} + {1'b0, ay}) <= 5'd5;
    wire gem_shine = (dx == -6'sd2 && (dy == -6'sd2 || dy == -6'sd1)) || (dx == -6'sd1 && dy == -6'sd2);

    wire lan_handle = (dy == -6'sd6 && ax <= 4'd2) || (dy == -6'sd5 && ax == 4'd2);
    wire lan_body   = (ax <= 4'd3) && (dy >= -6'sd4) && (dy <= 6'sd4);
    wire lan_core   = (ax <= 4'd1) && (dy >= -6'sd2) && (dy <= 6'sd2);

    wire boot_leg  = (dx >= -6'sd4) && (dx <= -6'sd1) && (dy >= -6'sd6) && (dy <= 6'sd1);
    wire boot_foot = (dx >= -6'sd4) && (dx <= 6'sd4) && (dy >= 6'sd2) && (dy <= 6'sd4);
    wire boot_sole = (dx >= -6'sd4) && (dx <= 6'sd4) && (dy == 6'sd5);

    wire arr_head  = (dy >= -6'sd6) && (dy <= -6'sd2) && ($signed({2'b00, ax}) <= dy + 6'sd6);
    wire arr_stem  = (ax <= 4'd1) && (dy >= -6'sd1) && (dy <= 6'sd5);

    reg        item_px;
    reg [11:0] item_c;
    always @(*) begin
        item_px = 0; item_c = 12'h000;
        case (item_type)
            3'd1: if (clk_face) begin item_px = 1;
                      item_c = clk_hand ? 12'hFFF : clk_ring ? 12'h5DF : 12'h236; end
            3'd2: if (gem_body) begin item_px = 1; item_c = gem_shine ? 12'hFDF : 12'hF4C; end
            3'd3: if (lan_handle) begin item_px = 1; item_c = 12'hAAA; end
                  else if (lan_body) begin item_px = 1; item_c = lan_core ? 12'hFF6 : 12'hF80; end
            3'd4: if (boot_sole) begin item_px = 1; item_c = 12'hFFF; end
                  else if (boot_leg || boot_foot) begin item_px = 1; item_c = 12'h3AF; end
            3'd5: if (arr_head || arr_stem) begin item_px = 1; item_c = 12'h5F5; end
            default: ;
        endcase
    end

    wire rule_px, mode_px;
    wire title_px, shadow_px, sub_px, sel_px, num_px, label_px, hint_px, ctrl_px;
    text_gfx u_txt(.x(x), .y(y), .state(state), .dead(dead), .lvl(biome), .trap(trap), .chal(chal),
                   .title_px(title_px), .shadow_px(shadow_px), .sub_px(sub_px), .sel_px(sel_px),
                   .num_px(num_px), .label_px(label_px), .hint_px(hint_px), .ctrl_px(ctrl_px), .rule_px(rule_px), .mode_px(mode_px));

    wire in_pan   = (x >= 10'd24)  && (x < 10'd616) && (y >= 10'd36)  && (y < 10'd380);
    wire in_panin = (x >= 10'd30)  && (x < 10'd610) && (y >= 10'd42)  && (y < 10'd374);
    wire [9:0] xy_sum = x + y;
    reg  [11:0] rainbow, band;
    always @(*) begin
        case (xy_sum[7:5] % 3'd6)
            3'd0: rainbow = 12'hF44; 3'd1: rainbow = 12'hFA2; 3'd2: rainbow = 12'hFE4;
            3'd3: rainbow = 12'h4E5; 3'd4: rainbow = 12'h4CF; default: rainbow = 12'hA6F;
        endcase
        case (xy_sum[8:6] % 3'd6)
            3'd0: band = 12'h436; 3'd1: band = 12'h246; 3'd2: band = 12'h254;
            3'd3: band = 12'h553; 3'd4: band = 12'h533; default: band = 12'h525;
        endcase
    end

    wire [9:0] tcol = x - 10'd44;
    reg  [11:0] title_c;
    always @(*) case (tcol[9:6])
        4'd0: title_c = 12'hF55; 4'd1: title_c = 12'hFA3; 4'd2: title_c = 12'hFE5;
        4'd3: title_c = 12'h6E6; 4'd5: title_c = 12'h5DF; 4'd6: title_c = 12'h79F;
        4'd7: title_c = 12'hC7F; default: title_c = 12'hF7C;
    endcase

    wire       in_box_y = (y >= 10'd164) && (y < 10'd212);
    wire [9:0] bx  = x - 10'd200;
    wire [1:0] box = bx[7:6];
    wire [5:0] bu  = bx[5:0];
    wire in_box    = in_box_y && (x >= 10'd200) && (x < 10'd456) && (bu < 6'd48);
    wire box_edge  = in_box && (bu < 6'd3 || bu >= 6'd45 || y < 10'd167 || y >= 10'd209);
    wire box_sel   = in_box && (box == level_sel);
    wire [11:0] box_c = (box == 2'd0) ? 12'h4C4 : (box == 2'd1) ? 12'hDB7 : (box == 2'd2) ? 12'h6CF : 12'hF60;

    wire in_cy    = (y >= 10'd248) && (y < 10'd320);
    wire in_c0    = in_cy && (x >= 10'd224) && (x < 10'd296);
    wire in_c1    = in_cy && (x >= 10'd344) && (x < 10'd416);
    wire [9:0] cx0 = x - 10'd228, cx1 = x - 10'd348, cyy = y - 10'd252;
    wire in_s0    = in_c0 && (cx0 < 10'd64) && (cyy < 10'd64);
    wire in_s1    = in_c1 && (cx1 < 10'd64) && (cyy < 10'd64);
    wire c_edge   = (in_c0 && (x < 10'd228 || x >= 10'd292 || y < 10'd252 || y >= 10'd316)) ||
                    (in_c1 && (x < 10'd348 || x >= 10'd412 || y < 10'd252 || y >= 10'd316));
    wire c_sel    = girl ? in_c1 : in_c0;
    wire [12:0] big = avatar(in_s1, in_s1 ? cx1[5:2] : cx0[5:2], cyy[5:2]);

    reg       vs_d = 1'b1;
    reg [5:0] frame = 6'd0;
    always @(posedge clk) if (pix_en) begin
        vs_d <= vs_in;
        if (vs_d && !vs_in) frame <= frame + 1;
    end
    wire blink_on = !frame[5];

    reg [11:0] grad_w, grad_l;
    always @(*) begin
        case (y[8:6])
            3'd0: begin grad_w = 12'h196; grad_l = 12'hC44; end
            3'd1: begin grad_w = 12'h186; grad_l = 12'hB44; end
            3'd2: begin grad_w = 12'h185; grad_l = 12'hB33; end
            3'd3: begin grad_w = 12'h175; grad_l = 12'hA33; end
            3'd4: begin grad_w = 12'h174; grad_l = 12'h933; end
            3'd5: begin grad_w = 12'h164; grad_l = 12'h922; end
            3'd6: begin grad_w = 12'h163; grad_l = 12'h822; end
            default: begin grad_w = 12'h153; grad_l = 12'h811; end
        endcase
    end

    wire [9:0] cy   = y - {3'd0, frame, 1'b0};
    wire [6:0] ch   = {x[9:5], cy[6:5]};
    wire [6:0] chm  = ch ^ {ch[3:0], ch[6:4]} ^ 7'h35;
    wire       confetti = chm[0] && (x[4:2] == chm[3:1]) && (cy[4:2] == chm[6:4]);
    reg  [11:0] conf_c;
    always @(*) case (chm[2:1] ^ chm[5:4])
        2'd0: conf_c = 12'hF55; 2'd1: conf_c = 12'hFE4; 2'd2: conf_c = 12'h5CF; default: conf_c = 12'hF8E;
    endcase

    wire [9:0] ry2  = y - {2'd0, frame, 2'b0};
    wire [6:0] rh   = {x[9:4] ^ {4'd0, ry2[7:6]}, ry2[6]};
    wire [6:0] rhm  = rh ^ {rh[2:0], rh[6:3]} ^ 7'h2B;
    wire       rain = rhm[0] && rhm[5] && (x[3:0] == rhm[4:1]) && (ry2[5:3] == 3'd0);

    wire [9:0] pan_y0 = (state == S_WIN) ? 10'd168 : 10'd176;
    wire [9:0] pan_y1 = (state == S_WIN) ? 10'd443 : 10'd407;
    wire in_res  = (x >= 10'd112) && (x <= 10'd527) && (y >= pan_y0) && (y <= pan_y1);
    wire corner  = ((x < 10'd116) || (x > 10'd523)) && ((y < pan_y0 + 10'd4) || (y > pan_y1 - 10'd4));
    wire res_in  = (x >= 10'd116) && (x <= 10'd523) && (y >= pan_y0 + 10'd4) && (y <= pan_y1 - 10'd4);
    wire on_res  = in_res && !corner;

    wire [9:0] icy  = y - 10'd248;
    wire [9:0] ilx  = x - 10'd24;
    wire [9:0] irx  = x - 10'd552;
    wire in_icy = (y >= 10'd248) && (y < 10'd312);
    wire in_il  = in_icy && (x >= 10'd24)  && (x < 10'd88);
    wire in_ir  = in_icy && (x >= 10'd552) && (x < 10'd616);
    wire [12:0] pic_me = avatar(girl, ilx[5:2], icy[5:2]);
    function [12:0] trophy(input [3:0] sx, input [3:0] sy);
        begin
            trophy = 13'd0;
            if      (sy >= 1 && sy <= 6 && sx >= 3 && sx <= 12) trophy = {1'b1, (sx == 5 && sy >= 2 && sy <= 5) ? 12'hFFA : 12'hFC2};
            else if (sy == 7 && sx >= 4 && sx <= 11)            trophy = {1'b1, 12'hFC2};
            else if (sy == 8 && sx >= 5 && sx <= 10)            trophy = {1'b1, 12'hEB1};
            else if ((sy == 2 || sy == 5) && (sx == 1 || sx == 2 || sx == 13 || sx == 14)) trophy = {1'b1, 12'hFC2};
            else if ((sy == 3 || sy == 4) && (sx == 1 || sx == 14))                     trophy = {1'b1, 12'hFC2};
            else if ((sy == 9 || sy == 10) && (sx == 7 || sx == 8))                     trophy = {1'b1, 12'hC80};
            else if ((sy == 11 || sy == 12) && sx >= 5 && sx <= 10)                    trophy = {1'b1, 12'hC80};
            else if (sy == 13 && sx >= 4 && sx <= 11)                                   trophy = {1'b1, 12'h864};
        end
    endfunction
    function [12:0] broken(input [3:0] sx, input [3:0] sy);
        reg on; reg [3:0] crack;
        begin
            case (sy)
                4'd2:  on = (sx >= 3 && sx <= 5) || (sx >= 10 && sx <= 12);
                4'd3:  on = (sx >= 2 && sx <= 6) || (sx >= 9 && sx <= 13);
                4'd4, 4'd5, 4'd6, 4'd7: on = (sx >= 1 && sx <= 14);
                4'd8:  on = (sx >= 2 && sx <= 13);
                4'd9:  on = (sx >= 3 && sx <= 12);
                4'd10: on = (sx >= 4 && sx <= 11);
                4'd11: on = (sx >= 5 && sx <= 10);
                4'd12: on = (sx >= 6 && sx <= 9);
                4'd13: on = (sx >= 7 && sx <= 8);
                default: on = 1'b0;
            endcase
            crack = sy[0] ? 4'd8 : 4'd7;
            if (sy >= 3 && sx == crack) on = 1'b0;
            broken = {on, (sy >= 4 && sy <= 5 && sx >= 3 && sx <= 4) ? 12'hFAA : 12'hF33};
        end
    endfunction
    wire [12:0] pic_tr = trophy(irx[5:2], icy[5:2]);
    wire [12:0] pic_bh = broken(irx[5:2], icy[5:2]);

    function star_bit(input [3:0] sx, input [3:0] sy);
        reg [15:0] row;
        begin
            case (sy)
                4'd0, 4'd1:  row = 16'b0000000110000000;
                4'd2, 4'd3:  row = 16'b0000001111000000;
                4'd4:        row = 16'b0000011111100000;
                4'd5:        row = 16'b1111111111111111;
                4'd6:        row = 16'b0111111111111110;
                4'd7:        row = 16'b0011111111111100;
                4'd8:        row = 16'b0001111111111000;
                4'd9, 4'd10: row = 16'b0000111111110000;
                4'd11:       row = 16'b0001111001111000;
                4'd12:       row = 16'b0001110000111000;
                4'd13:       row = 16'b0011100000011100;
                4'd14:       row = 16'b0011000000001100;
                default:     row = 16'b0;
            endcase
            star_bit = row[15 - sx];
        end
    endfunction
    reg  [6:0] win_t = 7'd0;
    always @(posedge clk) begin
        star_ding <= 1'b0;
        if (state != S_WIN) win_t <= 7'd0;
        else if (vs_d && !vs_in && win_t != 7'd127) begin
            win_t <= win_t + 1;
            if ((win_t == 7'd19 && stars >= 2'd1) || (win_t == 7'd39 && stars >= 2'd2) ||
                (win_t == 7'd59 && stars == 2'd3)) star_ding <= 1'b1;
        end
    end
    wire       in_star_y = (y >= 10'd320) && (y < 10'd384);
    wire [9:0] sxo   = x - 10'd208;
    wire [1:0] sidx  = (sxo < 10'd80) ? 2'd0 : (sxo < 10'd160) ? 2'd1 : 2'd2;
    wire [9:0] sloc  = (sidx == 2'd0) ? sxo : (sidx == 2'd1) ? sxo - 10'd80 : sxo - 10'd160;
    wire [9:0] syo   = y - 10'd320;
    wire       in_star = in_star_y && (x >= 10'd208) && (x < 10'd432) && (sloc < 10'd64) &&
                         star_bit(sloc[5:2], syo[5:2]);
    wire       star_lit = (sidx < stars) && (win_t >= 7'd20 + {sidx, 4'd0} + {sidx, 2'd0});

    wire [3:0] lx = x[3:0], ly = y[3:0];
    wire [4:0] lsum = lx + ly;
    reg  [11:0] biome_c;
    always @(*) begin
        case (biome)
        2'd0: begin
            if (is_wall || is_spc) begin
                if (is_spc && dx == 0 && dy == 0) biome_c = 12'hFD8;
                else if (d2 < 12'd40) biome_c = is_spc ? 12'h4D5 : 12'h3C4;
                else biome_c = (lsum[1:0] == 2'd0) ? 12'h183 : (is_spc ? 12'h173 : 12'h162);
            end else
                biome_c = (x[2:0] == 3'd3 && y[2:0] == 3'd5) ? 12'h342 : 12'h231;
        end
        2'd1: begin
            if (is_wall)      biome_c = (ly[1:0] == 2'd0) ? 12'hB85 : 12'hDB7;
            else if (is_spc)  biome_c = ((d2 >= 12'd9 && d2 < 12'd16) || (d2 >= 12'd36 && d2 < 12'd49))
                                        ? 12'h864 : 12'hA75;
            else              biome_c = (x[2:0] == 3'd2 && y[2:0] == 3'd6) ? 12'h643 : 12'h532;
        end
        2'd2: begin
            if (is_wall)      biome_c = (lx < 4'd2 || ly < 4'd2) ? 12'hFFF : 12'hBDE;
            else if (is_spc)  biome_c = (lx[2:0] == ly[2:0]) ? 12'hDFF : 12'h2AC;
            else              biome_c = 12'h124;
        end
        default: begin
            if (is_wall)      biome_c = (lx[1:0] == 2'd1 && ly[1:0] == 2'd2) ? 12'hC31 : 12'h433;
            else if (is_spc)  biome_c = lava_hot ? ((lsum[2:0] == 3'd0) ? 12'hFD3 : 12'hF50)
                                                 : ((lsum[1:0] == 2'd0) ? 12'h722 : 12'h511);
            else if (got_row[tx]) biome_c = (lsum[2:0] == 3'd0 || lx == ly) ? 12'h620 : 12'h000;
            else              biome_c = 12'h211;
        end
        endcase
    end

    function [12:0] avatar(input g, input [3:0] sx, input [3:0] sy);
        reg [11:0] col; reg on;
        begin
            on = 1; col = 12'h000;
            if (!g) begin
                if      (sy >= 2 && sy <= 4 && sx >= 5 && sx <= 10)      col = 12'h642;
                else if (sy == 5 && (sx == 5 || sx == 10))               col = 12'h642;
                else if (sy == 6 && (sx == 6 || sx == 9))                col = 12'h222;
                else if (sy >= 5 && sy <= 7 && sx >= 6 && sx <= 9)       col = 12'hFCA;
                else if (sy >= 8 && sy <= 10 && (sx == 3 || sx == 12))   col = 12'hFCA;
                else if (sy >= 8 && sy <= 11 && sx >= 4 && sx <= 11)     col = 12'h37F;
                else if (sy >= 12 && sy <= 13 && sx >= 5 && sx <= 10)    col = 12'h335;
                else if (sy == 14 && (sx == 6 || sx == 9))               col = 12'hFCA;
                else if (sy == 15 && ((sx >= 5 && sx <= 6) || (sx >= 9 && sx <= 10))) col = 12'h222;
                else on = 0;
            end else begin
                if      (sy >= 2 && sy <= 3 && sx >= 10 && sx <= 12)     col = 12'hF36;
                else if (sy >= 2 && sy <= 4 && sx >= 4 && sx <= 11)      col = 12'h842;
                else if (sy >= 5 && sy <= 9 && (sx == 4 || sx == 11))    col = 12'h842;
                else if (sy == 6 && (sx == 6 || sx == 9))                col = 12'h222;
                else if (sy >= 5 && sy <= 7 && sx >= 5 && sx <= 10)      col = 12'hFCA;
                else if (sy >= 8 && sy <= 13 && sx >= 7 - ((sy - 8) >> 1) && sx <= 8 + ((sy - 8) >> 1) + 1)
                                                                          col = 12'hF6B;
                else if (sy >= 8 && sy <= 10 && (sx == 3 || sx == 12))   col = 12'hFCA;
                else if (sy == 14 && (sx == 6 || sx == 9))               col = 12'hFCA;
                else if (sy == 15 && ((sx >= 5 && sx <= 6) || (sx >= 9 && sx <= 10))) col = 12'hA24;
                else on = 0;
            end
            avatar = {on, col};
        end
    endfunction
    wire [12:0] me = avatar(girl, x[3:0], y[3:0]);
    wire is_me = (tx == px) && (ty == py) && me[12];

    wire sp_body  = (d2 < 12'd12);
    wire sp_eye   = (dx == -6'sd1 || dx == 6'sd1) && dy == -6'sd1;
    wire sp_leg   = (ax >= 4'd4 && ax <= 4'd6 && (dy == -6'sd3 || dy == -6'sd1 || dy == 6'sd1 || dy == 6'sd3)) ||
                    (ax == 4'd7 && (dy == -6'sd2 || dy == 6'sd0 || dy == 6'sd2 || dy == 6'sd4));

    wire sc_body  = (ax <= 4'd3) && (dy >= -6'sd1) && (dy <= 6'sd3);
    wire sc_claw  = (ax >= 4'd4) && (ax <= 4'd6) && (dy >= 6'sd3) && (dy <= 6'sd5);
    wire sc_tail  = (dx == 6'sd0) && (dy >= -6'sd6) && (dy <= -6'sd2);
    wire sc_sting = (dx == 6'sd1 && dy == -6'sd6) || (dx == 6'sd2 && dy == -6'sd5);

    wire signed [5:0] dy_b = dy - 6'sd3, dy_h = dy + 6'sd4;
    wire sn_body  = (dx*dx + dy_b*dy_b) <= 16;
    wire sn_head  = (dx*dx + dy_h*dy_h) <= 9;
    wire sn_eye   = (dx == -6'sd1 || dx == 6'sd1) && dy == -6'sd5;
    wire sn_nose  = (dx == 6'sd1 || dx == 6'sd2) && dy == -6'sd4;
    wire sn_btn   = (dx == 6'sd0) && (dy == 6'sd1 || dy == 6'sd3);

    wire signed [5:0] dy_f = dy - 6'sd2;
    wire fi_base  = (dx*dx + dy_f*dy_f) <= 20;
    wire fi_top   = (dy >= -6'sd7) && (dy <= -6'sd1) && ($signed({1'b0, ax, 1'b0}) <= dy + 6'sd8);
    wire fi_core  = (dx*dx + dy_f*dy_f) <= 5;
    wire fi_eye   = (dx == -6'sd2 || dx == 6'sd2) && dy == 6'sd0;

    reg        mon_px;
    reg [11:0] mon_c;
    always @(*) begin
        mon_px = 0; mon_c = 12'h000;
        case (biome)
            2'd0: if (sp_eye) begin mon_px = 1; mon_c = 12'hFFF; end
                  else if (sp_body) begin mon_px = 1; mon_c = 12'hB22; end
                  else if (sp_leg)  begin mon_px = 1; mon_c = 12'hEC5; end
            2'd1: if (sc_sting) begin mon_px = 1; mon_c = 12'hF33; end
                  else if (sc_body || sc_claw || sc_tail) begin mon_px = 1; mon_c = 12'hE80; end
            2'd2: if (sn_eye || sn_btn) begin mon_px = 1; mon_c = 12'h000; end
                  else if (sn_nose) begin mon_px = 1; mon_c = 12'hF80; end
                  else if (sn_body || sn_head) begin mon_px = 1; mon_c = 12'hFFF; end
            default: if (fi_eye) begin mon_px = 1; mon_c = 12'h000; end
                  else if (fi_core) begin mon_px = 1; mon_c = 12'hFF6; end
                  else if (fi_base || fi_top) begin mon_px = 1; mon_c = 12'hF62; end
        endcase
    end

    wire signed [5:0] hl = dx + 6'sd3, hr = dx - 6'sd3, hy = dy + 6'sd2;
    wire heart_shape = (hl*hl + hy*hy <= 12) || (hr*hr + hy*hy <= 12) ||
                       (dy >= -6'sd2 && dy <= 6'sd4 && $signed({2'b00, ax}) <= 6'sd4 - dy);
    wire in_hearts   = (ty == 5'd0) && (tx >= 6'd1) && (tx <= 6'd3);
    wire heart_full  = (tx - 6'd1) < {4'd0, hearts};

    reg [11:0] c;
    always @(*) begin
        c = BLACK;
        if (active) begin
            case (state)
            S_PLAY: begin
                if      (is_me && (!safe || frame[2])) c = me[11:0];
                else if (monster && mon_px) c = mon_c;
                else if (mover) c = (lx == 4'd0 || lx == 4'd15 || ly == 4'd0 || ly == 4'd15) ? 12'h222 :
                                    (lsum[2] ? 12'hFC2 : 12'h333);
                else if (is_goal) c = GREEN;
                else if (item_px) c = item_c;
                else if (is_coin) c = COIN;
                else              c = biome_c;
                if (dark && !near) c = BLACK;
                if (in_hearts && heart_shape) c = heart_full ? 12'hF33 : 12'h533;
            end
            S_MENU: begin
                c = band;
                if (in_pan)    c = rainbow;
                if (in_panin)  c = 12'h113;
                if (shadow_px) c = 12'h213;
                if (title_px)  c = title_c;
                if (sub_px)    c = 12'hADF;
                if (sel_px)    c = 12'hFE6;
                if (box_sel)   c = box_c;
                else if (box_edge) c = box_c;
                if (num_px)    c = box_sel ? 12'h112 : box_c;
                if (in_c0 || in_c1) c = c_sel ? 12'h335 : 12'h113;
                if (c_edge)    c = c_sel ? rainbow : 12'h557;
                if ((in_s0 || in_s1) && big[12]) c = big[11:0];
                if (hint_px && blink_on) c = rainbow;
                if (ctrl_px)   c = 12'hCCE;
                if (mode_px)   c = chal ? 12'hF96 : 12'h8EF;
            end
            S_WIN: begin
                c = grad_w;
                if (confetti && !on_res) c = conf_c;
                if (on_res)   c = res_in ? 12'h142 : 12'h9EB;
                if (in_il && pic_me[12]) c = pic_me[11:0];
                if (in_ir && pic_tr[12]) c = pic_tr[11:0];
                if (shadow_px) c = 12'h031;
                if (title_px) c = 12'hFE5;
                if (sub_px)   c = 12'hBED;
                if (label_px) c = 12'hFC4;
                if (is_digit) c = 12'hFFF;
                if (in_star)  c = star_lit ? 12'hFE2 : 12'h153;
                if (rule_px)  c = 12'hDFE;
                if (hint_px)  c = 12'hFC4;
            end
            S_TIMEOUT: begin
                c = grad_l;
                if (rain && !on_res) c = 12'hD99;
                if (on_res)   c = res_in ? 12'h411 : 12'hF99;
                if (in_il && pic_me[12]) c = pic_me[11:0];
                if (in_ir && pic_bh[12]) c = pic_bh[11:0];
                if (shadow_px) c = 12'h300;
                if (title_px) c = 12'hFFF;
                if (sub_px)   c = 12'hFCC;
                if (label_px) c = 12'hFC4;
                if (is_digit) c = 12'hFFF;
                if (hint_px)  c = 12'hFC4;
            end
            endcase
        end
    end

    always @(posedge clk) begin
        if (pix_en) begin
            {vga_r, vga_g, vga_b} <= c;
            vga_hs <= hs_in;
            vga_vs <= vs_in;
        end
    end
endmodule

`timescale 1ns / 1ps

module text_gfx(
    input  [9:0] x,
    input  [9:0] y,
    input  [1:0] state,
    input  dead,
    input  [1:0] lvl,
    input  trap,
    input  chal,
    output title_px,
    output shadow_px,
    output mode_px,
    output sub_px,
    output sel_px,
    output num_px,
    output label_px,
    output hint_px,
    output ctrl_px,
    output rule_px
);

    function [4:0] font(input [5:0] ch, input [2:0] row);
        case ({ch, row})
        {6'd1, 3'd0}: font = 5'b01110;
        {6'd1, 3'd1}: font = 5'b10001;
        {6'd1, 3'd2}: font = 5'b10001;
        {6'd1, 3'd3}: font = 5'b11111;
        {6'd1, 3'd4}: font = 5'b10001;
        {6'd1, 3'd5}: font = 5'b10001;
        {6'd1, 3'd6}: font = 5'b10001;
        {6'd2, 3'd0}: font = 5'b11110;
        {6'd2, 3'd1}: font = 5'b10001;
        {6'd2, 3'd2}: font = 5'b10001;
        {6'd2, 3'd3}: font = 5'b11110;
        {6'd2, 3'd4}: font = 5'b10001;
        {6'd2, 3'd5}: font = 5'b10001;
        {6'd2, 3'd6}: font = 5'b11110;
        {6'd3, 3'd0}: font = 5'b01110;
        {6'd3, 3'd1}: font = 5'b10001;
        {6'd3, 3'd2}: font = 5'b10000;
        {6'd3, 3'd3}: font = 5'b10000;
        {6'd3, 3'd4}: font = 5'b10000;
        {6'd3, 3'd5}: font = 5'b10001;
        {6'd3, 3'd6}: font = 5'b01110;
        {6'd4, 3'd0}: font = 5'b11110;
        {6'd4, 3'd1}: font = 5'b10001;
        {6'd4, 3'd2}: font = 5'b10001;
        {6'd4, 3'd3}: font = 5'b10001;
        {6'd4, 3'd4}: font = 5'b10001;
        {6'd4, 3'd5}: font = 5'b10001;
        {6'd4, 3'd6}: font = 5'b11110;
        {6'd5, 3'd0}: font = 5'b11111;
        {6'd5, 3'd1}: font = 5'b10000;
        {6'd5, 3'd2}: font = 5'b10000;
        {6'd5, 3'd3}: font = 5'b11110;
        {6'd5, 3'd4}: font = 5'b10000;
        {6'd5, 3'd5}: font = 5'b10000;
        {6'd5, 3'd6}: font = 5'b11111;
        {6'd6, 3'd0}: font = 5'b01110;
        {6'd6, 3'd1}: font = 5'b10001;
        {6'd6, 3'd2}: font = 5'b10000;
        {6'd6, 3'd3}: font = 5'b10111;
        {6'd6, 3'd4}: font = 5'b10001;
        {6'd6, 3'd5}: font = 5'b10001;
        {6'd6, 3'd6}: font = 5'b01111;
        {6'd7, 3'd0}: font = 5'b10001;
        {6'd7, 3'd1}: font = 5'b10001;
        {6'd7, 3'd2}: font = 5'b10001;
        {6'd7, 3'd3}: font = 5'b11111;
        {6'd7, 3'd4}: font = 5'b10001;
        {6'd7, 3'd5}: font = 5'b10001;
        {6'd7, 3'd6}: font = 5'b10001;
        {6'd8, 3'd0}: font = 5'b01110;
        {6'd8, 3'd1}: font = 5'b00100;
        {6'd8, 3'd2}: font = 5'b00100;
        {6'd8, 3'd3}: font = 5'b00100;
        {6'd8, 3'd4}: font = 5'b00100;
        {6'd8, 3'd5}: font = 5'b00100;
        {6'd8, 3'd6}: font = 5'b01110;
        {6'd9, 3'd0}: font = 5'b10001;
        {6'd9, 3'd1}: font = 5'b10010;
        {6'd9, 3'd2}: font = 5'b10100;
        {6'd9, 3'd3}: font = 5'b11000;
        {6'd9, 3'd4}: font = 5'b10100;
        {6'd9, 3'd5}: font = 5'b10010;
        {6'd9, 3'd6}: font = 5'b10001;
        {6'd10, 3'd0}: font = 5'b10000;
        {6'd10, 3'd1}: font = 5'b10000;
        {6'd10, 3'd2}: font = 5'b10000;
        {6'd10, 3'd3}: font = 5'b10000;
        {6'd10, 3'd4}: font = 5'b10000;
        {6'd10, 3'd5}: font = 5'b10000;
        {6'd10, 3'd6}: font = 5'b11111;
        {6'd11, 3'd0}: font = 5'b10001;
        {6'd11, 3'd1}: font = 5'b11011;
        {6'd11, 3'd2}: font = 5'b10101;
        {6'd11, 3'd3}: font = 5'b10101;
        {6'd11, 3'd4}: font = 5'b10001;
        {6'd11, 3'd5}: font = 5'b10001;
        {6'd11, 3'd6}: font = 5'b10001;
        {6'd12, 3'd0}: font = 5'b10001;
        {6'd12, 3'd1}: font = 5'b11001;
        {6'd12, 3'd2}: font = 5'b10101;
        {6'd12, 3'd3}: font = 5'b10011;
        {6'd12, 3'd4}: font = 5'b10001;
        {6'd12, 3'd5}: font = 5'b10001;
        {6'd12, 3'd6}: font = 5'b10001;
        {6'd13, 3'd0}: font = 5'b01110;
        {6'd13, 3'd1}: font = 5'b10001;
        {6'd13, 3'd2}: font = 5'b10001;
        {6'd13, 3'd3}: font = 5'b10001;
        {6'd13, 3'd4}: font = 5'b10001;
        {6'd13, 3'd5}: font = 5'b10001;
        {6'd13, 3'd6}: font = 5'b01110;
        {6'd14, 3'd0}: font = 5'b11110;
        {6'd14, 3'd1}: font = 5'b10001;
        {6'd14, 3'd2}: font = 5'b10001;
        {6'd14, 3'd3}: font = 5'b11110;
        {6'd14, 3'd4}: font = 5'b10000;
        {6'd14, 3'd5}: font = 5'b10000;
        {6'd14, 3'd6}: font = 5'b10000;
        {6'd15, 3'd0}: font = 5'b11110;
        {6'd15, 3'd1}: font = 5'b10001;
        {6'd15, 3'd2}: font = 5'b10001;
        {6'd15, 3'd3}: font = 5'b11110;
        {6'd15, 3'd4}: font = 5'b10100;
        {6'd15, 3'd5}: font = 5'b10010;
        {6'd15, 3'd6}: font = 5'b10001;
        {6'd16, 3'd0}: font = 5'b01111;
        {6'd16, 3'd1}: font = 5'b10000;
        {6'd16, 3'd2}: font = 5'b10000;
        {6'd16, 3'd3}: font = 5'b01110;
        {6'd16, 3'd4}: font = 5'b00001;
        {6'd16, 3'd5}: font = 5'b00001;
        {6'd16, 3'd6}: font = 5'b11110;
        {6'd17, 3'd0}: font = 5'b11111;
        {6'd17, 3'd1}: font = 5'b00100;
        {6'd17, 3'd2}: font = 5'b00100;
        {6'd17, 3'd3}: font = 5'b00100;
        {6'd17, 3'd4}: font = 5'b00100;
        {6'd17, 3'd5}: font = 5'b00100;
        {6'd17, 3'd6}: font = 5'b00100;
        {6'd18, 3'd0}: font = 5'b10001;
        {6'd18, 3'd1}: font = 5'b10001;
        {6'd18, 3'd2}: font = 5'b10001;
        {6'd18, 3'd3}: font = 5'b10001;
        {6'd18, 3'd4}: font = 5'b10001;
        {6'd18, 3'd5}: font = 5'b10001;
        {6'd18, 3'd6}: font = 5'b01110;
        {6'd19, 3'd0}: font = 5'b10001;
        {6'd19, 3'd1}: font = 5'b10001;
        {6'd19, 3'd2}: font = 5'b10001;
        {6'd19, 3'd3}: font = 5'b10001;
        {6'd19, 3'd4}: font = 5'b10001;
        {6'd19, 3'd5}: font = 5'b01010;
        {6'd19, 3'd6}: font = 5'b00100;
        {6'd20, 3'd0}: font = 5'b10001;
        {6'd20, 3'd1}: font = 5'b10001;
        {6'd20, 3'd2}: font = 5'b10001;
        {6'd20, 3'd3}: font = 5'b10101;
        {6'd20, 3'd4}: font = 5'b10101;
        {6'd20, 3'd5}: font = 5'b10101;
        {6'd20, 3'd6}: font = 5'b01010;
        {6'd21, 3'd0}: font = 5'b10001;
        {6'd21, 3'd1}: font = 5'b10001;
        {6'd21, 3'd2}: font = 5'b01010;
        {6'd21, 3'd3}: font = 5'b00100;
        {6'd21, 3'd4}: font = 5'b01010;
        {6'd21, 3'd5}: font = 5'b10001;
        {6'd21, 3'd6}: font = 5'b10001;
        {6'd22, 3'd0}: font = 5'b10001;
        {6'd22, 3'd1}: font = 5'b10001;
        {6'd22, 3'd2}: font = 5'b01010;
        {6'd22, 3'd3}: font = 5'b00100;
        {6'd22, 3'd4}: font = 5'b00100;
        {6'd22, 3'd5}: font = 5'b00100;
        {6'd22, 3'd6}: font = 5'b00100;
        {6'd23, 3'd0}: font = 5'b11111;
        {6'd23, 3'd1}: font = 5'b00001;
        {6'd23, 3'd2}: font = 5'b00010;
        {6'd23, 3'd3}: font = 5'b00100;
        {6'd23, 3'd4}: font = 5'b01000;
        {6'd23, 3'd5}: font = 5'b10000;
        {6'd23, 3'd6}: font = 5'b11111;
        {6'd24, 3'd0}: font = 5'b01110;
        {6'd24, 3'd1}: font = 5'b10001;
        {6'd24, 3'd2}: font = 5'b10011;
        {6'd24, 3'd3}: font = 5'b10101;
        {6'd24, 3'd4}: font = 5'b11001;
        {6'd24, 3'd5}: font = 5'b10001;
        {6'd24, 3'd6}: font = 5'b01110;
        {6'd25, 3'd0}: font = 5'b00100;
        {6'd25, 3'd1}: font = 5'b01100;
        {6'd25, 3'd2}: font = 5'b00100;
        {6'd25, 3'd3}: font = 5'b00100;
        {6'd25, 3'd4}: font = 5'b00100;
        {6'd25, 3'd5}: font = 5'b00100;
        {6'd25, 3'd6}: font = 5'b01110;
        {6'd26, 3'd0}: font = 5'b01110;
        {6'd26, 3'd1}: font = 5'b10001;
        {6'd26, 3'd2}: font = 5'b00001;
        {6'd26, 3'd3}: font = 5'b00010;
        {6'd26, 3'd4}: font = 5'b00100;
        {6'd26, 3'd5}: font = 5'b01000;
        {6'd26, 3'd6}: font = 5'b11111;
        {6'd27, 3'd0}: font = 5'b11111;
        {6'd27, 3'd1}: font = 5'b00010;
        {6'd27, 3'd2}: font = 5'b00100;
        {6'd27, 3'd3}: font = 5'b00010;
        {6'd27, 3'd4}: font = 5'b00001;
        {6'd27, 3'd5}: font = 5'b10001;
        {6'd27, 3'd6}: font = 5'b01110;
        {6'd28, 3'd0}: font = 5'b00010;
        {6'd28, 3'd1}: font = 5'b00110;
        {6'd28, 3'd2}: font = 5'b01010;
        {6'd28, 3'd3}: font = 5'b10010;
        {6'd28, 3'd4}: font = 5'b11111;
        {6'd28, 3'd5}: font = 5'b00010;
        {6'd28, 3'd6}: font = 5'b00010;
        {6'd29, 3'd0}: font = 5'b11111;
        {6'd29, 3'd1}: font = 5'b10000;
        {6'd29, 3'd2}: font = 5'b11110;
        {6'd29, 3'd3}: font = 5'b00001;
        {6'd29, 3'd4}: font = 5'b00001;
        {6'd29, 3'd5}: font = 5'b10001;
        {6'd29, 3'd6}: font = 5'b01110;
        {6'd30, 3'd0}: font = 5'b00110;
        {6'd30, 3'd1}: font = 5'b01000;
        {6'd30, 3'd2}: font = 5'b10000;
        {6'd30, 3'd3}: font = 5'b11110;
        {6'd30, 3'd4}: font = 5'b10001;
        {6'd30, 3'd5}: font = 5'b10001;
        {6'd30, 3'd6}: font = 5'b01110;
        {6'd31, 3'd0}: font = 5'b11111;
        {6'd31, 3'd1}: font = 5'b00001;
        {6'd31, 3'd2}: font = 5'b00010;
        {6'd31, 3'd3}: font = 5'b00100;
        {6'd31, 3'd4}: font = 5'b01000;
        {6'd31, 3'd5}: font = 5'b01000;
        {6'd31, 3'd6}: font = 5'b01000;
        {6'd32, 3'd0}: font = 5'b01110;
        {6'd32, 3'd1}: font = 5'b10001;
        {6'd32, 3'd2}: font = 5'b10001;
        {6'd32, 3'd3}: font = 5'b01110;
        {6'd32, 3'd4}: font = 5'b10001;
        {6'd32, 3'd5}: font = 5'b10001;
        {6'd32, 3'd6}: font = 5'b01110;
        {6'd33, 3'd0}: font = 5'b01110;
        {6'd33, 3'd1}: font = 5'b10001;
        {6'd33, 3'd2}: font = 5'b10001;
        {6'd33, 3'd3}: font = 5'b01111;
        {6'd33, 3'd4}: font = 5'b00001;
        {6'd33, 3'd5}: font = 5'b00010;
        {6'd33, 3'd6}: font = 5'b01100;
        {6'd34, 3'd0}: font = 5'b00100;
        {6'd34, 3'd1}: font = 5'b00100;
        {6'd34, 3'd2}: font = 5'b00100;
        {6'd34, 3'd3}: font = 5'b00100;
        {6'd34, 3'd4}: font = 5'b00100;
        {6'd34, 3'd5}: font = 5'b00000;
        {6'd34, 3'd6}: font = 5'b00100;
        {6'd35, 3'd0}: font = 5'b00000;
        {6'd35, 3'd1}: font = 5'b01100;
        {6'd35, 3'd2}: font = 5'b01100;
        {6'd35, 3'd3}: font = 5'b00000;
        {6'd35, 3'd4}: font = 5'b01100;
        {6'd35, 3'd5}: font = 5'b01100;
        {6'd35, 3'd6}: font = 5'b00000;
        {6'd36, 3'd0}: font = 5'b00000;
        {6'd36, 3'd1}: font = 5'b00100;
        {6'd36, 3'd2}: font = 5'b00100;
        {6'd36, 3'd3}: font = 5'b11111;
        {6'd36, 3'd4}: font = 5'b00100;
        {6'd36, 3'd5}: font = 5'b00100;
        {6'd36, 3'd6}: font = 5'b00000;
        {6'd37, 3'd0}: font = 5'b00000;
        {6'd37, 3'd1}: font = 5'b00000;
        {6'd37, 3'd2}: font = 5'b00000;
        {6'd37, 3'd3}: font = 5'b11111;
        {6'd37, 3'd4}: font = 5'b00000;
        {6'd37, 3'd5}: font = 5'b00000;
        {6'd37, 3'd6}: font = 5'b00000;
        {6'd38, 3'd0}: font = 5'b00001;
        {6'd38, 3'd1}: font = 5'b00010;
        {6'd38, 3'd2}: font = 5'b00010;
        {6'd38, 3'd3}: font = 5'b00100;
        {6'd38, 3'd4}: font = 5'b01000;
        {6'd38, 3'd5}: font = 5'b01000;
        {6'd38, 3'd6}: font = 5'b10000;
        {6'd39, 3'd0}: font = 5'b11111;
        {6'd39, 3'd1}: font = 5'b10000;
        {6'd39, 3'd2}: font = 5'b10000;
        {6'd39, 3'd3}: font = 5'b11110;
        {6'd39, 3'd4}: font = 5'b10000;
        {6'd39, 3'd5}: font = 5'b10000;
        {6'd39, 3'd6}: font = 5'b10000;
        default: font = 5'b00000;
        endcase
    endfunction

    function [5:0] s_TILT_MAZE(input [4:0] i);
        case (i)
            0: s_TILT_MAZE = 6'd17;
            1: s_TILT_MAZE = 6'd8;
            2: s_TILT_MAZE = 6'd10;
            3: s_TILT_MAZE = 6'd17;
            4: s_TILT_MAZE = 6'd0;
            5: s_TILT_MAZE = 6'd11;
            6: s_TILT_MAZE = 6'd1;
            7: s_TILT_MAZE = 6'd23;
            8: s_TILT_MAZE = 6'd5;
            default: s_TILT_MAZE = 6'd0;
        endcase
    endfunction

    wire [9:0] mt_rx = x - 10'd44;
    wire [9:0] mt_ry = y - 10'd52;
    wire mt_in = (x >= 10'd44) && (x < 10'd620) && (y >= 10'd52) && (y < 10'd108);
    wire [4:0] mt_ci = mt_rx >> 6;
    wire [2:0] mt_gx = mt_rx[5:3];
    wire [2:0] mt_gy = mt_ry[5:3];
    wire [4:0] mt_bits = font(s_TILT_MAZE(mt_ci), mt_gy);
    wire mt_on = mt_in && (mt_gx < 3'd5) && mt_bits[3'd4 - mt_gx];

    wire [9:0] mts_rx = x - 10'd48;
    wire [9:0] mts_ry = y - 10'd56;
    wire mts_in = (x >= 10'd48) && (x < 10'd624) && (y >= 10'd56) && (y < 10'd112);
    wire [4:0] mts_ci = mts_rx >> 6;
    wire [2:0] mts_gx = mts_rx[5:3];
    wire [2:0] mts_gy = mts_ry[5:3];
    wire [4:0] mts_bits = font(s_TILT_MAZE(mts_ci), mts_gy);
    wire mts_on = mts_in && (mts_gx < 3'd5) && mts_bits[3'd4 - mts_gx];

    function [5:0] s_TILT_TO_ROLL__DODGE_THE_MONSTERS(input [4:0] i);
        case (i)
            0: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd17;
            1: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd8;
            2: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd10;
            3: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd17;
            4: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd0;
            5: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd17;
            6: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd13;
            7: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd0;
            8: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd15;
            9: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd13;
            10: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd10;
            11: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd10;
            12: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd0;
            13: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd0;
            14: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd4;
            15: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd13;
            16: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd4;
            17: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd6;
            18: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd5;
            19: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd0;
            20: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd17;
            21: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd7;
            22: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd5;
            23: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd0;
            24: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd11;
            25: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd13;
            26: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd12;
            27: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd16;
            28: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd17;
            29: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd5;
            30: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd15;
            31: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd16;
            default: s_TILT_TO_ROLL__DODGE_THE_MONSTERS = 6'd0;
        endcase
    endfunction

    wire [9:0] mg_rx = x - 10'd67;
    wire [9:0] mg_ry = y - 10'd120;
    wire mg_in = (x >= 10'd67) && (x < 10'd579) && (y >= 10'd120) && (y < 10'd134);
    wire [4:0] mg_ci = mg_rx >> 4;
    wire [2:0] mg_gx = mg_rx[3:1];
    wire [2:0] mg_gy = mg_ry[3:1];
    wire [4:0] mg_bits = font(s_TILT_TO_ROLL__DODGE_THE_MONSTERS(mg_ci), mg_gy);
    wire mg_on = mg_in && (mg_gx < 3'd5) && mg_bits[3'd4 - mg_gx];

    function [5:0] s_SELECT_LEVEL(input [4:0] i);
        case (i)
            0: s_SELECT_LEVEL = 6'd16;
            1: s_SELECT_LEVEL = 6'd5;
            2: s_SELECT_LEVEL = 6'd10;
            3: s_SELECT_LEVEL = 6'd5;
            4: s_SELECT_LEVEL = 6'd3;
            5: s_SELECT_LEVEL = 6'd17;
            6: s_SELECT_LEVEL = 6'd0;
            7: s_SELECT_LEVEL = 6'd10;
            8: s_SELECT_LEVEL = 6'd5;
            9: s_SELECT_LEVEL = 6'd19;
            10: s_SELECT_LEVEL = 6'd5;
            11: s_SELECT_LEVEL = 6'd10;
            default: s_SELECT_LEVEL = 6'd0;
        endcase
    endfunction

    wire [9:0] ml_rx = x - 10'd227;
    wire [9:0] ml_ry = y - 10'd146;
    wire ml_in = (x >= 10'd227) && (x < 10'd419) && (y >= 10'd146) && (y < 10'd160);
    wire [4:0] ml_ci = ml_rx >> 4;
    wire [2:0] ml_gx = ml_rx[3:1];
    wire [2:0] ml_gy = ml_ry[3:1];
    wire [4:0] ml_bits = font(s_SELECT_LEVEL(ml_ci), ml_gy);
    wire ml_on = ml_in && (ml_gx < 3'd5) && ml_bits[3'd4 - ml_gx];

    function [5:0] s_1_2_3_4(input [4:0] i);
        case (i)
            0: s_1_2_3_4 = 6'd25;
            1: s_1_2_3_4 = 6'd0;
            2: s_1_2_3_4 = 6'd26;
            3: s_1_2_3_4 = 6'd0;
            4: s_1_2_3_4 = 6'd27;
            5: s_1_2_3_4 = 6'd0;
            6: s_1_2_3_4 = 6'd28;
            default: s_1_2_3_4 = 6'd0;
        endcase
    endfunction

    wire [9:0] mn_rx = x - 10'd214;
    wire [9:0] mn_ry = y - 10'd174;
    wire mn_in = (x >= 10'd214) && (x < 10'd438) && (y >= 10'd174) && (y < 10'd202);
    wire [4:0] mn_ci = mn_rx >> 5;
    wire [2:0] mn_gx = mn_rx[4:2];
    wire [2:0] mn_gy = mn_ry[4:2];
    wire [4:0] mn_bits = font(s_1_2_3_4(mn_ci), mn_gy);
    wire mn_on = mn_in && (mn_gx < 3'd5) && mn_bits[3'd4 - mn_gx];

    function [5:0] s_SELECT_PLAYER(input [4:0] i);
        case (i)
            0: s_SELECT_PLAYER = 6'd16;
            1: s_SELECT_PLAYER = 6'd5;
            2: s_SELECT_PLAYER = 6'd10;
            3: s_SELECT_PLAYER = 6'd5;
            4: s_SELECT_PLAYER = 6'd3;
            5: s_SELECT_PLAYER = 6'd17;
            6: s_SELECT_PLAYER = 6'd0;
            7: s_SELECT_PLAYER = 6'd14;
            8: s_SELECT_PLAYER = 6'd10;
            9: s_SELECT_PLAYER = 6'd1;
            10: s_SELECT_PLAYER = 6'd22;
            11: s_SELECT_PLAYER = 6'd5;
            12: s_SELECT_PLAYER = 6'd15;
            default: s_SELECT_PLAYER = 6'd0;
        endcase
    endfunction

    wire [9:0] mq_rx = x - 10'd219;
    wire [9:0] mq_ry = y - 10'd228;
    wire mq_in = (x >= 10'd219) && (x < 10'd427) && (y >= 10'd228) && (y < 10'd242);
    wire [4:0] mq_ci = mq_rx >> 4;
    wire [2:0] mq_gx = mq_rx[3:1];
    wire [2:0] mq_gy = mq_ry[3:1];
    wire [4:0] mq_bits = font(s_SELECT_PLAYER(mq_ci), mq_gy);
    wire mq_on = mq_in && (mq_gx < 3'd5) && mq_bits[3'd4 - mq_gx];

    function [5:0] s_PRESS_START(input [4:0] i);
        case (i)
            0: s_PRESS_START = 6'd14;
            1: s_PRESS_START = 6'd15;
            2: s_PRESS_START = 6'd5;
            3: s_PRESS_START = 6'd16;
            4: s_PRESS_START = 6'd16;
            5: s_PRESS_START = 6'd0;
            6: s_PRESS_START = 6'd16;
            7: s_PRESS_START = 6'd17;
            8: s_PRESS_START = 6'd1;
            9: s_PRESS_START = 6'd15;
            10: s_PRESS_START = 6'd17;
            default: s_PRESS_START = 6'd0;
        endcase
    endfunction

    wire [9:0] mp_rx = x - 10'd150;
    wire [9:0] mp_ry = y - 10'd334;
    wire mp_in = (x >= 10'd150) && (x < 10'd502) && (y >= 10'd334) && (y < 10'd362);
    wire [4:0] mp_ci = mp_rx >> 5;
    wire [2:0] mp_gx = mp_rx[4:2];
    wire [2:0] mp_gy = mp_ry[4:2];
    wire [4:0] mp_bits = font(s_PRESS_START(mp_ci), mp_gy);
    wire mp_on = mp_in && (mp_gx < 3'd5) && mp_bits[3'd4 - mp_gx];

    function [5:0] s_SW0M1_LEVEL___SW4_BOYGIRL(input [4:0] i);
        case (i)
            0: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd16;
            1: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd20;
            2: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd24;
            3: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd37;
            4: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd25;
            5: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd0;
            6: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd10;
            7: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd5;
            8: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd19;
            9: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd5;
            10: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd10;
            11: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd0;
            12: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd0;
            13: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd0;
            14: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd16;
            15: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd20;
            16: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd28;
            17: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd0;
            18: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd2;
            19: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd13;
            20: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd22;
            21: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd38;
            22: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd6;
            23: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd8;
            24: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd15;
            25: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd10;
            default: s_SW0M1_LEVEL___SW4_BOYGIRL = 6'd0;
        endcase
    endfunction

    wire [9:0] mc_rx = x - 10'd115;
    wire [9:0] mc_ry = y - 10'd394;
    wire mc_in = (x >= 10'd115) && (x < 10'd531) && (y >= 10'd394) && (y < 10'd408);
    wire [4:0] mc_ci = mc_rx >> 4;
    wire [2:0] mc_gx = mc_rx[3:1];
    wire [2:0] mc_gy = mc_ry[3:1];
    wire [4:0] mc_bits = font(s_SW0M1_LEVEL___SW4_BOYGIRL(mc_ci), mc_gy);
    wire mc_on = mc_in && (mc_gx < 3'd5) && mc_bits[3'd4 - mc_gx];

    function [5:0] s_SW2_TILT___SW3_DARK___SW6_MUTE(input [4:0] i);
        case (i)
            0: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd16;
            1: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd20;
            2: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd26;
            3: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
            4: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd17;
            5: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd8;
            6: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd10;
            7: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd17;
            8: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
            9: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
            10: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
            11: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd16;
            12: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd20;
            13: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd27;
            14: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
            15: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd4;
            16: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd1;
            17: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd15;
            18: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd9;
            19: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
            20: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
            21: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
            22: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd16;
            23: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd20;
            24: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd30;
            25: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
            26: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd11;
            27: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd18;
            28: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd17;
            29: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd5;
            default: s_SW2_TILT___SW3_DARK___SW6_MUTE = 6'd0;
        endcase
    endfunction

    wire [9:0] md_rx = x - 10'd83;
    wire [9:0] md_ry = y - 10'd418;
    wire md_in = (x >= 10'd83) && (x < 10'd563) && (y >= 10'd418) && (y < 10'd432);
    wire [4:0] md_ci = md_rx >> 4;
    wire [2:0] md_gx = md_rx[3:1];
    wire [2:0] md_gy = md_ry[3:1];
    wire [4:0] md_bits = font(s_SW2_TILT___SW3_DARK___SW6_MUTE(md_ci), md_gy);
    wire md_on = md_in && (md_gx < 3'd5) && md_bits[3'd4 - md_gx];

    function [5:0] s_SW5_MODEC_CHALLENGE(input [4:0] i);
        case (i)
            0: s_SW5_MODEC_CHALLENGE = 6'd16;
            1: s_SW5_MODEC_CHALLENGE = 6'd20;
            2: s_SW5_MODEC_CHALLENGE = 6'd29;
            3: s_SW5_MODEC_CHALLENGE = 6'd0;
            4: s_SW5_MODEC_CHALLENGE = 6'd11;
            5: s_SW5_MODEC_CHALLENGE = 6'd13;
            6: s_SW5_MODEC_CHALLENGE = 6'd4;
            7: s_SW5_MODEC_CHALLENGE = 6'd5;
            8: s_SW5_MODEC_CHALLENGE = 6'd35;
            9: s_SW5_MODEC_CHALLENGE = 6'd0;
            10: s_SW5_MODEC_CHALLENGE = 6'd3;
            11: s_SW5_MODEC_CHALLENGE = 6'd7;
            12: s_SW5_MODEC_CHALLENGE = 6'd1;
            13: s_SW5_MODEC_CHALLENGE = 6'd10;
            14: s_SW5_MODEC_CHALLENGE = 6'd10;
            15: s_SW5_MODEC_CHALLENGE = 6'd5;
            16: s_SW5_MODEC_CHALLENGE = 6'd12;
            17: s_SW5_MODEC_CHALLENGE = 6'd6;
            18: s_SW5_MODEC_CHALLENGE = 6'd5;
            default: s_SW5_MODEC_CHALLENGE = 6'd0;
        endcase
    endfunction

    wire [9:0] m1_rx = x - 10'd171;
    wire [9:0] m1_ry = y - 10'd446;
    wire m1_in = (x >= 10'd171) && (x < 10'd475) && (y >= 10'd446) && (y < 10'd460);
    wire [4:0] m1_ci = m1_rx >> 4;
    wire [2:0] m1_gx = m1_rx[3:1];
    wire [2:0] m1_gy = m1_ry[3:1];
    wire [4:0] m1_bits = font(s_SW5_MODEC_CHALLENGE(m1_ci), m1_gy);
    wire m1_on = m1_in && (m1_gx < 3'd5) && m1_bits[3'd4 - m1_gx];

    function [5:0] s_SW5_MODEC_FREE_M_NO_TIMER(input [4:0] i);
        case (i)
            0: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd16;
            1: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd20;
            2: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd29;
            3: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd0;
            4: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd11;
            5: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd13;
            6: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd4;
            7: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd5;
            8: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd35;
            9: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd0;
            10: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd39;
            11: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd15;
            12: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd5;
            13: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd5;
            14: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd0;
            15: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd37;
            16: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd0;
            17: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd12;
            18: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd13;
            19: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd0;
            20: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd17;
            21: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd8;
            22: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd11;
            23: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd5;
            24: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd15;
            default: s_SW5_MODEC_FREE_M_NO_TIMER = 6'd0;
        endcase
    endfunction

    wire [9:0] m0_rx = x - 10'd123;
    wire [9:0] m0_ry = y - 10'd446;
    wire m0_in = (x >= 10'd123) && (x < 10'd523) && (y >= 10'd446) && (y < 10'd460);
    wire [4:0] m0_ci = m0_rx >> 4;
    wire [2:0] m0_gx = m0_rx[3:1];
    wire [2:0] m0_gy = m0_ry[3:1];
    wire [4:0] m0_bits = font(s_SW5_MODEC_FREE_M_NO_TIMER(m0_ci), m0_gy);
    wire m0_on = m0_in && (m0_gx < 3'd5) && m0_bits[3'd4 - m0_gx];

    function [5:0] s_TRAPPEDX(input [4:0] i);
        case (i)
            0: s_TRAPPEDX = 6'd17;
            1: s_TRAPPEDX = 6'd15;
            2: s_TRAPPEDX = 6'd1;
            3: s_TRAPPEDX = 6'd14;
            4: s_TRAPPEDX = 6'd14;
            5: s_TRAPPEDX = 6'd5;
            6: s_TRAPPEDX = 6'd4;
            7: s_TRAPPEDX = 6'd34;
            default: s_TRAPPEDX = 6'd0;
        endcase
    endfunction

    wire [9:0] tp_rx = x - 10'd76;
    wire [9:0] tp_ry = y - 10'd56;
    wire tp_in = (x >= 10'd76) && (x < 10'd588) && (y >= 10'd56) && (y < 10'd112);
    wire [4:0] tp_ci = tp_rx >> 6;
    wire [2:0] tp_gx = tp_rx[5:3];
    wire [2:0] tp_gy = tp_ry[5:3];
    wire [4:0] tp_bits = font(s_TRAPPEDX(tp_ci), tp_gy);
    wire tp_on = tp_in && (tp_gx < 3'd5) && tp_bits[3'd4 - tp_gx];

    wire [9:0] tps_rx = x - 10'd80;
    wire [9:0] tps_ry = y - 10'd60;
    wire tps_in = (x >= 10'd80) && (x < 10'd592) && (y >= 10'd60) && (y < 10'd116);
    wire [4:0] tps_ci = tps_rx >> 6;
    wire [2:0] tps_gx = tps_rx[5:3];
    wire [2:0] tps_gy = tps_ry[5:3];
    wire [4:0] tps_bits = font(s_TRAPPEDX(tps_ci), tps_gy);
    wire tps_on = tps_in && (tps_gx < 3'd5) && tps_bits[3'd4 - tps_gx];

    function [5:0] s_YOU_WINX(input [4:0] i);
        case (i)
            0: s_YOU_WINX = 6'd22;
            1: s_YOU_WINX = 6'd13;
            2: s_YOU_WINX = 6'd18;
            3: s_YOU_WINX = 6'd0;
            4: s_YOU_WINX = 6'd20;
            5: s_YOU_WINX = 6'd8;
            6: s_YOU_WINX = 6'd12;
            7: s_YOU_WINX = 6'd34;
            default: s_YOU_WINX = 6'd0;
        endcase
    endfunction

    wire [9:0] w1_rx = x - 10'd76;
    wire [9:0] w1_ry = y - 10'd40;
    wire w1_in = (x >= 10'd76) && (x < 10'd588) && (y >= 10'd40) && (y < 10'd96);
    wire [4:0] w1_ci = w1_rx >> 6;
    wire [2:0] w1_gx = w1_rx[5:3];
    wire [2:0] w1_gy = w1_ry[5:3];
    wire [4:0] w1_bits = font(s_YOU_WINX(w1_ci), w1_gy);
    wire w1_on = w1_in && (w1_gx < 3'd5) && w1_bits[3'd4 - w1_gx];

    wire [9:0] w1s_rx = x - 10'd80;
    wire [9:0] w1s_ry = y - 10'd44;
    wire w1s_in = (x >= 10'd80) && (x < 10'd592) && (y >= 10'd44) && (y < 10'd100);
    wire [4:0] w1s_ci = w1s_rx >> 6;
    wire [2:0] w1s_gx = w1s_rx[5:3];
    wire [2:0] w1s_gy = w1s_ry[5:3];
    wire [4:0] w1s_bits = font(s_YOU_WINX(w1s_ci), w1s_gy);
    wire w1s_on = w1s_in && (w1s_gx < 3'd5) && w1s_bits[3'd4 - w1s_gx];

    function [5:0] s_TIME_UP(input [4:0] i);
        case (i)
            0: s_TIME_UP = 6'd17;
            1: s_TIME_UP = 6'd8;
            2: s_TIME_UP = 6'd11;
            3: s_TIME_UP = 6'd5;
            4: s_TIME_UP = 6'd0;
            5: s_TIME_UP = 6'd18;
            6: s_TIME_UP = 6'd14;
            default: s_TIME_UP = 6'd0;
        endcase
    endfunction

    wire [9:0] t1s_rx = x - 10'd112;
    wire [9:0] t1s_ry = y - 10'd60;
    wire t1s_in = (x >= 10'd112) && (x < 10'd560) && (y >= 10'd60) && (y < 10'd116);
    wire [4:0] t1s_ci = t1s_rx >> 6;
    wire [2:0] t1s_gx = t1s_rx[5:3];
    wire [2:0] t1s_gy = t1s_ry[5:3];
    wire [4:0] t1s_bits = font(s_TIME_UP(t1s_ci), t1s_gy);
    wire t1s_on = t1s_in && (t1s_gx < 3'd5) && t1s_bits[3'd4 - t1s_gx];

    function [5:0] s_GAME_OVER(input [4:0] i);
        case (i)
            0: s_GAME_OVER = 6'd6;
            1: s_GAME_OVER = 6'd1;
            2: s_GAME_OVER = 6'd11;
            3: s_GAME_OVER = 6'd5;
            4: s_GAME_OVER = 6'd0;
            5: s_GAME_OVER = 6'd13;
            6: s_GAME_OVER = 6'd19;
            7: s_GAME_OVER = 6'd5;
            8: s_GAME_OVER = 6'd15;
            default: s_GAME_OVER = 6'd0;
        endcase
    endfunction

    wire [9:0] gos_rx = x - 10'd48;
    wire [9:0] gos_ry = y - 10'd60;
    wire gos_in = (x >= 10'd48) && (x < 10'd624) && (y >= 10'd60) && (y < 10'd116);
    wire [4:0] gos_ci = gos_rx >> 6;
    wire [2:0] gos_gx = gos_rx[5:3];
    wire [2:0] gos_gy = gos_ry[5:3];
    wire [4:0] gos_bits = font(s_GAME_OVER(gos_ci), gos_gy);
    wire gos_on = gos_in && (gos_gx < 3'd5) && gos_bits[3'd4 - gos_gx];

    function [5:0] s_TIME_P_MOVES_ON_7MSEG(input [4:0] i);
        case (i)
            0: s_TIME_P_MOVES_ON_7MSEG = 6'd17;
            1: s_TIME_P_MOVES_ON_7MSEG = 6'd8;
            2: s_TIME_P_MOVES_ON_7MSEG = 6'd11;
            3: s_TIME_P_MOVES_ON_7MSEG = 6'd5;
            4: s_TIME_P_MOVES_ON_7MSEG = 6'd0;
            5: s_TIME_P_MOVES_ON_7MSEG = 6'd36;
            6: s_TIME_P_MOVES_ON_7MSEG = 6'd0;
            7: s_TIME_P_MOVES_ON_7MSEG = 6'd11;
            8: s_TIME_P_MOVES_ON_7MSEG = 6'd13;
            9: s_TIME_P_MOVES_ON_7MSEG = 6'd19;
            10: s_TIME_P_MOVES_ON_7MSEG = 6'd5;
            11: s_TIME_P_MOVES_ON_7MSEG = 6'd16;
            12: s_TIME_P_MOVES_ON_7MSEG = 6'd0;
            13: s_TIME_P_MOVES_ON_7MSEG = 6'd13;
            14: s_TIME_P_MOVES_ON_7MSEG = 6'd12;
            15: s_TIME_P_MOVES_ON_7MSEG = 6'd0;
            16: s_TIME_P_MOVES_ON_7MSEG = 6'd31;
            17: s_TIME_P_MOVES_ON_7MSEG = 6'd37;
            18: s_TIME_P_MOVES_ON_7MSEG = 6'd16;
            19: s_TIME_P_MOVES_ON_7MSEG = 6'd5;
            20: s_TIME_P_MOVES_ON_7MSEG = 6'd6;
            default: s_TIME_P_MOVES_ON_7MSEG = 6'd0;
        endcase
    endfunction

    wire [9:0] w2_rx = x - 10'd155;
    wire [9:0] w2_ry = y - 10'd112;
    wire w2_in = (x >= 10'd155) && (x < 10'd491) && (y >= 10'd112) && (y < 10'd126);
    wire [4:0] w2_ci = w2_rx >> 4;
    wire [2:0] w2_gx = w2_rx[3:1];
    wire [2:0] w2_gy = w2_ry[3:1];
    wire [4:0] w2_bits = font(s_TIME_P_MOVES_ON_7MSEG(w2_ci), w2_gy);
    wire w2_on = w2_in && (w2_gx < 3'd5) && w2_bits[3'd4 - w2_gx];

    function [5:0] s_BTNCC_NEXT_LEVEL(input [4:0] i);
        case (i)
            0: s_BTNCC_NEXT_LEVEL = 6'd2;
            1: s_BTNCC_NEXT_LEVEL = 6'd17;
            2: s_BTNCC_NEXT_LEVEL = 6'd12;
            3: s_BTNCC_NEXT_LEVEL = 6'd3;
            4: s_BTNCC_NEXT_LEVEL = 6'd35;
            5: s_BTNCC_NEXT_LEVEL = 6'd0;
            6: s_BTNCC_NEXT_LEVEL = 6'd12;
            7: s_BTNCC_NEXT_LEVEL = 6'd5;
            8: s_BTNCC_NEXT_LEVEL = 6'd21;
            9: s_BTNCC_NEXT_LEVEL = 6'd17;
            10: s_BTNCC_NEXT_LEVEL = 6'd0;
            11: s_BTNCC_NEXT_LEVEL = 6'd10;
            12: s_BTNCC_NEXT_LEVEL = 6'd5;
            13: s_BTNCC_NEXT_LEVEL = 6'd19;
            14: s_BTNCC_NEXT_LEVEL = 6'd5;
            15: s_BTNCC_NEXT_LEVEL = 6'd10;
            default: s_BTNCC_NEXT_LEVEL = 6'd0;
        endcase
    endfunction

    wire [9:0] w4_rx = x - 10'd195;
    wire [9:0] w4_ry = y - 10'd452;
    wire w4_in = (x >= 10'd195) && (x < 10'd451) && (y >= 10'd452) && (y < 10'd466);
    wire [4:0] w4_ci = w4_rx >> 4;
    wire [2:0] w4_gx = w4_rx[3:1];
    wire [2:0] w4_gy = w4_ry[3:1];
    wire [4:0] w4_bits = font(s_BTNCC_NEXT_LEVEL(w4_ci), w4_gy);
    wire w4_on = w4_in && (w4_gx < 3'd5) && w4_bits[3'd4 - w4_gx];

    wire [9:0] t1_rx = x - 10'd108;
    wire [9:0] t1_ry = y - 10'd56;
    wire t1_in = (x >= 10'd108) && (x < 10'd556) && (y >= 10'd56) && (y < 10'd112);
    wire [4:0] t1_ci = t1_rx >> 6;
    wire [2:0] t1_gx = t1_rx[5:3];
    wire [2:0] t1_gy = t1_ry[5:3];
    wire [4:0] t1_bits = font(s_TIME_UP(t1_ci), t1_gy);
    wire t1_on = t1_in && (t1_gx < 3'd5) && t1_bits[3'd4 - t1_gx];

    wire [9:0] go_rx = x - 10'd44;
    wire [9:0] go_ry = y - 10'd56;
    wire go_in = (x >= 10'd44) && (x < 10'd620) && (y >= 10'd56) && (y < 10'd112);
    wire [4:0] go_ci = go_rx >> 6;
    wire [2:0] go_gx = go_rx[5:3];
    wire [2:0] go_gy = go_ry[5:3];
    wire [4:0] go_bits = font(s_GAME_OVER(go_ci), go_gy);
    wire go_on = go_in && (go_gx < 3'd5) && go_bits[3'd4 - go_gx];

    function [5:0] s_TRY_AGAIN(input [4:0] i);
        case (i)
            0: s_TRY_AGAIN = 6'd17;
            1: s_TRY_AGAIN = 6'd15;
            2: s_TRY_AGAIN = 6'd22;
            3: s_TRY_AGAIN = 6'd0;
            4: s_TRY_AGAIN = 6'd1;
            5: s_TRY_AGAIN = 6'd6;
            6: s_TRY_AGAIN = 6'd1;
            7: s_TRY_AGAIN = 6'd8;
            8: s_TRY_AGAIN = 6'd12;
            default: s_TRY_AGAIN = 6'd0;
        endcase
    endfunction

    wire [9:0] t2_rx = x - 10'd182;
    wire [9:0] t2_ry = y - 10'd136;
    wire t2_in = (x >= 10'd182) && (x < 10'd470) && (y >= 10'd136) && (y < 10'd164);
    wire [4:0] t2_ci = t2_rx >> 5;
    wire [2:0] t2_gx = t2_rx[4:2];
    wire [2:0] t2_gy = t2_ry[4:2];
    wire [4:0] t2_bits = font(s_TRY_AGAIN(t2_ci), t2_gy);
    wire t2_on = t2_in && (t2_gx < 3'd5) && t2_bits[3'd4 - t2_gx];

    function [5:0] s_BTNCC_MENU(input [4:0] i);
        case (i)
            0: s_BTNCC_MENU = 6'd2;
            1: s_BTNCC_MENU = 6'd17;
            2: s_BTNCC_MENU = 6'd12;
            3: s_BTNCC_MENU = 6'd3;
            4: s_BTNCC_MENU = 6'd35;
            5: s_BTNCC_MENU = 6'd0;
            6: s_BTNCC_MENU = 6'd11;
            7: s_BTNCC_MENU = 6'd5;
            8: s_BTNCC_MENU = 6'd12;
            9: s_BTNCC_MENU = 6'd18;
            default: s_BTNCC_MENU = 6'd0;
        endcase
    endfunction

    wire [9:0] t4_rx = x - 10'd166;
    wire [9:0] t4_ry = y - 10'd360;
    wire t4_in = (x >= 10'd166) && (x < 10'd486) && (y >= 10'd360) && (y < 10'd388);
    wire [4:0] t4_ci = t4_rx >> 5;
    wire [2:0] t4_gx = t4_rx[4:2];
    wire [2:0] t4_gy = t4_ry[4:2];
    wire [4:0] t4_bits = font(s_BTNCC_MENU(t4_ci), t4_gy);
    wire t4_on = t4_in && (t4_gx < 3'd5) && t4_bits[3'd4 - t4_gx];

    function [5:0] s_SCORE(input [4:0] i);
        case (i)
            0: s_SCORE = 6'd16;
            1: s_SCORE = 6'd3;
            2: s_SCORE = 6'd13;
            3: s_SCORE = 6'd15;
            4: s_SCORE = 6'd5;
            default: s_SCORE = 6'd0;
        endcase
    endfunction

    wire [9:0] sc_rx = x - 10'd246;
    wire [9:0] sc_ry = y - 10'd190;
    wire sc_in = (x >= 10'd246) && (x < 10'd406) && (y >= 10'd190) && (y < 10'd218);
    wire [4:0] sc_ci = sc_rx >> 5;
    wire [2:0] sc_gx = sc_rx[4:2];
    wire [2:0] sc_gy = sc_ry[4:2];
    wire [4:0] sc_bits = font(s_SCORE(sc_ci), sc_gy);
    wire sc_on = sc_in && (sc_gx < 3'd5) && sc_bits[3'd4 - sc_gx];

    function [5:0] s_2_STARSC_100_P_2_HEARTS(input [4:0] i);
        case (i)
            0: s_2_STARSC_100_P_2_HEARTS = 6'd26;
            1: s_2_STARSC_100_P_2_HEARTS = 6'd0;
            2: s_2_STARSC_100_P_2_HEARTS = 6'd16;
            3: s_2_STARSC_100_P_2_HEARTS = 6'd17;
            4: s_2_STARSC_100_P_2_HEARTS = 6'd1;
            5: s_2_STARSC_100_P_2_HEARTS = 6'd15;
            6: s_2_STARSC_100_P_2_HEARTS = 6'd16;
            7: s_2_STARSC_100_P_2_HEARTS = 6'd35;
            8: s_2_STARSC_100_P_2_HEARTS = 6'd0;
            9: s_2_STARSC_100_P_2_HEARTS = 6'd25;
            10: s_2_STARSC_100_P_2_HEARTS = 6'd24;
            11: s_2_STARSC_100_P_2_HEARTS = 6'd24;
            12: s_2_STARSC_100_P_2_HEARTS = 6'd0;
            13: s_2_STARSC_100_P_2_HEARTS = 6'd36;
            14: s_2_STARSC_100_P_2_HEARTS = 6'd0;
            15: s_2_STARSC_100_P_2_HEARTS = 6'd26;
            16: s_2_STARSC_100_P_2_HEARTS = 6'd0;
            17: s_2_STARSC_100_P_2_HEARTS = 6'd7;
            18: s_2_STARSC_100_P_2_HEARTS = 6'd5;
            19: s_2_STARSC_100_P_2_HEARTS = 6'd1;
            20: s_2_STARSC_100_P_2_HEARTS = 6'd15;
            21: s_2_STARSC_100_P_2_HEARTS = 6'd17;
            22: s_2_STARSC_100_P_2_HEARTS = 6'd16;
            default: s_2_STARSC_100_P_2_HEARTS = 6'd0;
        endcase
    endfunction

    wire [9:0] r0a_rx = x - 10'd139;
    wire [9:0] r0a_ry = y - 10'd404;
    wire r0a_in = (x >= 10'd139) && (x < 10'd507) && (y >= 10'd404) && (y < 10'd418);
    wire [4:0] r0a_ci = r0a_rx >> 4;
    wire [2:0] r0a_gx = r0a_rx[3:1];
    wire [2:0] r0a_gy = r0a_ry[3:1];
    wire [4:0] r0a_bits = font(s_2_STARSC_100_P_2_HEARTS(r0a_ci), r0a_gy);
    wire r0a_on = r0a_in && (r0a_gx < 3'd5) && r0a_bits[3'd4 - r0a_gx];

    function [5:0] s_3_STARSC_200_P_3_HEARTS(input [4:0] i);
        case (i)
            0: s_3_STARSC_200_P_3_HEARTS = 6'd27;
            1: s_3_STARSC_200_P_3_HEARTS = 6'd0;
            2: s_3_STARSC_200_P_3_HEARTS = 6'd16;
            3: s_3_STARSC_200_P_3_HEARTS = 6'd17;
            4: s_3_STARSC_200_P_3_HEARTS = 6'd1;
            5: s_3_STARSC_200_P_3_HEARTS = 6'd15;
            6: s_3_STARSC_200_P_3_HEARTS = 6'd16;
            7: s_3_STARSC_200_P_3_HEARTS = 6'd35;
            8: s_3_STARSC_200_P_3_HEARTS = 6'd0;
            9: s_3_STARSC_200_P_3_HEARTS = 6'd26;
            10: s_3_STARSC_200_P_3_HEARTS = 6'd24;
            11: s_3_STARSC_200_P_3_HEARTS = 6'd24;
            12: s_3_STARSC_200_P_3_HEARTS = 6'd0;
            13: s_3_STARSC_200_P_3_HEARTS = 6'd36;
            14: s_3_STARSC_200_P_3_HEARTS = 6'd0;
            15: s_3_STARSC_200_P_3_HEARTS = 6'd27;
            16: s_3_STARSC_200_P_3_HEARTS = 6'd0;
            17: s_3_STARSC_200_P_3_HEARTS = 6'd7;
            18: s_3_STARSC_200_P_3_HEARTS = 6'd5;
            19: s_3_STARSC_200_P_3_HEARTS = 6'd1;
            20: s_3_STARSC_200_P_3_HEARTS = 6'd15;
            21: s_3_STARSC_200_P_3_HEARTS = 6'd17;
            22: s_3_STARSC_200_P_3_HEARTS = 6'd16;
            default: s_3_STARSC_200_P_3_HEARTS = 6'd0;
        endcase
    endfunction

    wire [9:0] r0b_rx = x - 10'd139;
    wire [9:0] r0b_ry = y - 10'd424;
    wire r0b_in = (x >= 10'd139) && (x < 10'd507) && (y >= 10'd424) && (y < 10'd438);
    wire [4:0] r0b_ci = r0b_rx >> 4;
    wire [2:0] r0b_gx = r0b_rx[3:1];
    wire [2:0] r0b_gy = r0b_ry[3:1];
    wire [4:0] r0b_bits = font(s_3_STARSC_200_P_3_HEARTS(r0b_ci), r0b_gy);
    wire r0b_on = r0b_in && (r0b_gx < 3'd5) && r0b_bits[3'd4 - r0b_gx];

    function [5:0] s_2_STARSC_150_P_2_HEARTS(input [4:0] i);
        case (i)
            0: s_2_STARSC_150_P_2_HEARTS = 6'd26;
            1: s_2_STARSC_150_P_2_HEARTS = 6'd0;
            2: s_2_STARSC_150_P_2_HEARTS = 6'd16;
            3: s_2_STARSC_150_P_2_HEARTS = 6'd17;
            4: s_2_STARSC_150_P_2_HEARTS = 6'd1;
            5: s_2_STARSC_150_P_2_HEARTS = 6'd15;
            6: s_2_STARSC_150_P_2_HEARTS = 6'd16;
            7: s_2_STARSC_150_P_2_HEARTS = 6'd35;
            8: s_2_STARSC_150_P_2_HEARTS = 6'd0;
            9: s_2_STARSC_150_P_2_HEARTS = 6'd25;
            10: s_2_STARSC_150_P_2_HEARTS = 6'd29;
            11: s_2_STARSC_150_P_2_HEARTS = 6'd24;
            12: s_2_STARSC_150_P_2_HEARTS = 6'd0;
            13: s_2_STARSC_150_P_2_HEARTS = 6'd36;
            14: s_2_STARSC_150_P_2_HEARTS = 6'd0;
            15: s_2_STARSC_150_P_2_HEARTS = 6'd26;
            16: s_2_STARSC_150_P_2_HEARTS = 6'd0;
            17: s_2_STARSC_150_P_2_HEARTS = 6'd7;
            18: s_2_STARSC_150_P_2_HEARTS = 6'd5;
            19: s_2_STARSC_150_P_2_HEARTS = 6'd1;
            20: s_2_STARSC_150_P_2_HEARTS = 6'd15;
            21: s_2_STARSC_150_P_2_HEARTS = 6'd17;
            22: s_2_STARSC_150_P_2_HEARTS = 6'd16;
            default: s_2_STARSC_150_P_2_HEARTS = 6'd0;
        endcase
    endfunction

    wire [9:0] r1a_rx = x - 10'd139;
    wire [9:0] r1a_ry = y - 10'd404;
    wire r1a_in = (x >= 10'd139) && (x < 10'd507) && (y >= 10'd404) && (y < 10'd418);
    wire [4:0] r1a_ci = r1a_rx >> 4;
    wire [2:0] r1a_gx = r1a_rx[3:1];
    wire [2:0] r1a_gy = r1a_ry[3:1];
    wire [4:0] r1a_bits = font(s_2_STARSC_150_P_2_HEARTS(r1a_ci), r1a_gy);
    wire r1a_on = r1a_in && (r1a_gx < 3'd5) && r1a_bits[3'd4 - r1a_gx];

    function [5:0] s_3_STARSC_250_P_3_HEARTS(input [4:0] i);
        case (i)
            0: s_3_STARSC_250_P_3_HEARTS = 6'd27;
            1: s_3_STARSC_250_P_3_HEARTS = 6'd0;
            2: s_3_STARSC_250_P_3_HEARTS = 6'd16;
            3: s_3_STARSC_250_P_3_HEARTS = 6'd17;
            4: s_3_STARSC_250_P_3_HEARTS = 6'd1;
            5: s_3_STARSC_250_P_3_HEARTS = 6'd15;
            6: s_3_STARSC_250_P_3_HEARTS = 6'd16;
            7: s_3_STARSC_250_P_3_HEARTS = 6'd35;
            8: s_3_STARSC_250_P_3_HEARTS = 6'd0;
            9: s_3_STARSC_250_P_3_HEARTS = 6'd26;
            10: s_3_STARSC_250_P_3_HEARTS = 6'd29;
            11: s_3_STARSC_250_P_3_HEARTS = 6'd24;
            12: s_3_STARSC_250_P_3_HEARTS = 6'd0;
            13: s_3_STARSC_250_P_3_HEARTS = 6'd36;
            14: s_3_STARSC_250_P_3_HEARTS = 6'd0;
            15: s_3_STARSC_250_P_3_HEARTS = 6'd27;
            16: s_3_STARSC_250_P_3_HEARTS = 6'd0;
            17: s_3_STARSC_250_P_3_HEARTS = 6'd7;
            18: s_3_STARSC_250_P_3_HEARTS = 6'd5;
            19: s_3_STARSC_250_P_3_HEARTS = 6'd1;
            20: s_3_STARSC_250_P_3_HEARTS = 6'd15;
            21: s_3_STARSC_250_P_3_HEARTS = 6'd17;
            22: s_3_STARSC_250_P_3_HEARTS = 6'd16;
            default: s_3_STARSC_250_P_3_HEARTS = 6'd0;
        endcase
    endfunction

    wire [9:0] r1b_rx = x - 10'd139;
    wire [9:0] r1b_ry = y - 10'd424;
    wire r1b_in = (x >= 10'd139) && (x < 10'd507) && (y >= 10'd424) && (y < 10'd438);
    wire [4:0] r1b_ci = r1b_rx >> 4;
    wire [2:0] r1b_gx = r1b_rx[3:1];
    wire [2:0] r1b_gy = r1b_ry[3:1];
    wire [4:0] r1b_bits = font(s_3_STARSC_250_P_3_HEARTS(r1b_ci), r1b_gy);
    wire r1b_on = r1b_in && (r1b_gx < 3'd5) && r1b_bits[3'd4 - r1b_gx];

    function [5:0] s_2_STARSC_170_P_2_HEARTS(input [4:0] i);
        case (i)
            0: s_2_STARSC_170_P_2_HEARTS = 6'd26;
            1: s_2_STARSC_170_P_2_HEARTS = 6'd0;
            2: s_2_STARSC_170_P_2_HEARTS = 6'd16;
            3: s_2_STARSC_170_P_2_HEARTS = 6'd17;
            4: s_2_STARSC_170_P_2_HEARTS = 6'd1;
            5: s_2_STARSC_170_P_2_HEARTS = 6'd15;
            6: s_2_STARSC_170_P_2_HEARTS = 6'd16;
            7: s_2_STARSC_170_P_2_HEARTS = 6'd35;
            8: s_2_STARSC_170_P_2_HEARTS = 6'd0;
            9: s_2_STARSC_170_P_2_HEARTS = 6'd25;
            10: s_2_STARSC_170_P_2_HEARTS = 6'd31;
            11: s_2_STARSC_170_P_2_HEARTS = 6'd24;
            12: s_2_STARSC_170_P_2_HEARTS = 6'd0;
            13: s_2_STARSC_170_P_2_HEARTS = 6'd36;
            14: s_2_STARSC_170_P_2_HEARTS = 6'd0;
            15: s_2_STARSC_170_P_2_HEARTS = 6'd26;
            16: s_2_STARSC_170_P_2_HEARTS = 6'd0;
            17: s_2_STARSC_170_P_2_HEARTS = 6'd7;
            18: s_2_STARSC_170_P_2_HEARTS = 6'd5;
            19: s_2_STARSC_170_P_2_HEARTS = 6'd1;
            20: s_2_STARSC_170_P_2_HEARTS = 6'd15;
            21: s_2_STARSC_170_P_2_HEARTS = 6'd17;
            22: s_2_STARSC_170_P_2_HEARTS = 6'd16;
            default: s_2_STARSC_170_P_2_HEARTS = 6'd0;
        endcase
    endfunction

    wire [9:0] r2a_rx = x - 10'd139;
    wire [9:0] r2a_ry = y - 10'd404;
    wire r2a_in = (x >= 10'd139) && (x < 10'd507) && (y >= 10'd404) && (y < 10'd418);
    wire [4:0] r2a_ci = r2a_rx >> 4;
    wire [2:0] r2a_gx = r2a_rx[3:1];
    wire [2:0] r2a_gy = r2a_ry[3:1];
    wire [4:0] r2a_bits = font(s_2_STARSC_170_P_2_HEARTS(r2a_ci), r2a_gy);
    wire r2a_on = r2a_in && (r2a_gx < 3'd5) && r2a_bits[3'd4 - r2a_gx];

    function [5:0] s_3_STARSC_260_P_3_HEARTS(input [4:0] i);
        case (i)
            0: s_3_STARSC_260_P_3_HEARTS = 6'd27;
            1: s_3_STARSC_260_P_3_HEARTS = 6'd0;
            2: s_3_STARSC_260_P_3_HEARTS = 6'd16;
            3: s_3_STARSC_260_P_3_HEARTS = 6'd17;
            4: s_3_STARSC_260_P_3_HEARTS = 6'd1;
            5: s_3_STARSC_260_P_3_HEARTS = 6'd15;
            6: s_3_STARSC_260_P_3_HEARTS = 6'd16;
            7: s_3_STARSC_260_P_3_HEARTS = 6'd35;
            8: s_3_STARSC_260_P_3_HEARTS = 6'd0;
            9: s_3_STARSC_260_P_3_HEARTS = 6'd26;
            10: s_3_STARSC_260_P_3_HEARTS = 6'd30;
            11: s_3_STARSC_260_P_3_HEARTS = 6'd24;
            12: s_3_STARSC_260_P_3_HEARTS = 6'd0;
            13: s_3_STARSC_260_P_3_HEARTS = 6'd36;
            14: s_3_STARSC_260_P_3_HEARTS = 6'd0;
            15: s_3_STARSC_260_P_3_HEARTS = 6'd27;
            16: s_3_STARSC_260_P_3_HEARTS = 6'd0;
            17: s_3_STARSC_260_P_3_HEARTS = 6'd7;
            18: s_3_STARSC_260_P_3_HEARTS = 6'd5;
            19: s_3_STARSC_260_P_3_HEARTS = 6'd1;
            20: s_3_STARSC_260_P_3_HEARTS = 6'd15;
            21: s_3_STARSC_260_P_3_HEARTS = 6'd17;
            22: s_3_STARSC_260_P_3_HEARTS = 6'd16;
            default: s_3_STARSC_260_P_3_HEARTS = 6'd0;
        endcase
    endfunction

    wire [9:0] r2b_rx = x - 10'd139;
    wire [9:0] r2b_ry = y - 10'd424;
    wire r2b_in = (x >= 10'd139) && (x < 10'd507) && (y >= 10'd424) && (y < 10'd438);
    wire [4:0] r2b_ci = r2b_rx >> 4;
    wire [2:0] r2b_gx = r2b_rx[3:1];
    wire [2:0] r2b_gy = r2b_ry[3:1];
    wire [4:0] r2b_bits = font(s_3_STARSC_260_P_3_HEARTS(r2b_ci), r2b_gy);
    wire r2b_on = r2b_in && (r2b_gx < 3'd5) && r2b_bits[3'd4 - r2b_gx];

    function [5:0] s_2_STARSC_200_P_2_HEARTS(input [4:0] i);
        case (i)
            0: s_2_STARSC_200_P_2_HEARTS = 6'd26;
            1: s_2_STARSC_200_P_2_HEARTS = 6'd0;
            2: s_2_STARSC_200_P_2_HEARTS = 6'd16;
            3: s_2_STARSC_200_P_2_HEARTS = 6'd17;
            4: s_2_STARSC_200_P_2_HEARTS = 6'd1;
            5: s_2_STARSC_200_P_2_HEARTS = 6'd15;
            6: s_2_STARSC_200_P_2_HEARTS = 6'd16;
            7: s_2_STARSC_200_P_2_HEARTS = 6'd35;
            8: s_2_STARSC_200_P_2_HEARTS = 6'd0;
            9: s_2_STARSC_200_P_2_HEARTS = 6'd26;
            10: s_2_STARSC_200_P_2_HEARTS = 6'd24;
            11: s_2_STARSC_200_P_2_HEARTS = 6'd24;
            12: s_2_STARSC_200_P_2_HEARTS = 6'd0;
            13: s_2_STARSC_200_P_2_HEARTS = 6'd36;
            14: s_2_STARSC_200_P_2_HEARTS = 6'd0;
            15: s_2_STARSC_200_P_2_HEARTS = 6'd26;
            16: s_2_STARSC_200_P_2_HEARTS = 6'd0;
            17: s_2_STARSC_200_P_2_HEARTS = 6'd7;
            18: s_2_STARSC_200_P_2_HEARTS = 6'd5;
            19: s_2_STARSC_200_P_2_HEARTS = 6'd1;
            20: s_2_STARSC_200_P_2_HEARTS = 6'd15;
            21: s_2_STARSC_200_P_2_HEARTS = 6'd17;
            22: s_2_STARSC_200_P_2_HEARTS = 6'd16;
            default: s_2_STARSC_200_P_2_HEARTS = 6'd0;
        endcase
    endfunction

    wire [9:0] r3a_rx = x - 10'd139;
    wire [9:0] r3a_ry = y - 10'd404;
    wire r3a_in = (x >= 10'd139) && (x < 10'd507) && (y >= 10'd404) && (y < 10'd418);
    wire [4:0] r3a_ci = r3a_rx >> 4;
    wire [2:0] r3a_gx = r3a_rx[3:1];
    wire [2:0] r3a_gy = r3a_ry[3:1];
    wire [4:0] r3a_bits = font(s_2_STARSC_200_P_2_HEARTS(r3a_ci), r3a_gy);
    wire r3a_on = r3a_in && (r3a_gx < 3'd5) && r3a_bits[3'd4 - r3a_gx];

    function [5:0] s_3_STARSC_300_P_3_HEARTS(input [4:0] i);
        case (i)
            0: s_3_STARSC_300_P_3_HEARTS = 6'd27;
            1: s_3_STARSC_300_P_3_HEARTS = 6'd0;
            2: s_3_STARSC_300_P_3_HEARTS = 6'd16;
            3: s_3_STARSC_300_P_3_HEARTS = 6'd17;
            4: s_3_STARSC_300_P_3_HEARTS = 6'd1;
            5: s_3_STARSC_300_P_3_HEARTS = 6'd15;
            6: s_3_STARSC_300_P_3_HEARTS = 6'd16;
            7: s_3_STARSC_300_P_3_HEARTS = 6'd35;
            8: s_3_STARSC_300_P_3_HEARTS = 6'd0;
            9: s_3_STARSC_300_P_3_HEARTS = 6'd27;
            10: s_3_STARSC_300_P_3_HEARTS = 6'd24;
            11: s_3_STARSC_300_P_3_HEARTS = 6'd24;
            12: s_3_STARSC_300_P_3_HEARTS = 6'd0;
            13: s_3_STARSC_300_P_3_HEARTS = 6'd36;
            14: s_3_STARSC_300_P_3_HEARTS = 6'd0;
            15: s_3_STARSC_300_P_3_HEARTS = 6'd27;
            16: s_3_STARSC_300_P_3_HEARTS = 6'd0;
            17: s_3_STARSC_300_P_3_HEARTS = 6'd7;
            18: s_3_STARSC_300_P_3_HEARTS = 6'd5;
            19: s_3_STARSC_300_P_3_HEARTS = 6'd1;
            20: s_3_STARSC_300_P_3_HEARTS = 6'd15;
            21: s_3_STARSC_300_P_3_HEARTS = 6'd17;
            22: s_3_STARSC_300_P_3_HEARTS = 6'd16;
            default: s_3_STARSC_300_P_3_HEARTS = 6'd0;
        endcase
    endfunction

    wire [9:0] r3b_rx = x - 10'd139;
    wire [9:0] r3b_ry = y - 10'd424;
    wire r3b_in = (x >= 10'd139) && (x < 10'd507) && (y >= 10'd424) && (y < 10'd438);
    wire [4:0] r3b_ci = r3b_rx >> 4;
    wire [2:0] r3b_gx = r3b_rx[3:1];
    wire [2:0] r3b_gy = r3b_ry[3:1];
    wire [4:0] r3b_bits = font(s_3_STARSC_300_P_3_HEARTS(r3b_ci), r3b_gy);
    wire r3b_on = r3b_in && (r3b_gx < 3'd5) && r3b_bits[3'd4 - r3b_gx];

    assign title_px = (state == 2'd0) ? mt_on : (state == 2'd2) ? w1_on : (state == 2'd3) ? (trap ? tp_on : dead ? go_on : t1_on) : 1'b0;
    assign shadow_px = (state == 2'd0) ? mts_on : (state == 2'd2) ? w1s_on : (state == 2'd3) ? (trap ? tps_on : dead ? gos_on : t1s_on) : 1'b0;
    assign mode_px = (state == 2'd0) ? (chal ? m1_on : m0_on) : 1'b0;
    assign sub_px = (state == 2'd0) ? mg_on : (state == 2'd2) ? w2_on : (state == 2'd3) ? t2_on : 1'b0;
    assign sel_px = (state == 2'd0) ? (ml_on | mq_on) : 1'b0;
    assign num_px = (state == 2'd0) ? mn_on : 1'b0;
    assign label_px = (state == 2'd2 || state == 2'd3) ? sc_on : 1'b0;
    assign hint_px = (state == 2'd0) ? mp_on : (state == 2'd2) ? w4_on : (state == 2'd3) ? t4_on : 1'b0;
    assign ctrl_px = (state == 2'd0) ? (mc_on | md_on) : 1'b0;
    assign rule_px = (state == 2'd2) ? ((lvl == 2'd0) ? (r0a_on | r0b_on) : (lvl == 2'd1) ? (r1a_on | r1b_on) : (lvl == 2'd2) ? (r2a_on | r2b_on) : (r3a_on | r3b_on)) : 1'b0;
endmodule

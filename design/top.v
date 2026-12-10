`timescale 1ns / 1ps
module top(
    input  CLK100MHZ,
    input  CPU_RESETN,
    input  BTNU, BTND, BTNL, BTNR, BTNC,
    input  [6:0] SW,
    output [15:0] LED,
    output [3:0] VGA_R, VGA_G, VGA_B,
    output VGA_HS, VGA_VS,
    output ACL_SCLK, ACL_MOSI, ACL_CSN,
    input  ACL_MISO,
    output [6:0] SEG,
    output DP,
    output [7:0] AN,
    output AUD_PWM,
    output AUD_SD
);
    wire clk = CLK100MHZ;
    wire rst = ~CPU_RESETN;

    reg [6:0] sw0, sw1;
    always @(posedge clk) begin sw0 <= SW; sw1 <= sw0; end
    wire [1:0] sw_level = sw1[1:0];
    wire       sw_tilt  = sw1[2];
    wire       sw_dark  = sw1[3];
    wire       sw_girl  = sw1[4];
    wire       sw_chal  = sw1[5];
    wire       sw_mute  = sw1[6];

    wire pix_en, tick_1k, tick_move, tick_1hz;
    clk_enable u_clk(.clk(clk), .rst(rst), .pix_en(pix_en),
                     .tick_1k(tick_1k), .tick_move(tick_move), .tick_1hz(tick_1hz));

    wire [9:0] x, y; wire hs_i, vs_i, active;
    vga_sync u_vga(.clk(clk), .rst(rst), .pix_en(pix_en),
                   .x(x), .y(y), .hsync(hs_i), .vsync(vs_i), .active(active));

    wire pu, pd, pl, pr, pc;
    wire lu, ld, ll, lr, lc;
    debouncer d_u(.clk(clk), .rst(rst), .tick_1k(tick_1k), .btn_in(BTNU), .level(lu), .pulse(pu));
    debouncer d_d(.clk(clk), .rst(rst), .tick_1k(tick_1k), .btn_in(BTND), .level(ld), .pulse(pd));
    debouncer d_l(.clk(clk), .rst(rst), .tick_1k(tick_1k), .btn_in(BTNL), .level(ll), .pulse(pl));
    debouncer d_r(.clk(clk), .rst(rst), .tick_1k(tick_1k), .btn_in(BTNR), .level(lr), .pulse(pr));
    debouncer d_c(.clk(clk), .rst(rst), .tick_1k(tick_1k), .btn_in(BTNC), .level(lc), .pulse(pc));
    wire [3:0] btn_dir = {pr, pl, pd, pu};

    wire load;

    wire [4:0]  rom_row_c; wire [39:0] rom_c;
    wire [39:0] spc_a, spc_b, spc_c;
    wire caught, burned, lava_hot, busy;
    wire mon_r, mon_hit, mon_safe, dead; wire [1:0] hearts;
    wire [39:0] got_b, got_c;
    wire [5:0] qx, qx2; wire [4:0] qy, qy2; wire mv_b, mv_c, mv_r, mv_crush;
    wire [1:0]  jumps; wire jumped;
    wire [2:0]  item_type;
    wire got_clock, got_gem, got_jump, got_any, lantern_on, boots_on;

    wire signed [7:0] ax, ay; wire a_valid;
    adxl362_spi u_spi(.clk(clk), .rst(rst), .ACL_SCLK(ACL_SCLK), .ACL_MOSI(ACL_MOSI),
                      .ACL_CSN(ACL_CSN), .ACL_MISO(ACL_MISO),
                      .x_data(ax), .y_data(ay), .data_valid(a_valid));
    wire signed [7:0] cx, cy; wire calibrating;
    tilt_calib u_cal(.clk(clk), .rst(rst), .cal(load), .valid(a_valid),
                     .x_raw(ax), .y_raw(ay), .x_out(cx), .y_out(cy),
                     .calibrating(calibrating));
    wire [3:0] tilt_dir; wire [1:0] tilt_speed;
    tilt_decoder #(.INV_X(1), .INV_Y(1), .SWAP_XY(1))
                 u_tilt(.clk(clk), .rst(rst), .x_in(cx), .y_in(cy),
                        .dir(tilt_dir), .speed(tilt_speed));

    wire [3:0] dir;
    input_mux u_mux(.clk(clk), .rst(rst), .tick_1k(tick_1k), .sel_tilt(sw_tilt),
                    .btn_dir(btn_dir), .tilt_dir(tilt_dir), .speed(tilt_speed),
                    .fast(boots_on), .dir(dir));

    wire [1:0] state, level; wire [3:0] levels_done;
    wire at_goal, timeout, moved, wall_hit, trapped;
    reg  lost_trap = 1'b0;
    wire [5:0] px; wire [4:0] py;

    wire [4:0]  rom_row_a, rom_row_b;
    wire [39:0] rom_a, rom_b;
    maze_rom u_rom(.level(state == 2'd0 ? sw_level : level),
                   .row_a(rom_row_a), .row_b(rom_row_b),
                   .row_c(rom_row_c), .data_c(rom_c),
                   .spc_a(spc_a), .spc_b(spc_b), .spc_c(spc_c),
                   .data_a(rom_a), .data_b(rom_b));

    reg girl = 1'b0;
    always @(posedge clk) begin
        if (rst) girl <= 1'b0;
        else if (state == 2'd0) girl <= sw_girl;
    end

    reg chal = 1'b1;
    always @(posedge clk) begin
        if (rst) chal <= 1'b1;
        else if (state == 2'd0) chal <= sw_chal;
    end

    wire dark_on;
    dark_ctrl u_dark(.clk(clk), .rst(rst), .load(load), .play(state == 2'd1), .tick_1k(tick_1k),
                     .challenge(chal), .sw_dark(sw_dark), .dark(dark_on));

    movers u_mov(.clk(clk), .rst(rst), .load(load), .play(state == 2'd1), .tick_1k(tick_1k),
                 .level(level), .px(px), .py(py), .qx(qx), .qy(qy), .qx2(qx2), .qy2(qy2),
                 .rx(x[9:4]), .ry(y[8:4]), .mv_b(mv_b), .mv_c(mv_c), .mv_r(mv_r), .crush(mv_crush));

    monsters u_mon(.clk(clk), .rst(rst), .load(load), .play(state == 2'd1), .tick_1k(tick_1k),
                   .level(level), .px(px), .py(py), .rx(x[9:4]), .ry(y[8:4]),
                   .hazard(burned | mv_crush),
                   .mon_r(mon_r), .hit(mon_hit), .hearts(hearts), .safe(mon_safe), .dead(dead));

    items u_items(.clk(clk), .rst(rst), .load(load), .tick_1k(tick_1k), .level(level),
                  .moved(moved), .px(px), .py(py), .rx(x[9:4]), .ry(y[8:4]),
                  .item_r(item_type), .got_clock(got_clock), .got_gem(got_gem),
                  .got_jump(got_jump), .got_any(got_any),
                  .lantern_on(lantern_on), .boots_on(boots_on));

    player_ctrl u_player(.clk(clk), .rst(rst), .load(load), .play(state == 2'd1),
                         .tick_1k(tick_1k), .biome(level),
                         .dir(dir), .rom_data(rom_b), .spc_b(spc_b), .rom_row(rom_row_b),
                         .rom_data_c(rom_c), .spc_c(spc_c), .rom_row_c(rom_row_c),
                         .got_b(got_b), .got_c(got_c),
                         .mv_b(mv_b), .mv_c(mv_c), .qx(qx), .qy(qy), .qx2(qx2), .qy2(qy2),
                         .caught(caught), .burned(burned), .lava_hot(lava_hot), .busy(busy),
                         .add_jump(got_jump), .jumps(jumps), .jumped(jumped),
                         .px(px), .py(py), .moved(moved), .wall_hit(wall_hit),
                         .at_goal(at_goal),
                         .trapped(trapped));

    game_fsm u_fsm(.clk(clk), .rst(rst), .btnc(pc), .at_goal(at_goal), .timeout(timeout | dead | trapped),
                   .sw_level(sw_level), .state(state), .level(level),
                   .load(load), .levels_done(levels_done));

    wire [15:0] time_bcd, moves_bcd;
    wire [1:0]  star_n; wire star_ding;
    game_timer u_timer(.clk(clk), .rst(rst), .load(load), .level(level), .play(state == 2'd1),
                       .tick_1hz(tick_1hz), .moved(moved), .add_time(got_clock),
                       .time_bcd(time_bcd), .moves_bcd(moves_bcd), .timeout(timeout), .challenge(chal));
    always @(posedge clk) begin
        if (rst || load) lost_trap <= 1'b0;
        else if (state == 2'd1 && trapped) lost_trap <= 1'b1;
    end

    wire [39:0] got_row; wire [15:0] score_bcd; wire coin_pulse;
    coins u_coins(.clk(clk), .rst(rst), .load(load), .moved(moved), .bonus10(got_gem),
                  .px(px), .py(py), .row_r(rom_row_a), .got_row(got_row),
                  .row_b(rom_row_b), .row_c(rom_row_c), .got_b(got_b), .got_c(got_c),
                  .score_bcd(score_bcd), .coin_pulse(coin_pulse));

    stars u_stars(.level(level), .score_bcd(score_bcd), .hearts(hearts), .stars(star_n),
                  .need2(), .need3());

    reg [1:0] state_d;
    always @(posedge clk) state_d <= state;
    wire ev_win  = (state == 2'd2) && (state_d != 2'd2);
    wire ev_lose = (state == 2'd3) && (state_d != 2'd3);
    sound u_snd(.clk(clk), .rst(rst), .tick_1k(tick_1k), .mute(sw_mute),
                .ev_coin(coin_pulse), .ev_wall(wall_hit | caught), .ev_start(load),
                .ev_win(ev_win), .ev_lose(ev_lose | mon_hit), .ev_item(got_any | star_ding), .ev_jump(jumped),
                .AUD_PWM(AUD_PWM), .AUD_SD(AUD_SD));

    renderer u_rend(.clk(clk), .pix_en(pix_en), .x(x), .y(y), .hs_in(hs_i), .vs_in(vs_i),
                    .active(active), .state(state), .dark(dark_on), .level_sel(sw_level),
                    .px(px), .py(py), .rom_row(rom_row_a), .rom_data(rom_a),
                    .got_row(got_row), .score_bcd(score_bcd),
                    .item_type(item_type), .lantern(lantern_on),
                    .biome(state == 2'd0 ? sw_level : level), .spc_row(spc_a), .lava_hot(lava_hot),
                    .monster(mon_r), .hearts(hearts), .safe(mon_safe), .dead(dead), .girl(girl),
                    .stars(star_n), .star_ding(star_ding), .mover(mv_r), .trap(lost_trap), .chal(chal),
                    .vga_r(VGA_R), .vga_g(VGA_G), .vga_b(VGA_B),
                    .vga_hs(VGA_HS), .vga_vs(VGA_VS));

    seven_seg u_seg(.clk(clk), .rst(rst), .tick_1k(tick_1k),
                    .bcd({time_bcd, moves_bcd}),
                    .AN(AN), .SEG(SEG), .DP(DP));

    assign LED = {levels_done, 2'b00, lantern_on, boots_on, jumps, tilt_speed, tilt_dir};
endmodule

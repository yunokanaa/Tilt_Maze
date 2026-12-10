`timescale 1ns / 1ps

module player_ctrl #(
    parameter START_X = 1,  START_Y = 1,
    parameter GOAL_X  = 38, GOAL_Y  = 28,
    parameter STUCK_MS    = 1000,
    parameter SLIDE_MS    = 60,
    parameter LAVA_PERIOD = 4000,
    parameter LAVA_HOT    = 2000
)(
    input  clk,
    input  rst,
    input  load,
    input  play,
    input  tick_1k,
    input  [1:0]  biome,
    input  [3:0]  dir,
    input  [39:0] rom_data,
    input  [39:0] spc_b,
    output [4:0]  rom_row,
    input  [39:0] rom_data_c,
    input  [39:0] spc_c,
    input  [39:0] got_b,
    input  [39:0] got_c,
    output [4:0]  rom_row_c,
    input  mv_b,
    input  mv_c,
    output [5:0]  qx,
    output [4:0]  qy,
    output [5:0]  qx2,
    output [4:0]  qy2,
    input  add_jump,
    output reg [1:0] jumps,
    output reg [5:0] px,
    output reg [4:0] py,
    output reg moved,
    output reg wall_hit,
    output reg jumped,
    output reg caught,
    output burned,
    output lava_hot,
    output busy,
    output at_goal,
    output trapped
);
    localparam FOREST = 2'd0, DESERT = 2'd1, ICE = 2'd2, VOLCANO = 2'd3;

    reg  [3:0]  slide_dir;
    reg  [9:0]  stuck_ms;
    reg  [6:0]  slide_ms;
    reg  [11:0] lava_ms;
    reg         on_spc;

    wire sliding = (slide_dir != 4'd0);

    wire [3:0] in_dir = dir[0] ? 4'b0001 : dir[1] ? 4'b0010 : dir[2] ? 4'b0100 :
                        dir[3] ? 4'b1000 : 4'b0000;

    reg  [1:0] probe;
    wire idle         = !sliding && (in_dir == 4'd0);
    wire [3:0] cur    = sliding ? slide_dir : (in_dir != 4'd0) ? in_dir : (4'b0001 << probe);

    reg [5:0] nx, nx2;
    reg [4:0] ny, ny2;
    always @(*) begin
        nx = px; ny = py; nx2 = px; ny2 = py;
        if      (cur[0]) begin ny = py - 1; ny2 = py - 2; end
        else if (cur[1]) begin ny = py + 1; ny2 = py + 2; end
        else if (cur[2]) begin nx = px - 1; nx2 = px - 2; end
        else if (cur[3]) begin nx = px + 1; nx2 = px + 2; end
    end

    assign rom_row   = ny;
    assign rom_row_c = ny2;
    wire inside1  = (nx <= 6'd39) && (ny <= 5'd29);
    wire crumbled = (biome == VOLCANO) && inside1 && got_b[nx];
    wire blocked  = inside1 ? (rom_data[nx] | crumbled | mv_b) : 1'b1;
    assign qx = nx; assign qy = ny; assign qx2 = nx2; assign qy2 = ny2;
    wire spc_next = inside1 ? spc_b[nx]    : 1'b0;
    wire inside2  = (nx2 >= 6'd1) && (nx2 <= 6'd38) && (ny2 >= 5'd1) && (ny2 <= 5'd28);
    wire can_jump = (jumps != 0) && !mv_b && !mv_c && inside2 && !rom_data_c[nx2] && !(biome == VOLCANO && got_c[nx2]);
    wire spc_land = spc_c[nx2];

    wire open_dir = inside1 ? !(rom_data[nx] | crumbled) : 1'b0;
    wire jump_dir = (jumps != 0) && inside2 && !rom_data_c[nx2] && !(biome == VOLCANO && got_c[nx2]);
    reg  [3:0] seen_open;
    reg  [1:0] scans_closed;
    always @(posedge clk) begin
        if (rst || load || moved) begin
            probe <= 0; seen_open <= 0; scans_closed <= 0;
        end else if (idle) begin
            probe <= probe + 1;
            if (probe == 2'd3) begin
                if ((seen_open | {open_dir | jump_dir, 3'b000}) == 4'd0) begin
                    if (scans_closed != 2'd3) scans_closed <= scans_closed + 1;
                end else scans_closed <= 0;
                seen_open <= 0;
            end else if (open_dir | jump_dir) seen_open[probe] <= 1'b1;
        end
    end
    assign trapped = play && (biome == VOLCANO) && (scans_closed >= 2'd2);

    assign lava_hot = (lava_ms < LAVA_HOT);
    assign busy     = sliding || (stuck_ms != 0);
    assign burned   = play && (biome == VOLCANO) && on_spc && lava_hot;

    always @(posedge clk) begin
        if (rst) lava_ms <= 0;
        else if (tick_1k) lava_ms <= (lava_ms == LAVA_PERIOD - 1) ? 12'd0 : lava_ms + 1;
    end

    task land(input [5:0] tx, input [4:0] ty, input s, input [3:0] d);
        begin
            px <= tx; py <= ty; moved <= 1; on_spc <= s;
            if (biome == DESERT && s) begin stuck_ms <= STUCK_MS; caught <= 1; end
            if (biome == ICE) begin
                if (s) begin slide_dir <= d; slide_ms <= SLIDE_MS; end
                else   slide_dir <= 4'd0;
            end
        end
    endtask

    always @(posedge clk) begin
        moved <= 0; wall_hit <= 0; jumped <= 0; caught <= 0;
        if (rst || load) begin
            px <= START_X; py <= START_Y; jumps <= 0;
            slide_dir <= 0; stuck_ms <= 0; slide_ms <= 0; on_spc <= 0;
        end else begin
            if (add_jump) jumps <= 2'd1;
            if (tick_1k && stuck_ms != 0) stuck_ms <= stuck_ms - 1;
            if (tick_1k && slide_ms != 0) slide_ms <= slide_ms - 1;

            if (play && sliding) begin
                if (slide_ms == 0) begin
                    if (!blocked) land(nx, ny, spc_next, slide_dir);
                    else slide_dir <= 4'd0;
                end
            end else if (play && in_dir != 0 && stuck_ms == 0) begin
                if (!blocked) land(nx, ny, spc_next, in_dir);
                else if (can_jump) begin
                    land(nx2, ny2, spc_land, in_dir);
                    jumped <= 1; jumps <= jumps - 1;
                end
                else wall_hit <= 1;
            end
        end
    end

    assign at_goal = (px == GOAL_X) && (py == GOAL_Y);
endmodule

`timescale 1ns / 1ps

module tb_player_ctrl;
    reg clk = 0, rst = 1, load = 0, play = 0;
    reg [3:0] dir = 0;
    reg [1:0] level = 2'd0;
    wire [4:0] rom_row, rom_row_c; wire [39:0] rom_data, rom_data_c, spc_b, spc_c;
    reg  add_jump = 0, mvb = 0; wire [1:0] jumps; wire jumped;
    wire [5:0] px; wire [4:0] py;
    wire moved, wall_hit, at_goal;

    maze_rom rom(.level(level), .row_a(5'd0), .row_b(rom_row), .row_c(rom_row_c), .data_c(rom_data_c), .spc_a(), .spc_b(spc_b), .spc_c(spc_c),
                 .data_a(), .data_b(rom_data));
    player_ctrl dut(.clk(clk), .rst(rst), .load(load), .play(play), .dir(dir), .tick_1k(1'b0), .biome(level),
                    .spc_b(spc_b), .spc_c(spc_c), .caught(), .burned(), .lava_hot(), .busy(),
                    .rom_data(rom_data), .rom_row(rom_row), .px(px), .py(py),
                    .moved(moved), .wall_hit(wall_hit), .at_goal(at_goal),
                    .rom_data_c(rom_data_c), .rom_row_c(rom_row_c),
                    .add_jump(add_jump), .jumps(jumps), .jumped(jumped),
                    .got_b(40'd0), .got_c(40'd0),
                    .mv_b(mvb), .mv_c(1'b0), .qx(), .qy(), .qx2(), .qy2());

    always #5 clk = ~clk;

    integer nmoved = 0, nwall = 0, errors = 0, i;
    always @(posedge clk) begin
        if (moved)    nmoved = nmoved + 1;
        if (wall_hit) nwall  = nwall  + 1;
    end

    localparam U = 4'b0001, D = 4'b0010, L = 4'b0100, R = 4'b1000;
    localparam N = 80;
    reg [3:0] path [0:N-1];
    initial begin
        path[0] = R;
        path[1] = R;
        path[2] = R;
        path[3] = D;
        path[4] = D;
        path[5] = R;
        path[6] = D;
        path[7] = D;
        path[8] = D;
        path[9] = D;
        path[10] = D;
        path[11] = D;
        path[12] = R;
        path[13] = R;
        path[14] = D;
        path[15] = D;
        path[16] = D;
        path[17] = L;
        path[18] = L;
        path[19] = D;
        path[20] = D;
        path[21] = D;
        path[22] = D;
        path[23] = D;
        path[24] = D;
        path[25] = L;
        path[26] = D;
        path[27] = D;
        path[28] = D;
        path[29] = D;
        path[30] = D;
        path[31] = R;
        path[32] = R;
        path[33] = R;
        path[34] = R;
        path[35] = R;
        path[36] = R;
        path[37] = R;
        path[38] = D;
        path[39] = R;
        path[40] = R;
        path[41] = R;
        path[42] = R;
        path[43] = R;
        path[44] = D;
        path[45] = D;
        path[46] = R;
        path[47] = R;
        path[48] = R;
        path[49] = R;
        path[50] = R;
        path[51] = R;
        path[52] = R;
        path[53] = R;
        path[54] = U;
        path[55] = U;
        path[56] = U;
        path[57] = R;
        path[58] = R;
        path[59] = R;
        path[60] = R;
        path[61] = D;
        path[62] = D;
        path[63] = D;
        path[64] = R;
        path[65] = R;
        path[66] = R;
        path[67] = R;
        path[68] = U;
        path[69] = U;
        path[70] = R;
        path[71] = R;
        path[72] = R;
        path[73] = R;
        path[74] = R;
        path[75] = D;
        path[76] = D;
        path[77] = D;
        path[78] = D;
        path[79] = R;
    end

    task step(input [3:0] d);
        begin
            @(posedge clk); dir <= d;
            @(posedge clk); dir <= 0;
            repeat (3) @(posedge clk);
        end
    endtask

    task check(input cond, input [8*36-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s (px=%0d py=%0d)", msg, px, py); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask

    initial begin
        #50 rst = 0;
        @(posedge clk); load <= 1; @(posedge clk); load <= 0; play = 1;
        repeat (3) @(posedge clk);
        check(px == 1 && py == 1, "start tile (1,1)");

        step(U);
        check(px == 1 && py == 1, "top border blocks up");
        step(L);
        check(px == 1 && py == 1, "left border blocks left");
        check(nwall == 2 && nmoved == 0, "2 wall hits, no moves");

        for (i = 0; i < N; i = i + 1) step(path[i]);
        check(px == 38 && py == 28, "reached goal tile (38,28)");
        check(at_goal, "at_goal is high");
        check(nmoved == N, "every path move succeeded");
        check(nwall == 2, "no wall hit along the path");

        @(posedge clk); load <= 1; @(posedge clk); load <= 0; repeat (2) @(posedge clk);
        check(px == 1 && py == 1, "load resets to start");
        check(!at_goal, "at_goal low after load");

        @(posedge clk); add_jump <= 1; @(posedge clk); add_jump <= 0; @(posedge clk);
        check(jumps == 1, "jump item gives 1 charge");
        @(posedge clk); add_jump <= 1; @(posedge clk); add_jump <= 0; @(posedge clk);
        check(jumps == 1, "2nd jump item: still 1 (no stack)");
        nwall = 0;
        step(U);
        check(px == 1 && py == 1 && jumps == 1 && nwall == 1, "no jump over the border");
        for (i = 0; i < 4; i = i + 1) step(path[i]);
        check(px == 4 && py == 2, "walked to (4,2) next to a wall");
        step(L);
        check(px == 2 && py == 2 && jumps == 0 && nwall == 1, "jumped over the wall to (2,2)");
        step(R);
        check(px == 2 && py == 2 && nwall == 2, "no charge left: wall blocks");

        @(posedge clk); load <= 1; @(posedge clk); load <= 0; repeat (2) @(posedge clk);
        @(posedge clk); add_jump <= 1; @(posedge clk); add_jump <= 0; @(posedge clk);
        nwall = 0; mvb = 1;
        step(path[0]);
        check(px == 1 && py == 1 && nwall == 1 && jumps == 1, "moving wall blocks, no jump used");
        mvb = 0;
        step(path[0]);
        check(!(px == 1 && py == 1), "wall gone: the step works");

        if (errors == 0) $display("PASS tb_player_ctrl"); else $display("FAILED tb_player_ctrl");
        $finish;
    end
endmodule

`timescale 1ns / 1ps

module tb_biome;
    reg clk = 0, rst = 1, load = 0, play = 1, tick = 0;
    reg [1:0] level = 0; reg [3:0] dir = 0;
    wire [4:0] rb, rc; wire [39:0] db, dc, sb, sc, gb, gc;
    wire [5:0] px; wire [4:0] py;
    wire moved, wall_hit, jumped, caught, burned, lava_hot, busy, at_goal, trapped; wire [1:0] jumps;
    maze_rom rom(.level(level), .row_a(5'd0), .row_b(rb), .row_c(rc), .data_a(), .data_b(db), .data_c(dc),
                 .spc_a(), .spc_b(sb), .spc_c(sc));
    coins cn(.clk(clk), .rst(rst), .load(load), .moved(moved), .bonus10(1'b0), .px(px), .py(py),
             .row_r(5'd0), .got_row(), .row_b(rb), .row_c(rc), .got_b(gb), .got_c(gc),
             .score_bcd(), .coin_pulse());
    player_ctrl #(.STUCK_MS(5), .SLIDE_MS(2), .LAVA_PERIOD(20), .LAVA_HOT(10)) dut(
        .clk(clk), .rst(rst), .load(load), .play(play), .tick_1k(tick), .biome(level), .dir(dir),
        .rom_data(db), .spc_b(sb), .rom_row(rb), .rom_data_c(dc), .spc_c(sc), .rom_row_c(rc),
        .got_b(gb), .got_c(gc), .mv_b(1'b0), .mv_c(1'b0), .qx(), .qy(), .qx2(), .qy2(),
        .add_jump(1'b0), .jumps(jumps), .px(px), .py(py), .moved(moved), .wall_hit(wall_hit),
        .jumped(jumped), .caught(caught), .burned(burned), .lava_hot(lava_hot), .busy(busy), .at_goal(at_goal), .trapped(trapped));
    always #5 clk = ~clk;
    localparam U = 4'b0001, D = 4'b0010, L = 4'b0100, R = 4'b1000;
    integer errors = 0, ncaught = 0, nwall = 0, k;
    always @(posedge clk) begin if (caught) ncaught = ncaught + 1; if (wall_hit) nwall = nwall + 1; end

    task step(input [3:0] d);
        begin @(posedge clk); dir <= d; @(posedge clk); dir <= 0; repeat (3) @(posedge clk); end
    endtask
    task ticks(input integer n);
        begin for (k = 0; k < n; k = k + 1) begin @(posedge clk); tick <= 1; @(posedge clk); tick <= 0; end end
    endtask
    task start_level(input [1:0] l);
        begin @(posedge clk); level <= l; load <= 1; @(posedge clk); load <= 0; repeat (2) @(posedge clk); end
    endtask
    task check(input cond, input [8*44-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s (px=%0d py=%0d)", msg, px, py); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask

    initial begin
        #40 rst = 0;

        start_level(0);
        step(R); step(R); step(R); step(D); step(D); step(R); step(D); step(D); step(D); step(L);
        check(px == 4 && py == 6, "forest: next to a secret tree");
        step(L);
        check(px == 3 && py == 6, "forest: walked into the secret tree");

        start_level(1);
        step(D); step(D); step(D); step(R); step(R); step(R);
        check(px == 4 && py == 4, "desert: next to quicksand");
        step(D);
        check(px == 4 && py == 5 && ncaught == 1 && busy, "desert: stuck in quicksand");
        step(U);
        check(px == 4 && py == 5, "desert: cannot move while stuck");
        ticks(6);
        check(!busy, "desert: free again after STUCK_MS");
        step(U);
        check(px == 4 && py == 4, "desert: can walk out");

        start_level(2);
        step(D); step(D); step(R); step(R); step(R); step(R); step(R);
        check(px == 6 && py == 3, "ice: next to the ice");
        step(R);
        check(busy, "ice: sliding");
        ticks(200);
        check(!busy && px == 9 && py == 3, "ice: slid to 9,3 and stopped");

        start_level(3);
        step(D); step(D); step(D); step(R); step(R); step(R); step(R); step(U); step(U); step(U); step(R); step(R); step(R); step(D); step(D); step(D); step(R); step(R); step(R); step(U); step(U); step(U); step(R); step(R); step(R); step(R); step(D); step(R); step(D); step(D); step(D); step(D);
        check(px == 16 && py == 6, "volcano: next to lava");
        while (lava_hot) ticks(1);
        step(D);
        check(px == 16 && py == 7 && !burned, "volcano: cool lava is safe");
        while (!lava_hot) ticks(1);
        repeat (3) @(posedge clk);
        check(px == 16 && py == 7 && burned, "volcano: hot lava burns, no respawn");
        while (lava_hot) ticks(1);
        nwall = 0;
        step(U);
        check(px == 16 && py == 7 && nwall == 1, "volcano: walked tile crumbled, no way back");

        start_level(3);
        repeat (20) @(posedge clk);
        check(!trapped, "volcano: not trapped at the start");
        step(D); step(D); step(D); step(R); step(R); step(R); step(R); step(U); step(U); step(U); step(R); step(R); step(R); step(D); step(D); step(D); step(R); step(R); step(R); step(D); step(D);
        check(px == 11 && py == 6, "volcano: reached the dead end");
        repeat (20) @(posedge clk);
        check(trapped, "volcano: no way left -> trapped");
        start_level(0);
        repeat (20) @(posedge clk);
        check(!trapped, "other levels: never trapped");

        if (errors == 0) $display("PASS tb_biome"); else $display("FAILED tb_biome");
        $finish;
    end
endmodule

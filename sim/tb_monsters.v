`timescale 1ns / 1ps

module tb_monsters;
    reg clk = 0, rst = 1, load = 0, play = 1, tick = 0;
    reg [1:0] level = 0; reg hazard = 0;
    reg [5:0] px = 1, rx = 0; reg [4:0] py = 1, ry = 0;
    wire mon_r, hit, safe, dead; wire [1:0] hearts;
    monsters #(.MOVE_MS(3), .SAFE_MS(5)) dut(.clk(clk), .rst(rst), .load(load), .play(play), .tick_1k(tick),
        .level(level), .px(px), .py(py), .rx(rx), .ry(ry), .mon_r(mon_r), .hit(hit), .hearts(hearts),
        .hazard(hazard), .safe(safe), .dead(dead));
    always #5 clk = ~clk;
    integer errors = 0, nhit = 0, k;
    always @(posedge clk) if (hit) nhit = nhit + 1;
    task ticks(input integer n);
        begin for (k = 0; k < n; k = k + 1) begin @(posedge clk); tick <= 1; @(posedge clk); tick <= 0; end end
    endtask
    task look(input [5:0] x, input [4:0] y);
        begin @(posedge clk); rx <= x; ry <= y; repeat (2) @(posedge clk); end
    endtask
    task ball(input [5:0] x, input [4:0] y);
        begin @(posedge clk); px <= x; py <= y; repeat (3) @(posedge clk); end
    endtask
    task check(input cond, input [8*40-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s (hearts=%0d)", msg, hearts); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask

    initial begin
        #30 rst = 0;
        @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        check(hearts == 3 && !dead, "3 hearts at the start");
        look(30, 6); check(mon_r, "monster drawn at (30,6)");
        ticks(3); look(30, 7); check(mon_r, "after one move: (30,7)");
        ticks(3*6); look(30, 13); check(mon_r, "reached the end (30,13)");
        ticks(3); look(30, 12); check(mon_r, "turned round and walks back");

        ball(30, 12);
        check(hearts == 2 && nhit == 1 && safe, "hit: 3 -> 2 hearts, safe time");
        repeat (5) @(posedge clk);
        check(hearts == 2, "no second loss while safe");
        ball(1, 1); ticks(6);
        check(!safe, "safe time over");
        @(posedge clk); ball(dut.mx[0], dut.my[0]); check(hearts == 1, "second hit: 1 heart");
        ball(1, 1); ticks(6); @(posedge clk); ball(dut.mx[0], dut.my[0]);
        check(hearts == 0 && dead, "third hit: 0 hearts, dead");

        @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        check(hearts == 3 && !dead, "load gives 3 hearts again");

        ball(1, 1); ticks(6); nhit = 0;
        @(posedge clk); hazard <= 1; repeat (3) @(posedge clk); hazard <= 0;
        check(hearts == 2 && nhit == 1, "hot lava: 3 -> 2 hearts");

        @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        look(19, 1); check(mon_r, "square: starts at corner (19,1)");
        ticks(3*3); look(22, 1); check(mon_r, "square: top edge to (22,1)");
        ticks(3*3); look(22, 4); check(mon_r, "square: right edge to (22,4)");
        ticks(3*3); look(19, 4); check(mon_r, "square: bottom edge to (19,4)");
        ticks(3*2); look(19, 2); check(mon_r, "square: going up the left edge");
        ticks(3*1); look(19, 1); check(mon_r, "square: lap done, back at (19,1)");
        ticks(3*1); look(20, 1); check(mon_r, "square: keeps going round");

        if (errors == 0) $display("PASS tb_monsters"); else $display("FAILED tb_monsters");
        $finish;
    end
endmodule

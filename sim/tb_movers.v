`timescale 1ns / 1ps

module tb_movers;
    reg clk = 0, rst = 1, load = 0, play = 1, tick = 0;
    reg [1:0] level = 0;
    reg [5:0] px = 1, qx = 0, qx2 = 0, rx = 0; reg [4:0] py = 1, qy = 0, qy2 = 0, ry = 0;
    wire mv_b, mv_c, mv_r, crush;
    movers #(.MOVE_MS(3)) dut(.clk(clk), .rst(rst), .load(load), .play(play), .tick_1k(tick), .level(level),
        .px(px), .py(py), .qx(qx), .qy(qy), .qx2(qx2), .qy2(qy2), .rx(rx), .ry(ry),
        .mv_b(mv_b), .mv_c(mv_c), .mv_r(mv_r), .crush(crush));
    always #5 clk = ~clk;
    integer errors = 0, k;
    task ticks(input integer n);
        begin for (k = 0; k < n; k = k + 1) begin @(posedge clk); tick <= 1; @(posedge clk); tick <= 0; end end
    endtask
    task look(input [5:0] x, input [4:0] y);
        begin @(posedge clk); rx <= x; ry <= y; repeat (2) @(posedge clk); end
    endtask
    task check(input cond, input [8*44-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s", msg); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask
    initial begin
        #30 rst = 0;
        @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        look(32, 25); check(mv_r, "wall drawn at (32,25)");
        ticks(3); look(33, 25); check(mv_r, "moved right to (33,25)");
        look(32, 25); check(!mv_r, "old tile is free");
        ticks(3); look(34, 25); check(mv_r, "reached the end (34,25)");
        ticks(3); look(33, 25); check(mv_r, "turned round: (33,25)");

        @(posedge clk); qx <= 33; qy <= 25; qx2 <= 34; qy2 <= 25; #1;
        @(posedge clk); check(mv_b && !mv_c, "mv_b: wall on the next tile");
        @(posedge clk); qx <= 34; qy <= 25; qx2 <= 33; qy2 <= 25;
        @(posedge clk); check(!mv_b && mv_c, "mv_c: wall on the jump landing");

        @(posedge clk); px <= 32; py <= 25;
        @(posedge clk); check(!crush, "wall next to the ball: no crush yet");
        ticks(3); look(32, 25); check(mv_r && crush, "wall slides onto the ball: crush");
        ticks(3); look(33, 25); check(mv_r && !crush, "wall moves on: crush ends");
        @(posedge clk); px <= 1; py <= 1;

        @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        look(32, 25); check(mv_r, "load puts it back at the start");

        if (errors == 0) $display("PASS tb_movers"); else $display("FAILED tb_movers");
        $finish;
    end
endmodule

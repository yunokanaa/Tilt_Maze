`timescale 1ns / 1ps
module tb_game_timer;
    reg clk = 0, rst = 1, load = 0, play = 0, tick_1hz = 0, moved = 0, add_time = 0, chal = 1;
    wire [15:0] time_bcd, moves_bcd; wire timeout;

    reg [1:0] level = 2'd0;
    game_timer #(.TIME_L1(16'h0100)) dut(.clk(clk), .rst(rst), .load(load), .level(level), .play(play),
        .tick_1hz(tick_1hz), .moved(moved), .add_time(add_time), .challenge(chal),
        .time_bcd(time_bcd), .moves_bcd(moves_bcd), .timeout(timeout));
    always #5 clk = ~clk;

    integer i, errors = 0;
    task pulse_tick; begin @(posedge clk); tick_1hz <= 1; @(posedge clk); tick_1hz <= 0; @(posedge clk); end endtask
    task pulse_move; begin @(posedge clk); moved    <= 1; @(posedge clk); moved    <= 0; @(posedge clk); end endtask

    task check(input cond, input [8*36-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s (time=%h moves=%h)", msg, time_bcd, moves_bcd); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask

    initial begin
        #30 rst = 0; @(posedge clk);
        load <= 1; @(posedge clk); load <= 0; play = 1; @(posedge clk);
        check(time_bcd == 16'h0100 && moves_bcd == 0 && !timeout, "load: time 100, moves 0");

        pulse_tick;
        check(time_bcd == 16'h0099, "BCD borrow 100 -> 099");
        pulse_tick;
        check(time_bcd == 16'h0098, "099 -> 098");

        for (i = 0; i < 9; i = i + 1) pulse_move;
        check(moves_bcd == 16'h0009, "9 moves");
        pulse_move;
        check(moves_bcd == 16'h0010, "BCD carry 9 -> 10");

        for (i = 0; i < 98; i = i + 1) pulse_tick;
        check(time_bcd == 16'h0000 && timeout, "counts down to 0, timeout");
        pulse_tick;
        check(time_bcd == 16'h0000, "stays at 0");

        level = 2'd0; @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        @(posedge clk); add_time <= 1; @(posedge clk); add_time <= 0; @(posedge clk);
        check(time_bcd == 16'h0110, "clock item: 100 -> 110");
        for (i = 0; i < 9; i = i + 1) begin @(posedge clk); add_time <= 1; @(posedge clk); add_time <= 0; end
        @(posedge clk);
        check(time_bcd == 16'h0200, "9 more clocks: 110 -> 200 (carry)");

        level = 2'd1; @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        check(time_bcd == 16'h0090 && moves_bcd == 0, "level 2 loads 90 s");
        level = 2'd3; @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        check(time_bcd == 16'h0120, "level 4 loads 120 s");

        chal = 0; level = 2'd0; @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        check(time_bcd == 16'h0000 && !timeout, "free mode: starts at 0, no timeout");
        for (i = 0; i < 10; i = i + 1) pulse_tick;
        check(time_bcd == 16'h0010 && !timeout, "free mode: counts up 0 -> 10");
        @(posedge clk); add_time <= 1; @(posedge clk); add_time <= 0; @(posedge clk);
        check(time_bcd == 16'h0010, "free mode: clock item ignored");

        if (errors == 0) $display("PASS tb_game_timer"); else $display("FAILED tb_game_timer");
        $finish;
    end
endmodule

`timescale 1ns / 1ps

module tb_coins;
    reg clk = 0, rst = 1, load = 0, moved = 0, bonus10 = 0;
    reg [5:0] px = 1; reg [4:0] py = 1; reg [4:0] row_r = 1;
    wire [39:0] got_row; wire [15:0] score; wire coin_pulse;
    coins dut(.clk(clk), .rst(rst), .load(load), .moved(moved), .bonus10(bonus10), .px(px), .py(py),
              .row_r(row_r), .got_row(got_row), .score_bcd(score), .coin_pulse(coin_pulse));
    always #5 clk = ~clk;

    integer errors = 0, i;
    task step_to(input [5:0] x, input [4:0] y);
        begin
            @(posedge clk); px <= x; py <= y; moved <= 1;
            @(posedge clk); moved <= 0;
            @(posedge clk);
        end
    endtask
    task check(input cond, input [8*40-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s (score=%h)", msg, score); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask

    initial begin
        #30 rst = 0;
        @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        check(score == 16'h0000, "score 0 after load");
        check(got_row[1] == 1'b1 && got_row[2] == 1'b0, "start tile has no coin");

        step_to(2, 1); step_to(3, 1); step_to(3, 2);
        check(score == 16'h0003, "3 new tiles -> 3 points");
        step_to(3, 1); step_to(2, 1);
        check(score == 16'h0003, "walking back gives nothing");
        check(got_row[2] && got_row[3], "row 1 tiles marked collected");

        for (i = 4; i < 16; i = i + 1) step_to(i, 1);
        check(score == 16'h0015, "BCD count 15");

        @(posedge clk); bonus10 <= 1; @(posedge clk); bonus10 <= 0; @(posedge clk);
        check(score == 16'h0025, "gem: 15 + 10 = 25");
        for (i = 0; i < 8; i = i + 1) begin @(posedge clk); bonus10 <= 1; @(posedge clk); bonus10 <= 0; end
        @(posedge clk);
        check(score == 16'h0105, "8 more gems: 25 -> 105 (carry)");
        step_to(38, 28);
        check(score == 16'h0105, "goal tile has no coin");

        @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        check(score == 16'h0000 && got_row[2] == 1'b0, "load brings coins back");

        if (errors == 0) $display("PASS tb_coins"); else $display("FAILED tb_coins");
        $finish;
    end
endmodule

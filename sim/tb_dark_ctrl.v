`timescale 1ns / 1ps

module tb_dark_ctrl;
    reg clk = 0, rst = 1, load = 0, play = 1, tick = 0, chal = 0, sw = 0;
    wire dark;
    dark_ctrl #(.AUTO_MS(10)) dut(.clk(clk), .rst(rst), .load(load), .play(play), .tick_1k(tick),
        .challenge(chal), .sw_dark(sw), .dark(dark));
    always #5 clk = ~clk;
    integer errors = 0, k;
    task ms(input integer n);
        begin for (k = 0; k < n; k = k + 1) begin @(posedge clk); tick <= 1; @(posedge clk); tick <= 0; end end
    endtask
    task start; begin @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk); end endtask
    task flip; begin @(posedge clk); sw <= ~sw; repeat (3) @(posedge clk); end endtask
    task check(input cond, input [8*44-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s", msg); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask
    initial begin
        #30 rst = 0;
        chal = 0; start; ms(30);
        check(!dark, "free mode: stays bright");
        flip; check(dark, "free mode: SW3 up -> dark");
        flip; check(!dark, "free mode: SW3 down -> bright");

        chal = 1; start;
        ms(5);  check(!dark, "challenge: bright before the delay");
        ms(6);  check(dark,  "challenge: dark after the delay");
        flip;   check(!dark, "challenge: SW3 flip turns it off");
        ms(30); check(!dark, "challenge: does not turn on again");
        flip;   check(dark,  "challenge: SW3 flip turns it on");

        @(posedge clk); sw <= 0; start;
        check(!dark, "new level: starts bright again");

        if (errors == 0) $display("PASS tb_dark_ctrl"); else $display("FAILED tb_dark_ctrl");
        $finish;
    end
endmodule

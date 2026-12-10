`timescale 1ns / 1ps
module tb_debouncer;
    reg clk = 0, rst = 1, tick = 0, btn = 0;
    wire level, pulse;

    debouncer #(.STABLE_MS(15)) dut(.clk(clk), .rst(rst), .tick_1k(tick),
                                    .btn_in(btn), .level(level), .pulse(pulse));
    always #5 clk = ~clk;

    reg [3:0] c = 0;
    always @(posedge clk) begin c <= (c == 9) ? 0 : c + 1; tick <= (c == 9); end

    integer npulse = 0, errors = 0;
    always @(posedge clk) if (pulse) npulse = npulse + 1;

    task check(input cond, input [8*32-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s", msg); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask

    initial begin
        #50 rst = 0; #200;
        btn = 1; #500; btn = 0; #1000;
        check(npulse == 0 && level == 0, "glitch ignored");

        btn = 1; #3000;
        check(npulse == 1 && level == 1, "press gives 1 pulse");
        btn = 0; #3000;
        check(npulse == 1 && level == 0, "release gives no pulse");

        btn = 1; #100; btn = 0; #100; btn = 1; #100; btn = 0; #100; btn = 1;
        #3000;
        check(npulse == 2 && level == 1, "bounce -> single pulse");

        if (errors == 0) $display("PASS tb_debouncer"); else $display("FAILED tb_debouncer");
        $finish;
    end
endmodule

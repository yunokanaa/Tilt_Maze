`timescale 1ns / 1ps
module tb_clk_enable;
    reg clk = 0, rst = 1;
    wire pix_en, t1k, tmv, t1hz;

    clk_enable #(.DIV_1K(10), .DIV_MOVE(20), .DIV_1HZ(40)) dut (
        .clk(clk), .rst(rst), .pix_en(pix_en),
        .tick_1k(t1k), .tick_move(tmv), .tick_1hz(t1hz));

    always #5 clk = ~clk;

    integer n_pix = 0, n_1k = 0, n_mv = 0, n_1hz = 0, errors = 0;
    always @(posedge clk) if (!rst) begin
        if (pix_en) n_pix = n_pix + 1;
        if (t1k)    n_1k  = n_1k  + 1;
        if (tmv)    n_mv  = n_mv  + 1;
        if (t1hz)   n_1hz = n_1hz + 1;
    end

    task chk(input integer got, input integer exp, input [8*12-1:0] name);
        begin
            if (got < exp-1 || got > exp+1) begin
                $display("FAIL %0s: got %0d expected %0d", name, got, exp);
                errors = errors + 1;
            end else $display("ok   %0s: %0d", name, got);
        end
    endtask

    initial begin
        #52 rst = 0;
        #4000;
        chk(n_pix, 100, "pix_en");
        chk(n_1k,   40, "tick_1k");
        chk(n_mv,   20, "tick_move");
        chk(n_1hz,  10, "tick_1hz");
        if (errors == 0) $display("PASS tb_clk_enable"); else $display("FAILED tb_clk_enable");
        $finish;
    end
endmodule

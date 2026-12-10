`timescale 1ns / 1ps

module tb_items;
    reg clk = 0, rst = 1, load = 0, tick = 0, moved = 0;
    reg [1:0] level = 2'd1;
    reg [5:0] px = 1, rx = 0; reg [4:0] py = 1, ry = 0;
    wire [2:0] item_r; wire got_clock, got_gem, got_jump, got_any, lantern_on, boots_on;
    items #(.LANTERN_MS(20), .BOOTS_MS(10)) dut(.clk(clk), .rst(rst), .load(load), .tick_1k(tick),
        .level(level), .moved(moved), .px(px), .py(py), .rx(rx), .ry(ry), .item_r(item_r),
        .got_clock(got_clock), .got_gem(got_gem), .got_jump(got_jump), .got_any(got_any),
        .lantern_on(lantern_on), .boots_on(boots_on));
    always #5 clk = ~clk;

    integer n_clock = 0, n_gem = 0, n_jump = 0, n_any = 0, errors = 0;
    always @(posedge clk) begin
        if (got_clock) n_clock = n_clock + 1;
        if (got_gem)   n_gem   = n_gem + 1;
        if (got_jump)  n_jump  = n_jump + 1;
        if (got_any)   n_any   = n_any + 1;
    end
    task visit(input [5:0] x, input [4:0] y);
        begin @(posedge clk); px <= x; py <= y; moved <= 1; @(posedge clk); moved <= 0; repeat (2) @(posedge clk); end
    endtask
    task look(input [5:0] x, input [4:0] y);
        begin @(posedge clk); rx <= x; ry <= y; repeat (2) @(posedge clk); end
    endtask
    task ms(input integer n);
        integer k; begin for (k = 0; k < n; k = k + 1) begin @(posedge clk); tick <= 1; @(posedge clk); tick <= 0; end end
    endtask
    task check(input cond, input [8*40-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s", msg); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask

    initial begin
        #30 rst = 0;
        @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        look(15, 28); check(item_r == 3'd1, "clock drawn at (15,28)");
        look(3, 23); check(item_r == 3'd2, "gem drawn at (3,23)");
        look(2, 1);  check(item_r == 3'd0, "no item on a plain tile");

        visit(2, 1); check(n_any == 0, "plain tile: no pickup");
        visit(15, 28); check(n_clock == 1 && n_any == 1, "clock picked up");
        look(15, 28); check(item_r == 3'd0, "clock hidden after pickup");
        visit(15, 28); check(n_clock == 1, "second visit: nothing");
        visit(3, 23); check(n_gem == 1, "gem picked up");
        visit(2, 6); check(n_jump == 1, "jump picked up");
        visit(5, 12); check(lantern_on, "lantern on");
        visit(11, 17); check(boots_on, "boots on");
        ms(12); check(!boots_on && lantern_on, "boots end first (10 ms here)");
        ms(10); check(!lantern_on, "lantern ends (20 ms here)");

        @(posedge clk); load <= 1; @(posedge clk); load <= 0; @(posedge clk);
        look(15, 28); check(item_r == 3'd1, "load brings the clock back");
        visit(15, 28); check(n_clock == 2, "clock can be picked up again");

        if (errors == 0) $display("PASS tb_items"); else $display("FAILED tb_items");
        $finish;
    end
endmodule

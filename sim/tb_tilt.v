`timescale 1ns / 1ps

module tb_tilt;
    reg clk = 0, rst = 1, cal = 0, valid = 0, sel_tilt = 1, tick = 0, fast = 0;
    reg signed [7:0] xr = 0, yr = 0;
    reg [3:0] btn = 0;
    wire signed [7:0] cx, cy; wire calibrating;
    wire [3:0] tdir, dir; wire [1:0] speed;

    tilt_calib  c(.clk(clk), .rst(rst), .cal(cal), .valid(valid), .x_raw(xr), .y_raw(yr),
                  .x_out(cx), .y_out(cy), .calibrating(calibrating));
    tilt_decoder d(.clk(clk), .rst(rst), .x_in(cx), .y_in(cy), .dir(tdir), .speed(speed));
    input_mux   m(.clk(clk), .rst(rst), .tick_1k(tick), .sel_tilt(sel_tilt),
                  .btn_dir(btn), .tilt_dir(tdir), .speed(speed), .fast(fast), .dir(dir));
    always #5 clk = ~clk;

    integer cyc = 0, msn = 0;
    always @(posedge clk) begin
        cyc = (cyc == 9) ? 0 : cyc + 1; tick <= (cyc == 9);
        if (cyc == 9) msn = msn + 1;
        valid <= (cyc == 9) && (msn % 2 == 0);
    end
    integer steps = 0;
    always @(posedge clk) if (dir != 0) steps = steps + 1;

    integer errors = 0;
    task wait_ms(input integer n); begin repeat (n * 10) @(posedge clk); end endtask
    task check(input cond, input [8*44-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s (cx=%0d cy=%0d dir=%b speed=%0d steps=%0d)", msg, cx, cy, tdir, speed, steps); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask
    task run_speed(input signed [7:0] x, input [3:0] want_dir, input [1:0] want_spd,
                   input integer lo, input integer hi, input [8*44-1:0] msg);
        begin
            xr = x; wait_ms(30);
            check(tdir == want_dir && speed == want_spd, msg);
            steps = 0; wait_ms(1000);
            if (steps < lo || steps > hi) begin
                $display("FAIL: %0s steps/s = %0d (want %0d..%0d)", msg, steps, lo, hi); errors = errors + 1;
            end else $display("ok:   %0s -> %0d steps in 1 s", msg, steps);
            xr = 10; wait_ms(30);
        end
    endtask

    initial begin
        #50 rst = 0;
        xr = 10; yr = -6; wait_ms(20);
        @(posedge clk); cal <= 1; @(posedge clk); cal <= 0;
        @(posedge clk);
        check(calibrating, "calibrating after cal");
        wait_ms(20);
        check(!calibrating, "calibration done after 4 readings");
        check(cx == 0 && cy == 0 && tdir == 0 && speed == 0, "resting offset now reads flat");
        steps = 0; wait_ms(500);
        check(steps == 0, "flat board: no moves");

        run_speed(10 + 26, 4'b1000, 2'd1, 4, 4,   "small tilt right: speed 1");
        run_speed(10 + 38, 4'b1000, 2'd2, 7, 7,   "medium tilt right: speed 2");
        run_speed(10 + 60, 4'b1000, 2'd3, 12, 12, "steep tilt right: speed 3");
        run_speed(10 - 60, 4'b0100, 2'd3, 12, 12, "steep tilt left: speed 3");
        fast = 1;
        run_speed(10 + 26, 4'b1000, 2'd1, 8, 8,   "boots, speed 1: twice as fast");
        run_speed(10 + 60, 4'b1000, 2'd3, 25, 25, "boots, speed 3: twice as fast");
        fast = 0;

        yr = -6 + 40; wait_ms(30);
        check(tdir == 4'b0001 && speed == 2'd2, "tilt on Y: up, speed 2");
        yr = -6; wait_ms(30);

        sel_tilt = 0; steps = 0;
        @(posedge clk); btn <= 4'b0010; @(posedge clk); btn <= 0; wait_ms(5);
        check(steps == 1, "button mode: one press = one step");

        if (errors == 0) $display("PASS tb_tilt"); else $display("FAILED tb_tilt");
        $finish;
    end
endmodule

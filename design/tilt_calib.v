`timescale 1ns / 1ps

module tilt_calib(
    input  clk,
    input  rst,
    input  cal,
    input  valid,
    input  signed [7:0] x_raw,
    input  signed [7:0] y_raw,
    output reg signed [7:0] x_out,
    output reg signed [7:0] y_out,
    output reg calibrating
);
    reg signed [7:0] x1, x2, x3, y1, y2, y3;
    reg signed [7:0] zx, zy;
    reg [2:0] ncal;

    wire signed [9:0] sx = x_raw + x1 + x2 + x3;
    wire signed [9:0] sy = y_raw + y1 + y2 + y3;
    wire signed [7:0] avx = sx >>> 2;
    wire signed [7:0] avy = sy >>> 2;
    wire signed [8:0] dx = avx - zx;
    wire signed [8:0] dy = avy - zy;

    function signed [7:0] sat(input signed [8:0] v);
        sat = (v > 9'sd127) ? 8'sd127 : (v < -9'sd128) ? -8'sd128 : v[7:0];
    endfunction

    always @(posedge clk) begin
        if (rst) begin
            {x1, x2, x3, y1, y2, y3} <= 0;
            zx <= 0; zy <= 0; ncal <= 0; calibrating <= 0;
            x_out <= 0; y_out <= 0;
        end else begin
            if (cal) begin
                calibrating <= 1; ncal <= 0;
                x_out <= 0; y_out <= 0;
            end else if (valid) begin
                x3 <= x2; x2 <= x1; x1 <= x_raw;
                y3 <= y2; y2 <= y1; y1 <= y_raw;
                if (calibrating) begin

                    if (ncal == 3'd3) begin
                        zx <= avx; zy <= avy; calibrating <= 0;
                    end
                    ncal <= ncal + 1;
                    x_out <= 0; y_out <= 0;
                end else begin
                    x_out <= sat(dx);
                    y_out <= sat(dy);
                end
            end
        end
    end
endmodule

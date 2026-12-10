`timescale 1ns / 1ps

module input_mux #(
    parameter P1 = 250, P2 = 140, P3 = 80
)(
    input  clk,
    input  rst,
    input  tick_1k,
    input  sel_tilt,
    input  [3:0] btn_dir,
    input  [3:0] tilt_dir,
    input  [1:0] speed,
    input  fast,
    output reg [3:0] dir
);
    wire [8:0] base   = (speed == 2'd3) ? P3 : (speed == 2'd2) ? P2 : P1;
    wire [8:0] period = fast ? (base >> 1) : base;
    reg  [8:0] ms;

    always @(posedge clk) begin
        if (rst) begin
            dir <= 0; ms <= 0;
        end else if (!sel_tilt) begin
            dir <= btn_dir; ms <= 0;
        end else if (tilt_dir == 4'b0000) begin
            dir <= 0; ms <= 0;
        end else if (tick_1k) begin
            if (ms + 1 >= period) begin dir <= tilt_dir; ms <= 0; end
            else begin dir <= 0; ms <= ms + 1; end
        end else
            dir <= 0;
    end
endmodule

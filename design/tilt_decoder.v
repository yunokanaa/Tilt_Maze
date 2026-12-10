`timescale 1ns / 1ps

module tilt_decoder #(
    parameter THRESH  = 20,
    parameter TH2     = 32,
    parameter TH3     = 45,
    parameter INV_X   = 0,
    parameter INV_Y   = 0,
    parameter SWAP_XY = 0
)(
    input  clk,
    input  rst,
    input  signed [7:0] x_in,
    input  signed [7:0] y_in,
    output reg [3:0] dir,
    output reg [1:0] speed
);
    wire signed [7:0] a = SWAP_XY ? y_in : x_in;
    wire signed [7:0] b = SWAP_XY ? x_in : y_in;

    wire signed [8:0] fx = INV_X ? -{a[7], a} : {a[7], a};
    wire signed [8:0] fy = INV_Y ? -{b[7], b} : {b[7], b};
    wire signed [8:0] ax = (fx < 0) ? -fx : fx;
    wire signed [8:0] ay = (fy < 0) ? -fy : fy;

    wire signed [8:0] am = (ax >= ay) ? ax : ay;

    always @(posedge clk) begin
        if (rst)                speed <= 2'd0;
        else if (am >= TH3)     speed <= 2'd3;
        else if (am >= TH2)     speed <= 2'd2;
        else if (am >  THRESH)  speed <= 2'd1;
        else                    speed <= 2'd0;
    end

    always @(posedge clk) begin
        if (rst) dir <= 4'b0000;
        else if (ax >= ay && ax > THRESH) dir <= (fx > 0) ? 4'b1000 : 4'b0100;
        else if (ay >  ax && ay > THRESH) dir <= (fy > 0) ? 4'b0001 : 4'b0010;
        else dir <= 4'b0000;
    end
endmodule

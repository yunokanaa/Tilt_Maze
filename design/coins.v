`timescale 1ns / 1ps

module coins #(
    parameter START_X = 1,  START_Y = 1,
    parameter GOAL_X  = 38, GOAL_Y  = 28
)(
    input  clk,
    input  rst,
    input  load,
    input  moved,
    input  bonus10,
    input  [5:0] px,
    input  [4:0] py,
    input  [4:0] row_r,
    output [39:0] got_row,
    input  [4:0] row_b,
    input  [4:0] row_c,
    output [39:0] got_b,
    output [39:0] got_c,
    output reg [15:0] score_bcd,
    output reg coin_pulse
);
    reg [39:0] got [0:29];
    integer i;

    function [15:0] bcd_inc(input [15:0] v);
        reg [3:0] d0, d1, d2, d3;
        begin
            {d3, d2, d1, d0} = v;
            if (d0 != 9) d0 = d0 + 1;
            else begin
                d0 = 0;
                if (d1 != 9) d1 = d1 + 1;
                else begin
                    d1 = 0;
                    if (d2 != 9) d2 = d2 + 1;
                    else begin d2 = 0; d3 = (d3 != 9) ? d3 + 1 : 4'd9; end
                end
            end
            bcd_inc = {d3, d2, d1, d0};
        end
    endfunction

    wire [15:0] inc_hi = bcd_inc({4'd0, score_bcd[15:4]});

    wire on_goal  = (px == GOAL_X) && (py == GOAL_Y);
    wire has_coin = (py < 5'd30) && (px < 6'd40) && !got[py][px] && !on_goal;

    always @(posedge clk) begin
        coin_pulse <= 0;
        if (rst || load) begin
            for (i = 0; i < 30; i = i + 1) got[i] <= 40'd0;
            got[START_Y][START_X] <= 1'b1;
            score_bcd <= 16'h0000;
        end else if (bonus10) begin
            score_bcd <= (score_bcd[15:4] == 12'h999) ? score_bcd
                       : {inc_hi[11:0], score_bcd[3:0]};
        end else if (moved && has_coin) begin
            got[py][px] <= 1'b1;
            score_bcd   <= bcd_inc(score_bcd);
            coin_pulse  <= 1;
        end
    end

    assign got_row = (row_r < 5'd30) ? got[row_r] : {40{1'b1}};

    assign got_b   = (row_b < 5'd30) ? got[row_b] : {40{1'b1}};
    assign got_c   = (row_c < 5'd30) ? got[row_c] : {40{1'b1}};
endmodule

`timescale 1ns / 1ps

module stars(
    input  [1:0]  level,
    input  [15:0] score_bcd,
    input  [1:0]  hearts,
    output [1:0]  stars,
    output [15:0] need2,
    output [15:0] need3
);
    assign need2 = (level == 2'd0) ? 16'h0100 : (level == 2'd1) ? 16'h0150 :
                   (level == 2'd2) ? 16'h0170 : 16'h0200;
    assign need3 = (level == 2'd0) ? 16'h0200 : (level == 2'd1) ? 16'h0250 :
                   (level == 2'd2) ? 16'h0260 : 16'h0300;
    wire s2 = (score_bcd >= need2) && (hearts >= 2'd2);
    wire s3 = (score_bcd >= need3) && (hearts == 2'd3);
    assign stars = s3 ? 2'd3 : s2 ? 2'd2 : 2'd1;
endmodule

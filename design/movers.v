`timescale 1ns / 1ps

module movers #(
    parameter MOVE_MS = 500
)(
    input  clk,
    input  rst,
    input  load,
    input  play,
    input  tick_1k,
    input  [1:0] level,
    input  [5:0] px,
    input  [4:0] py,
    input  [5:0] qx,
    input  [4:0] qy,
    input  [5:0] qx2,
    input  [4:0] qy2,
    input  [5:0] rx,
    input  [4:0] ry,
    output mv_b,
    output mv_c,
    output reg mv_r,
    output crush
);

    function [14:0] route(input [1:0] lv, input i);
        case ({lv, i})
            {2'd0, 1'b0}: route = {1'b1, 1'b0, 6'd32, 5'd25, 2'd2};
            {2'd0, 1'b1}: route = {1'b1, 1'b0, 6'd16, 5'd25, 2'd1};
            {2'd1, 1'b0}: route = {1'b1, 1'b0, 6'd31, 5'd20, 2'd3};
            {2'd1, 1'b1}: route = {1'b1, 1'b1, 6'd19, 5'd25, 2'd3};
            {2'd2, 1'b0}: route = {1'b1, 1'b0, 6'd35, 5'd23, 2'd3};
            {2'd2, 1'b1}: route = {1'b1, 1'b0, 6'd31, 5'd6, 2'd2};
            {2'd3, 1'b0}: route = {1'b1, 1'b1, 6'd24, 5'd18, 2'd2};
            {2'd3, 1'b1}: route = {1'b1, 1'b1, 6'd4, 5'd4, 2'd2};
            default: route = 15'd0;
        endcase
    endfunction

    reg [1:0] pos  [0:1];
    reg [1:0] back;
    reg [8:0] move_ms;

    reg [14:0] r;
    reg [5:0] wx [0:1], nx [0:1];
    reg [4:0] wy [0:1], ny [0:1];
    reg [1:0] used;
    reg [1:0] npos [0:1];
    integer i;
    always @(*) begin
        for (i = 0; i < 2; i = i + 1) begin
            r = route(level, i);
            used[i] = r[14];
            wx[i] = r[12:7] + (r[13] ? 6'd0 : {4'd0, pos[i]});
            wy[i] = r[6:2]  + (r[13] ? {3'd0, pos[i]} : 5'd0);

            if (!back[i]) npos[i] = (pos[i] + 1 > r[1:0]) ? pos[i] - 1 : pos[i] + 1;
            else          npos[i] = (pos[i] == 0)         ? 2'd1       : pos[i] - 1;
            nx[i] = r[12:7] + (r[13] ? 6'd0 : {4'd0, npos[i]});
            ny[i] = r[6:2]  + (r[13] ? {3'd0, npos[i]} : 5'd0);
        end
    end

    assign mv_b = (used[0] && wx[0] == qx  && wy[0] == qy)  || (used[1] && wx[1] == qx  && wy[1] == qy);
    assign mv_c = (used[0] && wx[0] == qx2 && wy[0] == qy2) || (used[1] && wx[1] == qx2 && wy[1] == qy2);
    assign crush = (used[0] && wx[0] == px && wy[0] == py) || (used[1] && wx[1] == px && wy[1] == py);
    wire draw   = (used[0] && wx[0] == rx  && wy[0] == ry)  || (used[1] && wx[1] == rx  && wy[1] == ry);
    always @(posedge clk) mv_r <= draw;

    reg [14:0] rr;
    integer n;
    always @(posedge clk) begin
        if (rst || load) begin
            move_ms <= 0; back <= 0;
            for (n = 0; n < 2; n = n + 1) pos[n] <= 0;
        end else if (play && tick_1k) begin
            if (move_ms == MOVE_MS - 1) begin
                move_ms <= 0;
                for (n = 0; n < 2; n = n + 1) begin
                    rr = route(level, n);
                    pos[n] <= npos[n];
                    if (!back[n] && pos[n] + 1 > rr[1:0]) back[n] <= 1'b1;
                    if ( back[n] && pos[n] == 0)          back[n] <= 1'b0;
                end
            end else move_ms <= move_ms + 1;
        end
    end
endmodule

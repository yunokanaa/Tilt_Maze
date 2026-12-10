`timescale 1ns / 1ps

module monsters #(
    parameter MOVE_MS = 350,
    parameter SAFE_MS = 1500
)(
    input  clk,
    input  rst,
    input  load,
    input  play,
    input  tick_1k,
    input  [1:0] level,
    input  [5:0] px,
    input  [4:0] py,
    input  [5:0] rx,
    input  [4:0] ry,
    input  hazard,
    output reg mon_r,
    output reg hit,
    output reg [1:0] hearts,
    output safe,
    output dead
);

    function [17:0] route(input [1:0] lv, input [1:0] i);
        case ({lv, i})
            {2'd0, 2'd0}: route = {1'b1, 1'b0, 1'b1, 6'd30, 5'd6, 4'd8};
            {2'd0, 2'd1}: route = {1'b1, 1'b0, 1'b1, 6'd11, 5'd3, 4'd9};
            {2'd0, 2'd2}: route = {1'b1, 1'b0, 1'b0, 6'd20, 5'd28, 4'd7};
            {2'd0, 2'd3}: route = {1'b1, 1'b1, 1'b0, 6'd19, 5'd1, 4'd4};
            {2'd1, 2'd0}: route = {1'b1, 1'b0, 1'b0, 6'd13, 5'd13, 4'd8};
            {2'd1, 2'd1}: route = {1'b1, 1'b0, 1'b0, 6'd18, 5'd4, 4'd7};
            {2'd1, 2'd2}: route = {1'b1, 1'b0, 1'b1, 6'd10, 5'd4, 4'd8};
            {2'd1, 2'd3}: route = {1'b1, 1'b1, 1'b0, 6'd1, 5'd13, 4'd3};
            {2'd2, 2'd0}: route = {1'b1, 1'b0, 1'b0, 6'd15, 5'd11, 4'd6};
            {2'd2, 2'd1}: route = {1'b1, 1'b0, 1'b1, 6'd13, 5'd19, 4'd5};
            {2'd2, 2'd2}: route = {1'b1, 1'b0, 1'b1, 6'd37, 5'd15, 4'd5};
            {2'd2, 2'd3}: route = {1'b1, 1'b1, 1'b0, 6'd24, 5'd1, 4'd3};
            {2'd3, 2'd0}: route = {1'b1, 1'b0, 1'b1, 6'd38, 5'd1, 4'd6};
            {2'd3, 2'd1}: route = {1'b1, 1'b0, 1'b0, 6'd1, 5'd18, 4'd6};
            {2'd3, 2'd2}: route = {1'b1, 1'b0, 1'b0, 6'd15, 5'd23, 4'd6};
            {2'd3, 2'd3}: route = {1'b1, 1'b1, 1'b0, 6'd15, 5'd4, 4'd3};
            default: route = 18'd0;
        endcase
    endfunction

    reg [3:0]  pos [0:3];
    reg [3:0]  back;
    reg [8:0]  move_ms;
    reg [10:0] safe_ms;
    assign safe = (safe_ms != 0);
    assign dead = (hearts == 2'd0);

    reg [17:0] r;
    reg [5:0]  mx [0:3];
    reg [4:0]  my [0:3];
    reg [3:0]  used;
    reg [3:0]  k, p;
    integer i;
    always @(*) begin
        for (i = 0; i < 4; i = i + 1) begin
            r = route(level, i);
            used[i] = r[17];
            k = r[3:0] - 4'd1;
            p = pos[i];
            if (!r[16]) begin
                mx[i] = r[14:9] + (r[15] ? 6'd0 : {2'd0, p});
                my[i] = r[8:4]  + (r[15] ? {1'd0, p} : 5'd0);
            end else if (p < k) begin
                mx[i] = r[14:9] + p;           my[i] = r[8:4];
            end else if (p < 2*k) begin
                mx[i] = r[14:9] + k;           my[i] = r[8:4] + (p - k);
            end else if (p < 3*k) begin
                mx[i] = r[14:9] + (3*k - p);   my[i] = r[8:4] + k;
            end else begin
                mx[i] = r[14:9];               my[i] = r[8:4] + (4*k - p);
            end
        end
    end

    reg touch, draw;
    integer j;
    always @(*) begin
        touch = 0; draw = 0;
        for (j = 0; j < 4; j = j + 1) begin
            if (used[j] && mx[j] == px && my[j] == py) touch = 1;
            if (used[j] && mx[j] == rx && my[j] == ry) draw  = 1;
        end
    end

    always @(posedge clk) mon_r <= draw;

    reg [17:0] rr;
    integer n;
    always @(posedge clk) begin
        hit <= 0;
        if (rst || load) begin
            hearts <= 2'd3; safe_ms <= 0; move_ms <= 0; back <= 0;
            for (n = 0; n < 4; n = n + 1) pos[n] <= 0;
        end else if (play) begin
            if (tick_1k && safe_ms != 0) safe_ms <= safe_ms - 1;
            if (tick_1k) begin
                if (move_ms == MOVE_MS - 1) begin
                    move_ms <= 0;
                    for (n = 0; n < 4; n = n + 1) begin
                        rr = route(level, n);
                        if (rr[16]) begin
                            if (pos[n] == {rr[3:0] - 4'd1, 2'b00} - 4'd1) pos[n] <= 0;
                            else pos[n] <= pos[n] + 1;
                        end else if (!back[n]) begin
                            if (pos[n] + 1 >= rr[3:0]) begin back[n] <= 1; pos[n] <= pos[n] - 1; end
                            else pos[n] <= pos[n] + 1;
                        end else begin
                            if (pos[n] == 0) begin back[n] <= 0; pos[n] <= 1; end
                            else pos[n] <= pos[n] - 1;
                        end
                    end
                end else move_ms <= move_ms + 1;
            end
            if ((touch || hazard) && !safe && hearts != 0) begin
                hearts <= hearts - 1; safe_ms <= SAFE_MS; hit <= 1;
            end
        end
    end
endmodule

`timescale 1ns / 1ps

module game_timer #(
    parameter [15:0] TIME_L1 = 16'h0060,
    parameter [15:0] TIME_L2 = 16'h0090,
    parameter [15:0] TIME_L3 = 16'h0090,
    parameter [15:0] TIME_L4 = 16'h0120
)(
    input  clk,
    input  rst,
    input  load,
    input  [1:0] level,
    input  play,
    input  tick_1hz,
    input  moved,
    input  challenge,
    input  add_time,
    output reg [15:0] time_bcd,
    output reg [15:0] moves_bcd,
    output timeout
);
    function [15:0] bcd_dec(input [15:0] a);
        begin
            if      (a[3:0]   != 0) bcd_dec = {a[15:4],  a[3:0]   - 4'd1};
            else if (a[7:4]   != 0) bcd_dec = {a[15:8],  a[7:4]   - 4'd1, 4'd9};
            else if (a[11:8]  != 0) bcd_dec = {a[15:12], a[11:8]  - 4'd1, 8'h99};
            else if (a[15:12] != 0) bcd_dec = {a[15:12] - 4'd1, 12'h999};
            else                    bcd_dec = a;
        end
    endfunction

    function [15:0] bcd_inc(input [15:0] a);
        begin
            if      (a[3:0]   != 4'd9) bcd_inc = {a[15:4],  a[3:0]   + 4'd1};
            else if (a[7:4]   != 4'd9) bcd_inc = {a[15:8],  a[7:4]   + 4'd1, 4'd0};
            else if (a[11:8]  != 4'd9) bcd_inc = {a[15:12], a[11:8]  + 4'd1, 8'h00};
            else if (a[15:12] != 4'd9) bcd_inc = {a[15:12] + 4'd1, 12'h000};
            else                       bcd_inc = a;
        end
    endfunction

    function [15:0] bcd_add10(input [15:0] a);
        reg [15:0] t;
        begin
            t = bcd_inc({4'd0, a[15:4]});
            bcd_add10 = (a[15:4] == 12'h999) ? a : {t[11:0], a[3:0]};
        end
    endfunction

    wire [15:0] init_time = (level == 2'd0) ? TIME_L1 : (level == 2'd1) ? TIME_L2 :
                            (level == 2'd2) ? TIME_L3 : TIME_L4;

    always @(posedge clk) begin
        if (rst || load) begin
            time_bcd <= challenge ? init_time : 16'h0000; moves_bcd <= 0;
        end else if (play) begin
            if (!challenge) begin
                if (tick_1hz) time_bcd <= bcd_inc(time_bcd);
            end
            else if (add_time)                  time_bcd <= bcd_add10(time_bcd);
            else if (tick_1hz && time_bcd != 0) time_bcd <= bcd_dec(time_bcd);
            if (moved)                     moves_bcd <= bcd_inc(moves_bcd);
        end
    end

    assign timeout = challenge && (time_bcd == 16'h0000);
endmodule

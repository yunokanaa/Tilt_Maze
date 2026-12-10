`timescale 1ns / 1ps

module clk_enable #(
    parameter DIV_1K   = 100_000,
    parameter DIV_MOVE = 20_000_000,
    parameter DIV_1HZ  = 100_000_000
)(
    input  clk,
    input  rst,
    output reg pix_en,
    output reg tick_1k,
    output reg tick_move,
    output reg tick_1hz
);
    reg [1:0]  c25;
    reg [16:0] c1k;
    reg [24:0] cmv;
    reg [26:0] c1;

    always @(posedge clk) begin
        if (rst) begin
            c25 <= 0; c1k <= 0; cmv <= 0; c1 <= 0;
            pix_en <= 0; tick_1k <= 0; tick_move <= 0; tick_1hz <= 0;
        end else begin
            pix_en    <= (c25 == 2'd3);
            c25       <= c25 + 1;

            if (c1k == DIV_1K-1)   begin c1k <= 0; tick_1k   <= 1; end
            else                   begin c1k <= c1k + 1; tick_1k   <= 0; end

            if (cmv == DIV_MOVE-1) begin cmv <= 0; tick_move <= 1; end
            else                   begin cmv <= cmv + 1; tick_move <= 0; end

            if (c1 == DIV_1HZ-1)   begin c1 <= 0; tick_1hz  <= 1; end
            else                   begin c1 <= c1 + 1; tick_1hz  <= 0; end
        end
    end
endmodule

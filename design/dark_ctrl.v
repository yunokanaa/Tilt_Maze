`timescale 1ns / 1ps

module dark_ctrl #(
    parameter AUTO_MS = 3000
)(
    input  clk,
    input  rst,
    input  load,
    input  play,
    input  tick_1k,
    input  challenge,
    input  sw_dark,
    output reg dark
);
    reg        sw_d;
    reg [11:0] ms;
    reg        auto_done;
    always @(posedge clk) begin
        sw_d <= sw_dark;
        if (rst || load) begin
            dark <= sw_dark; ms <= 0; auto_done <= 1'b0;
        end else begin
            if (sw_dark != sw_d) dark <= ~dark;
            else if (play && challenge && !auto_done && tick_1k) begin
                if (ms == AUTO_MS - 1) begin dark <= 1'b1; auto_done <= 1'b1; end
                else ms <= ms + 1;
            end
        end
    end
endmodule

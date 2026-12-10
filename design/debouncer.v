`timescale 1ns / 1ps

module debouncer #(parameter STABLE_MS = 15)(
    input  clk,
    input  rst,
    input  tick_1k,
    input  btn_in,
    output reg level,
    output pulse
);
    reg s0, s1, prev;
    reg [4:0] cnt;

    always @(posedge clk) begin s0 <= btn_in; s1 <= s0; end

    always @(posedge clk) begin
        if (rst) begin
            cnt <= 0; level <= 0; prev <= 0;
        end else begin
            prev <= level;
            if (s1 == level) cnt <= 0;
            else if (tick_1k) begin
                if (cnt == STABLE_MS-1) begin level <= s1; cnt <= 0; end
                else cnt <= cnt + 1;
            end
        end
    end

    assign pulse = level & ~prev;
endmodule

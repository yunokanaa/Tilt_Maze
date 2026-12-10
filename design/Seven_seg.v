`timescale 1ns / 1ps

module seven_seg(
    input  clk,
    input  rst,
    input  tick_1k,
    input  [31:0] bcd,
    output reg [7:0] AN,
    output reg [6:0] SEG,
    output DP
);
    reg [2:0] idx;
    always @(posedge clk) begin
        if (rst) idx <= 0;
        else if (tick_1k) idx <= idx + 1;
    end

    wire [3:0] nib = bcd[idx*4 +: 4];

    always @(*) begin
        AN = ~(8'b0000_0001 << idx);
        case (nib)
            4'd0: SEG = 7'b1000000;
            4'd1: SEG = 7'b1111001;
            4'd2: SEG = 7'b0100100;
            4'd3: SEG = 7'b0110000;
            4'd4: SEG = 7'b0011001;
            4'd5: SEG = 7'b0010010;
            4'd6: SEG = 7'b0000010;
            4'd7: SEG = 7'b1111000;
            4'd8: SEG = 7'b0000000;
            4'd9: SEG = 7'b0010000;
            4'hA: SEG = 7'b0001000;
            4'hB: SEG = 7'b0000011;
            4'hC: SEG = 7'b1000110;
            4'hD: SEG = 7'b0100001;
            4'hE: SEG = 7'b0000110;
            4'hF: SEG = 7'b0001110;
            default: SEG = 7'b1111111;
        endcase
    end
    assign DP = 1'b1;
endmodule

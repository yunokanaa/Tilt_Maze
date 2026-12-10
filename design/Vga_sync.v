`timescale 1ns / 1ps

module vga_sync(
    input  clk,
    input  rst,
    input  pix_en,
    output [9:0] x,
    output [9:0] y,
    output hsync,
    output vsync,
    output active
);
    reg [9:0] hc, vc;

    always @(posedge clk) begin
        if (rst) begin
            hc <= 0; vc <= 0;
        end else if (pix_en) begin
            if (hc == 10'd799) begin
                hc <= 0;
                vc <= (vc == 10'd524) ? 10'd0 : vc + 1;
            end else
                hc <= hc + 1;
        end
    end

    assign x      = hc;
    assign y      = vc;
    assign active = (hc < 640) && (vc < 480);
    assign hsync  = ~((hc >= 656) && (hc < 752));
    assign vsync  = ~((vc >= 490) && (vc < 492));
endmodule

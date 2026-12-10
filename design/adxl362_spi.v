`timescale 1ns / 1ps

module adxl362_spi #(parameter HALF = 50, parameter WAIT_MAX = 1_000_000)(
    input  clk,
    input  rst,
    output reg ACL_SCLK,
    output reg ACL_MOSI,
    output reg ACL_CSN,
    input  ACL_MISO,
    output reg signed [7:0] x_data,
    output reg signed [7:0] y_data,
    output reg data_valid
);
    localparam ST_WAIT = 0, ST_START = 1, ST_XFER = 2, ST_DONE = 3;

    reg [6:0]  div;
    wire       div_tick = (div == HALF-1);
    always @(posedge clk) div <= (rst || div_tick) ? 7'd0 : div + 1;

    reg miso_0, miso_s;
    always @(posedge clk) begin miso_0 <= ACL_MISO; miso_s <= miso_0; end

    reg [1:0]  st;
    reg        cfg_done;
    reg [31:0] tx, rx;
    reg [5:0]  nbits, bitc;
    reg [19:0] wcnt;

    always @(posedge clk) begin
        if (rst) begin
            ACL_CSN <= 1; ACL_SCLK <= 0; ACL_MOSI <= 0;
            st <= ST_WAIT; cfg_done <= 0; wcnt <= 0;
            x_data <= 0; y_data <= 0; data_valid <= 0;
            tx <= 0; rx <= 0; nbits <= 0; bitc <= 0;
        end else begin
            data_valid <= 0;
            case (st)
            ST_WAIT: begin
                ACL_CSN <= 1; ACL_SCLK <= 0;
                if (wcnt == WAIT_MAX) begin
                    wcnt <= 0;
                    if (!cfg_done) begin tx <= {8'h0A, 8'h2D, 8'h02, 8'h00}; nbits <= 24; end
                    else           begin tx <= {8'h0B, 8'h08, 8'h00, 8'h00}; nbits <= 32; end
                    st <= ST_START;
                end else wcnt <= wcnt + 1;
            end
            ST_START: begin
                ACL_CSN <= 0; ACL_MOSI <= tx[31]; bitc <= 0;
                if (div_tick) st <= ST_XFER;
            end
            ST_XFER: if (div_tick) begin
                if (!ACL_SCLK) begin
                    ACL_SCLK <= 1;
                    rx <= {rx[30:0], miso_s};
                end else begin
                    ACL_SCLK <= 0;
                    bitc <= bitc + 1;
                    tx   <= {tx[30:0], 1'b0};
                    ACL_MOSI <= tx[30];
                    if (bitc == nbits-1) st <= ST_DONE;
                end
            end
            ST_DONE: begin
                ACL_CSN <= 1; ACL_SCLK <= 0;
                if (!cfg_done) cfg_done <= 1;
                else begin x_data <= rx[15:8]; y_data <= rx[7:0]; data_valid <= 1; end
                st <= ST_WAIT;
            end
            endcase
        end
    end
endmodule

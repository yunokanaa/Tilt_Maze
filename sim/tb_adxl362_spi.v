`timescale 1ns / 1ps

module tb_adxl362_spi;
    reg clk = 0, rst = 1;
    wire sclk, mosi, csn;
    reg  miso = 0;
    wire signed [7:0] x_data, y_data;
    wire data_valid;

    adxl362_spi #(.HALF(4), .WAIT_MAX(200)) dut(
        .clk(clk), .rst(rst), .ACL_SCLK(sclk), .ACL_MOSI(mosi), .ACL_CSN(csn),
        .ACL_MISO(miso), .x_data(x_data), .y_data(y_data), .data_valid(data_valid));
    always #5 clk = ~clk;

    reg [7:0] regs [0:63];
    reg [7:0] cmd, addr, wdata, tmp;
    integer nbit = 0, k;
    initial begin
        for (k = 0; k < 64; k = k + 1) regs[k] = 8'h00;
        regs[8'h08] = 8'h10;
        regs[8'h09] = 8'hE0;
        cmd = 0; addr = 0; wdata = 0;
    end

    always @(negedge csn) nbit = 0;

    always @(posedge sclk) if (!csn) begin
        if (nbit < 8)       cmd  = {cmd[6:0],  mosi};
        else if (nbit < 16) addr = {addr[6:0], mosi};
        else if (cmd == 8'h0A && nbit < 24) begin
            wdata = {wdata[6:0], mosi};
            if (nbit == 23) regs[addr] = wdata;
        end
        nbit = nbit + 1;
    end

    always @(negedge sclk) if (!csn) begin
        if (cmd == 8'h0B && nbit >= 16 && nbit < 32) begin
            tmp  = regs[addr + (nbit-16)/8];
            miso = tmp[7 - ((nbit-16) % 8)];
        end else miso = 0;
    end

    integer errors = 0, nvalid = 0;
    always @(posedge clk) if (data_valid) begin
        nvalid = nvalid + 1;
        $display("sample %0d: X=%0d Y=%0d", nvalid, x_data, y_data);
        if (x_data !== 8'sd16 || y_data !== -8'sd32) begin
            $display("FAIL: expected X=16 Y=-32"); errors = errors + 1;
        end
    end

    initial begin
        #50 rst = 0;
        while (nvalid < 2) @(posedge clk);
        if (regs[8'h2D] !== 8'h02) begin
            $display("FAIL: POWER_CTL (0x2D) = %h, expected 02", regs[8'h2D]); errors = errors + 1;
        end else $display("ok:   POWER_CTL written 0x02");
        if (errors == 0) $display("PASS tb_adxl362_spi"); else $display("FAILED tb_adxl362_spi");
        $finish;
    end

    initial begin
        #2_000_000 $display("FAIL: timeout (no data_valid)"); $finish;
    end
endmodule

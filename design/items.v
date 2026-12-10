`timescale 1ns / 1ps

module items #(
    parameter LANTERN_MS = 10000,
    parameter BOOTS_MS   = 5000
)(
    input  clk,
    input  rst,
    input  load,
    input  tick_1k,
    input  [1:0] level,
    input  moved,
    input  [5:0] px,
    input  [4:0] py,
    input  [5:0] rx,
    input  [4:0] ry,
    output reg [2:0] item_r,
    output reg got_clock,
    output reg got_gem,
    output reg got_jump,
    output reg got_any,
    output lantern_on,
    output boots_on
);
    localparam T_CLOCK = 3'd1, T_GEM = 3'd2, T_LANTERN = 3'd3, T_BOOTS = 3'd4, T_JUMP = 3'd5;

    function [13:0] item_info(input [1:0] lv, input [2:0] i);
        case ({lv, i})
            {2'd0, 3'd0}: item_info = {3'd1, 6'd9, 5'd26};
            {2'd0, 3'd1}: item_info = {3'd2, 6'd38, 5'd11};
            {2'd0, 3'd2}: item_info = {3'd2, 6'd24, 5'd18};
            {2'd0, 3'd3}: item_info = {3'd3, 6'd7, 5'd10};
            {2'd0, 3'd4}: item_info = {3'd4, 6'd4, 5'd19};
            {2'd0, 3'd5}: item_info = {3'd5, 6'd5, 5'd3};
            {2'd1, 3'd0}: item_info = {3'd1, 6'd15, 5'd28};
            {2'd1, 3'd1}: item_info = {3'd2, 6'd3, 5'd23};
            {2'd1, 3'd2}: item_info = {3'd2, 6'd34, 5'd8};
            {2'd1, 3'd3}: item_info = {3'd3, 6'd5, 5'd12};
            {2'd1, 3'd4}: item_info = {3'd4, 6'd11, 5'd17};
            {2'd1, 3'd5}: item_info = {3'd5, 6'd2, 5'd6};
            {2'd1, 3'd6}: item_info = {3'd5, 6'd22, 5'd26};
            {2'd2, 3'd0}: item_info = {3'd1, 6'd26, 5'd11};
            {2'd2, 3'd1}: item_info = {3'd1, 6'd33, 5'd20};
            {2'd2, 3'd2}: item_info = {3'd2, 6'd8, 5'd7};
            {2'd2, 3'd3}: item_info = {3'd2, 6'd35, 5'd1};
            {2'd2, 3'd4}: item_info = {3'd3, 6'd19, 5'd3};
            {2'd2, 3'd5}: item_info = {3'd4, 6'd29, 5'd5};
            {2'd2, 3'd6}: item_info = {3'd5, 6'd10, 5'd1};
            {2'd2, 3'd7}: item_info = {3'd5, 6'd35, 5'd13};
            {2'd3, 3'd0}: item_info = {3'd1, 6'd15, 5'd18};
            {2'd3, 3'd1}: item_info = {3'd1, 6'd28, 5'd20};
            {2'd3, 3'd2}: item_info = {3'd2, 6'd35, 5'd13};
            {2'd3, 3'd3}: item_info = {3'd2, 6'd11, 5'd28};
            {2'd3, 3'd4}: item_info = {3'd3, 6'd16, 5'd3};
            {2'd3, 3'd5}: item_info = {3'd4, 6'd3, 5'd11};
            {2'd3, 3'd6}: item_info = {3'd5, 6'd8, 5'd3};
            {2'd3, 3'd7}: item_info = {3'd5, 6'd20, 5'd28};
            default: item_info = 14'd0;
        endcase
    endfunction

    reg [7:0] taken;

    reg [2:0]  p_type, p_idx, r_type;
    reg [13:0] info;
    integer i;
    always @(*) begin
        p_type = 0; p_idx = 0; r_type = 0; info = 0;
        for (i = 0; i < 8; i = i + 1) begin
            info = item_info(level, i);
            if (info[13:11] != 0 && !taken[i]) begin
                if (info[10:5] == px && info[4:0] == py) begin p_type = info[13:11]; p_idx = i; end
                if (info[10:5] == rx && info[4:0] == ry) r_type = info[13:11];
            end
        end
    end

    always @(posedge clk) item_r <= r_type;

    reg [13:0] lantern_ms, boots_ms;
    assign lantern_on = (lantern_ms != 0);
    assign boots_on   = (boots_ms   != 0);

    always @(posedge clk) begin
        got_clock <= 0; got_gem <= 0; got_jump <= 0; got_any <= 0;
        if (rst || load) begin
            taken <= 8'd0; lantern_ms <= 0; boots_ms <= 0;
        end else begin
            if (tick_1k && lantern_ms != 0) lantern_ms <= lantern_ms - 1;
            if (tick_1k && boots_ms   != 0) boots_ms   <= boots_ms - 1;
            if (moved && p_type != 0) begin
                taken[p_idx] <= 1'b1;
                got_any <= 1;
                case (p_type)
                    T_CLOCK:   got_clock  <= 1;
                    T_GEM:     got_gem    <= 1;
                    T_LANTERN: lantern_ms <= LANTERN_MS;
                    T_BOOTS:   boots_ms   <= BOOTS_MS;
                    T_JUMP:    got_jump   <= 1;
                    default: ;
                endcase
            end
        end
    end
endmodule

`timescale 1ns / 1ps

module sound #(
    parameter CLK_HZ = 100_000_000
)(
    input  clk,
    input  rst,
    input  tick_1k,
    input  mute,
    input  ev_coin,
    input  ev_wall,
    input  ev_start,
    input  ev_win,
    input  ev_lose,
    input  ev_item,
    input  ev_jump,
    output AUD_PWM,
    output AUD_SD
);

    function [16:0] hp(input integer f);
        hp = CLK_HZ / (2 * f);
    endfunction

    localparam E_NONE = 3'd0, E_COIN = 3'd1, E_WALL = 3'd2, E_START = 3'd3,
               E_WIN = 3'd4, E_LOSE = 3'd5, E_ITEM = 3'd6, E_JUMP = 3'd7;

    reg [2:0] eff;
    reg [1:0] note;
    reg [8:0] ms;

    reg [16:0] n_hp; reg [8:0] n_ms;
    always @(*) begin
        n_hp = 0; n_ms = 0;
        case ({eff, note})
            {E_COIN,  2'd0}: begin n_hp = hp(1760); n_ms = 9'd40;  end
            {E_WALL,  2'd0}: begin n_hp = hp(150);  n_ms = 9'd60;  end
            {E_START, 2'd0}: begin n_hp = hp(659);  n_ms = 9'd90;  end
            {E_START, 2'd1}: begin n_hp = hp(988);  n_ms = 9'd120; end
            {E_WIN,   2'd0}: begin n_hp = hp(523);  n_ms = 9'd120; end
            {E_WIN,   2'd1}: begin n_hp = hp(659);  n_ms = 9'd120; end
            {E_WIN,   2'd2}: begin n_hp = hp(784);  n_ms = 9'd120; end
            {E_WIN,   2'd3}: begin n_hp = hp(1047); n_ms = 9'd300; end
            {E_LOSE,  2'd0}: begin n_hp = hp(392);  n_ms = 9'd200; end
            {E_LOSE,  2'd1}: begin n_hp = hp(330);  n_ms = 9'd200; end
            {E_LOSE,  2'd2}: begin n_hp = hp(262);  n_ms = 9'd400; end
            {E_ITEM,  2'd0}: begin n_hp = hp(880);  n_ms = 9'd60;  end
            {E_ITEM,  2'd1}: begin n_hp = hp(1175); n_ms = 9'd60;  end
            {E_ITEM,  2'd2}: begin n_hp = hp(1568); n_ms = 9'd90;  end
            {E_JUMP,  2'd0}: begin n_hp = hp(400);  n_ms = 9'd50;  end
            {E_JUMP,  2'd1}: begin n_hp = hp(800);  n_ms = 9'd70;  end
            default:         begin n_hp = 0;        n_ms = 0;      end
        endcase
    end

    wire       any_ev = ev_win | ev_lose | ev_start | ev_item | ev_jump | ev_wall | ev_coin;
    wire [2:0] new_eff = ev_win ? E_WIN : ev_lose ? E_LOSE : ev_start ? E_START :
                         ev_item ? E_ITEM : ev_jump ? E_JUMP : ev_wall ? E_WALL : E_COIN;

    reg [16:0] cnt;
    reg        wave;
    wire       playing = (eff != E_NONE);

    always @(posedge clk) begin
        if (rst) begin
            eff <= E_NONE; note <= 0; ms <= 0; cnt <= 0; wave <= 0;
        end else if (any_ev) begin
            eff <= new_eff; note <= 0; ms <= 0; cnt <= 0; wave <= 0;
        end else if (playing) begin

            if (ms == 0 && n_hp != 0 && cnt == 0 && !wave) ms <= n_ms;

            if (cnt >= n_hp - 1) begin cnt <= 0; wave <= ~wave; end
            else cnt <= cnt + 1;

            if (tick_1k && ms != 0) begin
                if (ms == 1) begin
                    if (note == 2'd3 || n_hp == 0) eff <= E_NONE;
                    note <= note + 1; cnt <= 0; wave <= 0;
                end
                ms <= ms - 1;
            end
            if (n_hp == 0) eff <= E_NONE;
        end
    end

    wire out = playing && wave && !mute;
    assign AUD_PWM = out ? 1'bz : 1'b0;
    assign AUD_SD  = 1'b1;
endmodule

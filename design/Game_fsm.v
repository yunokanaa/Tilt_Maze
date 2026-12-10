`timescale 1ns / 1ps
module game_fsm(
    input  clk,
    input  rst,
    input  btnc,
    input  at_goal,
    input  timeout,
    input  [1:0] sw_level,
    output reg [1:0] state,
    output reg [1:0] level,
    output reg load,
    output reg [3:0] levels_done
);
    localparam MENU = 2'd0, PLAY = 2'd1, WIN = 2'd2, TIMEOUT = 2'd3;

    always @(posedge clk) begin
        load <= 0;
        if (rst) begin
            state <= MENU; level <= 0; levels_done <= 0;
        end else case (state)
            MENU: if (btnc) begin
                level <= sw_level; state <= PLAY; load <= 1;
            end
            PLAY: if (!load) begin
                if (at_goal) begin
                    state <= WIN; levels_done[level] <= 1;
                end else if (timeout)
                    state <= TIMEOUT;
                else if (btnc) begin
                    state <= MENU; levels_done <= 0;
                end
            end
            WIN: if (btnc) begin
                if (level == 2'd3) begin state <= MENU; levels_done <= 0; end
                else begin level <= level + 1; state <= PLAY; load <= 1; end
            end
            TIMEOUT: if (btnc) begin
                state <= MENU; levels_done <= 0;
            end
        endcase
    end
endmodule

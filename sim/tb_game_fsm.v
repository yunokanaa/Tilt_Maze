`timescale 1ns / 1ps
module tb_game_fsm;
    reg clk = 0, rst = 1, btnc = 0, at_goal = 0, timeout = 0;
    reg [1:0] sw_level = 0;
    wire [1:0] state, level; wire load; wire [3:0] levels_done;

    game_fsm dut(.clk(clk), .rst(rst), .btnc(btnc), .at_goal(at_goal), .timeout(timeout),
                 .sw_level(sw_level), .state(state), .level(level),
                 .load(load), .levels_done(levels_done));
    always #5 clk = ~clk;

    localparam MENU = 0, PLAY = 1, WIN = 2, TIMEOUT = 3;
    integer errors = 0, nload = 0;
    always @(posedge clk) if (load) nload = nload + 1;

    task press;
        begin
            @(posedge clk); btnc <= 1; @(posedge clk); btnc <= 0;
            repeat (4) @(posedge clk);
        end
    endtask

    task check(input cond, input [8*36-1:0] msg);
        begin
            if (!cond) begin $display("FAIL: %0s (state=%0d level=%0d)", msg, state, level); errors = errors + 1; end
            else $display("ok:   %0s", msg);
        end
    endtask

    initial begin
        #30 rst = 0; repeat (2) @(posedge clk);
        check(state == MENU, "reset -> MENU");

        sw_level = 1; press;
        check(state == PLAY && level == 1 && nload == 1, "BTNC: MENU -> PLAY, level 2, load");

        at_goal = 1; repeat (3) @(posedge clk); at_goal = 0;
        check(state == WIN && levels_done[1], "goal -> WIN, level marked");

        press;
        check(state == PLAY && level == 2, "BTNC: WIN -> PLAY next level");

        repeat (3) @(posedge clk); timeout = 1; repeat (3) @(posedge clk);
        check(state == TIMEOUT, "timeout -> TIMEOUT");

        press; timeout = 0;
        check(state == MENU && levels_done == 0, "BTNC: TIMEOUT -> MENU, LEDs cleared");

        sw_level = 0; press;
        check(state == PLAY && level == 0, "start level 1");
        press;
        check(state == MENU && levels_done == 0, "BTNC while playing -> MENU (quit)");

        sw_level = 3; press;
        check(state == PLAY && level == 3, "start level 4");
        at_goal = 1; repeat (3) @(posedge clk); at_goal = 0;
        check(state == WIN, "level 4 goal -> WIN");
        press;
        check(state == MENU, "after last level -> MENU");

        if (errors == 0) $display("PASS tb_game_fsm"); else $display("FAILED tb_game_fsm");
        $finish;
    end
endmodule

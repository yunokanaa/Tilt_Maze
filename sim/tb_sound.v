`timescale 1ns / 1ps

module tb_sound;
    reg clk = 0, rst = 1, tick = 0, mute = 0;
    reg ev_coin = 0, ev_wall = 0, ev_start = 0, ev_win = 0, ev_lose = 0, ev_item = 0, ev_jump = 0;
    wire pwm, sd;
    sound #(.CLK_HZ(1_000_000)) dut(.clk(clk), .rst(rst), .tick_1k(tick), .mute(mute),
        .ev_coin(ev_coin), .ev_wall(ev_wall), .ev_start(ev_start), .ev_win(ev_win), .ev_lose(ev_lose), .ev_item(ev_item), .ev_jump(ev_jump),
        .AUD_PWM(pwm), .AUD_SD(sd));
    always #500 clk = ~clk;
    integer cyc = 0;
    always @(posedge clk) begin cyc = (cyc == 999) ? 0 : cyc + 1; tick <= (cyc == 999); end

    wire level = (pwm === 1'bz);
    reg  lvl_d = 0; integer edges = 0;
    always @(posedge clk) begin lvl_d <= level; if (level && !lvl_d) edges = edges + 1; end

    integer errors = 0;
    task fire(input integer which);
        begin
            @(posedge clk);
            case (which) 0: ev_coin <= 1; 1: ev_wall <= 1; 2: ev_start <= 1; 3: ev_win <= 1; 5: ev_item <= 1; 6: ev_jump <= 1; default: ev_lose <= 1; endcase
            @(posedge clk); {ev_coin, ev_wall, ev_start, ev_win, ev_lose, ev_item, ev_jump} <= 0;
            edges = 0;
        end
    endtask
    task expect(input integer ms_wait, input integer lo, input integer hi, input [8*24-1:0] name);
        begin
            repeat (ms_wait * 1000) @(posedge clk);
            if (edges < lo || edges > hi) begin $display("FAIL %0s: %0d edges (want %0d..%0d)", name, edges, lo, hi); errors = errors + 1; end
            else $display("ok   %0s: %0d edges", name, edges);
        end
    endtask

    initial begin
        #3000 rst = 0;
        if (sd !== 1'b1) begin $display("FAIL AUD_SD not 1"); errors = errors + 1; end

        fire(0); expect(80,  66, 72,  "coin   1760 Hz x 40 ms");
        fire(1); expect(100, 8, 10,   "wall   150 Hz x 60 ms");
        fire(2); expect(300, 175, 180, "start  659/988 Hz");
        fire(3); expect(800, 548, 556, "win    C E G C");
        fire(4); expect(900, 246, 252, "lose   G E C");
        fire(5); expect(300, 262, 268, "item   880/1175/1568 Hz");
        fire(6); expect(200, 75, 78,   "jump   400/800 Hz");
        mute = 1; fire(3); expect(800, 0, 0, "muted win");
        mute = 0;
        fire(3); repeat (100000) @(posedge clk); fire(0); expect(80, 66, 72, "coin interrupts win");
        if (errors == 0) $display("PASS tb_sound"); else $display("FAILED tb_sound");
        $finish;
    end
endmodule

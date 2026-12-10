`timescale 1ns / 1ps

module tb_stars;
    reg [1:0] level = 0, hearts = 3; reg [15:0] score = 0;
    wire [1:0] st; wire [15:0] n2, n3;
    stars dut(.level(level), .score_bcd(score), .hearts(hearts), .stars(st), .need2(n2), .need3(n3));
    integer errors = 0, l;
    task check(input [1:0] want, input [8*40-1:0] msg);
        begin
            #1 if (st != want) begin $display("FAIL: level %0d %0s (stars=%0d)", level + 1, msg, st); errors = errors + 1; end
            else $display("ok:   level %0d %0s", level + 1, msg);
        end
    endtask
    initial begin
        for (l = 0; l < 4; l = l + 1) begin
            level = l; #1;
            hearts = 3; score = 16'h0000;           check(1, "score 0: 1 star");
            score = n2 - 16'h0001;
            if (score[3:0] == 4'hF) score = score - 16'h0006;
            if (score[7:4] == 4'hF) score = score - 16'h0060;
                                                    check(1, "just below need2: 1 star");
            score = n2;                             check(2, "need2 + 3 hearts: 2 stars");
            hearts = 2;                             check(2, "need2 + 2 hearts: 2 stars");
            hearts = 1;                             check(1, "need2 + 1 heart: 1 star");
            hearts = 3; score = n3;                 check(3, "need3 + 3 hearts: 3 stars");
            hearts = 2;                             check(2, "need3 + 2 hearts: only 2 stars");
            hearts = 1;                             check(1, "need3 + 1 heart: only 1 star");
        end
        if (errors == 0) $display("PASS tb_stars"); else $display("FAILED tb_stars");
        $finish;
    end
endmodule

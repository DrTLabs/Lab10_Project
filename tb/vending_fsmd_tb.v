`timescale 1ns / 1ps
// Vending FSMD unit test
// Drives coin_pulse / coin_val directly and checks, after every clock:
//   the state, vend, disp_mode, disp, and the money and change registers.
// DVAL = 4 here, so each display phase lasts exactly 4 clocks.
//
// disp_mode codes: 0 = money, 1 = FOOd, 2 = change, 3 = blank

module vending_fsmd_tb;
    localparam [6:0] PRICE = 7'd75;
    localparam       DVAL  = 4;

    localparam [2:0] WAIT = 3'd0, COLLECT = 3'd1, VEND = 3'd2, DISP1 = 3'd3, DISP2 = 3'd4;
    localparam [1:0] MONEY = 2'd0, FOOD = 2'd1, CHANGE = 2'd2;

    reg        clk = 0, rst = 1, coin_pulse = 0;
    reg  [6:0] coin_val = 0;
    wire       vend;
    wire [13:0] disp;
    wire [1:0] disp_mode;
    wire [2:0] state_dbg;
    integer fails = 0, tests = 0, k;

    always #5 clk = ~clk;

    vending_fsmd #(.PRICE(PRICE), .DVAL(DVAL)) dut (
        .clk(clk), .rst(rst), .coin_pulse(coin_pulse), .coin_val(coin_val),
        .vend(vend), .disp(disp), .disp_mode(disp_mode), .state_dbg(state_dbg)
    );

    function [8*7-1:0] sname(input [2:0] s);
        case (s)
            WAIT:    sname = "WAIT";
            COLLECT: sname = "COLLECT";
            VEND:    sname = "VEND";
            DISP1:   sname = "DISP1";
            DISP2:   sname = "DISP2";
            default: sname = "???";
        endcase
    endfunction

    // Compare everything the FSMD shows; print one ok/FAIL line
    task check(input [2:0] s, input v, input [1:0] m, input [13:0] d,
               input [6:0] mo, input [6:0] ch, input [8*60-1:0] msg);
        begin
            tests = tests + 1;
            if (state_dbg !== s || vend !== v || disp_mode !== m || disp !== d ||
                dut.money !== mo || dut.change !== ch) begin
                fails = fails + 1;
                $display("  FAIL: %0s -- expected %0s vend=%b mode=%0d disp=%0d money=%0d change=%0d,",
                         msg, sname(s), v, m, d, mo, ch);
                $display("        got %0s vend=%b mode=%0d disp=%0d money=%0d change=%0d",
                         sname(state_dbg), vend, disp_mode, disp, dut.money, dut.change);
            end else
                $display("  ok  : %0s -> %0s", msg, sname(s));
        end
    endtask

    // One clock edge, with coin_pulse/coin_val held for that edge
    task clock(input p, input [6:0] v);
        begin
            coin_pulse = p; coin_val = v;
            @(posedge clk); #1;
            coin_pulse = 0; coin_val = 0;
        end
    endtask

    initial begin
        $display("=== vending_fsmd unit test (PRICE = %0d, DVAL = %0d) ===", PRICE, DVAL);
        clock(0, 0);
        check(WAIT, 0, MONEY, 0, 0, 0, "reset puts the FSMD in WAIT");
        rst = 0;
        clock(1, 25);
        check(COLLECT, 0, MONEY, 0, 0, 0, "WAIT always goes to COLLECT (coin ignored)");

        $display("--- Sale 1: exact price ---");
        clock(1, 5);
        check(COLLECT, 0, MONEY, 5, 5, 0, "nickel: money 0 -> 5");
        clock(0, 25);
        check(COLLECT, 0, MONEY, 5, 5, 0, "no coin_pulse: money holds");
        clock(0, 0);
        check(COLLECT, 0, MONEY, 5, 5, 0, "COLLECT waits while money < PRICE");
        clock(1, 10);
        check(COLLECT, 0, MONEY, 15, 15, 0, "dime: money 5 -> 15");
        clock(1, 25);
        check(COLLECT, 0, MONEY, 40, 40, 0, "quarter: money 15 -> 40");
        clock(1, 25);
        check(COLLECT, 0, MONEY, 65, 65, 0, "quarter: money 40 -> 65");
        clock(1, 10);
        check(COLLECT, 0, MONEY, 75, 75, 0, "dime: money 65 -> 75");
        clock(0, 0);
        check(VEND, 1, MONEY, 75, 75, 0, "money >= PRICE goes to VEND");
        clock(1, 5);
        check(DISP1, 0, FOOD, 0, 75, 0, "VEND always goes to DISP1 (coin ignored); change = 0");
        for (k = 2; k <= DVAL; k = k + 1) begin
            clock(1, 10);
            check(DISP1, 0, FOOD, 0, 75, 0, "DISP1 holds for DVAL clocks (coins ignored)");
        end
        clock(0, 0);
        check(DISP2, 0, CHANGE, 0, 75, 0, "after DVAL clocks DISP1 goes to DISP2");
        for (k = 2; k <= DVAL; k = k + 1) begin
            clock(0, 0);
            check(DISP2, 0, CHANGE, 0, 75, 0, "DISP2 holds for DVAL clocks");
        end
        clock(0, 0);
        check(WAIT, 0, MONEY, 0, 75, 0, "after DVAL clocks DISP2 goes to WAIT");
        clock(0, 0);
        check(COLLECT, 0, MONEY, 0, 0, 0, "WAIT clears money, then COLLECT");

        $display("--- Sale 2: 80 cents, change 5 ---");
        clock(1, 25); clock(1, 25); clock(1, 10); clock(1, 10);
        check(COLLECT, 0, MONEY, 70, 70, 0, "Q + Q + D + D: money = 70");
        clock(1, 10);
        check(COLLECT, 0, MONEY, 80, 80, 0, "dime: money 70 -> 80");
        clock(0, 0);
        check(VEND, 1, MONEY, 80, 80, 0, "money >= PRICE goes to VEND");
        clock(0, 0);
        check(DISP1, 0, FOOD, 0, 80, 5, "VEND loads change = money - PRICE = 5");
        for (k = 2; k <= DVAL; k = k + 1) clock(0, 0);
        clock(0, 0);
        check(DISP2, 0, CHANGE, 5, 80, 5, "DISP2 shows the change");
        for (k = 2; k <= DVAL; k = k + 1) clock(0, 0);
        clock(0, 0);
        check(WAIT, 0, MONEY, 0, 80, 5, "DISP2 goes to WAIT");
        clock(0, 0);
        check(COLLECT, 0, MONEY, 0, 0, 0, "WAIT clears money and change");

        $display("--- Sale 3: 95 cents (the largest total), change 20 ---");
        clock(1, 25); clock(1, 25); clock(1, 10); clock(1, 10); clock(1, 25);
        check(COLLECT, 0, MONEY, 95, 95, 0, "Q + Q + D + D + Q: money = 95");
        clock(0, 0);
        check(VEND, 1, MONEY, 95, 95, 0, "money >= PRICE goes to VEND");
        clock(0, 0);
        check(DISP1, 0, FOOD, 0, 95, 20, "VEND loads change = 20");
        clock(0, 0);
        rst = 1;
        clock(1, 25);
        check(WAIT, 0, MONEY, 0, 0, 0, "reset during DISP1 goes to WAIT, clears money");
        rst = 0;
        clock(1, 5);
        check(COLLECT, 0, MONEY, 0, 0, 0, "WAIT goes to COLLECT after reset");
        clock(1, 5);
        check(COLLECT, 0, MONEY, 5, 5, 0, "a new sale starts from 0");

        $display("");
        if (fails == 0) $display("ALL TESTS PASS (%0d/%0d)", tests, tests);
        else            $display("SOME TESTS FAILED (%0d of %0d failed)", fails, tests);
        $finish;
    end

    initial begin
        #100_000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

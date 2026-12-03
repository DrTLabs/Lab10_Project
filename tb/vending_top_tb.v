`timescale 1ns / 1ps
// Vending system test
// Presses the coin buttons on vending_top (short debounce, DVAL = 40) and checks
// the 16-bit display word sent to hex_tdm, the vend LED, and the 7-segment scan.
// Reads dut.disp_word, so keep that name in vending_top.v.

module vending_top_tb;
    localparam DVAL = 40, DB = 4;

    reg clk = 0, btnC = 1, btnN = 0, btnD = 0, btnQ = 0;
    wire [6:0] seg;
    wire [3:0] an;
    wire [4:0] led;
    integer fails = 0, tests = 0, vends = 0, an_changes = 0;
    reg [3:0] an_last = 4'hx;

    always #5 clk = ~clk;

    vending_top #(.PRICE(7'd75), .DVAL(DVAL), .DEBOUNCE_TIME(DB), .TDM_N(4)) dut (
        .clk(clk), .btnC(btnC), .btnN(btnN), .btnD(btnD), .btnQ(btnQ),
        .seg(seg), .an(an), .led(led)
    );

    // count vend pulses (led[0] high for one clock each) and anode changes
    always @(posedge clk) begin
        if (led[0]) vends = vends + 1;
        if (an !== an_last) an_changes = an_changes + 1;
        an_last = an;
    end

    task expect_word(input [15:0] w, input [8*52-1:0] msg);
        begin
            tests = tests + 1;
            if (dut.disp_word !== w) begin
                fails = fails + 1;
                $display("  FAIL: %0s -- expected disp_word %h, got %h", msg, w, dut.disp_word);
            end else
                $display("  ok  : %0s -> %h", msg, w);
        end
    endtask

    task expect_true(input c, input [8*52-1:0] msg);
        begin
            tests = tests + 1;
            if (!c) begin
                fails = fails + 1;
                $display("  FAIL: %0s", msg);
            end else
                $display("  ok  : %0s", msg);
        end
    endtask

    // press and release one button; 0 = nickel, 1 = dime, 2 = quarter
    task press(input [1:0] b);
        begin
            @(negedge clk);
            if (b == 0) btnN = 1; else if (b == 1) btnD = 1; else btnQ = 1;
            repeat (DB + 8) @(negedge clk);
            btnN = 0; btnD = 0; btnQ = 0;
            repeat (DB + 8) @(negedge clk);
        end
    endtask

    // wait until the leftmost digit is d (F = FOOd, C = change, 0 = money), at most n clocks
    task wait_lead(input [3:0] d, input integer n);
        integer i;
        begin
            i = 0;
            while (dut.disp_word[15:12] !== d && i < n) begin
                @(negedge clk); i = i + 1;
            end
        end
    endtask

    initial begin
        $display("=== vending_top system test (DVAL = %0d) ===", DVAL);
        repeat (4) @(negedge clk);
        btnC = 0;
        repeat (4) @(negedge clk);
        expect_word(16'h0000, "after reset the display shows 0000");

        $display("--- Sale 1: Q, D, N, Q, D = 75 ---");
        press(2); expect_word(16'h0025, "quarter shows 0025");
        press(1); expect_word(16'h0035, "dime adds 10: 0035");
        press(0); expect_word(16'h0040, "nickel adds 5: 0040");
        press(2); expect_word(16'h0065, "quarter adds 25: 0065");
        expect_true(vends == 0, "no vend before the price is reached");
        press(1);
        wait_lead(4'hF, 4 * DVAL);
        expect_word(16'hF00D, "75 reached: display shows FOOd");
        expect_true(vends == 1, "led[0] pulses exactly once per sale");
        wait_lead(4'hC, 4 * DVAL);
        expect_word(16'hC000, "then C0 and the change: C000");
        wait_lead(4'h0, 4 * DVAL);
        expect_word(16'h0000, "then back to 0000");

        $display("--- Sale 2: Q, Q, D, D, Q = 95, change 20 ---");
        press(2); press(2); press(1); press(1);
        expect_word(16'h0070, "four coins show 0070");
        press(2);
        wait_lead(4'hC, 8 * DVAL);
        expect_word(16'hC020, "95 paid: change shows C020");
        expect_true(vends == 2, "second sale gives a second vend pulse");
        wait_lead(4'h0, 4 * DVAL);
        expect_word(16'h0000, "back to 0000 for the next customer");
        expect_true(an_changes > 8, "7-segment display is scanning");

        $display("");
        if (fails == 0) $display("ALL TESTS PASS (%0d/%0d)", tests, tests);
        else            $display("SOME TESTS FAILED (%0d of %0d failed)", fails, tests);
        $finish;
    end

    initial begin
        #200_000;
        $display("TIMEOUT");
        $finish;
    end
endmodule

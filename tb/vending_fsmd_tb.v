`timescale 1ns / 1ps
//==============================================================================
// vending_fsmd_tb.v -- Self-checking testbench for the single-FSMD vending
// machine.  Uses scaled-down DVAL so the simulation finishes quickly.
//
// Test summary (8 cases):
//   1. Reset clears state to WAIT, then auto-advances to COLLECT
//   2. Single nickel:    money == 5, stays in COLLECT
//   3. One dime:         money == 15, stays in COLLECT
//   4. Three quarters:   exact 75c -> VEND with change == 0
//   5. Quarter + quarter + dime + dime + nickel = 75c, exact -> VEND
//   6. Quarter + quarter + quarter + nickel = 80c, over -> VEND with change == 5
//   7. After VEND, FSM walks DISP1 (DVAL cycles) -> DISP2 (DVAL cycles) -> WAIT
//   8. After full cycle, money is cleared (back at 0 in COLLECT)
//
// On success the final summary line is "ALL TESTS PASS" (matched by CI grep).
//==============================================================================

module vending_fsmd_tb;

    // --- DUT parameters (scaled for fast simulation) ---
    localparam [6:0] PRICE = 7'd75;
    localparam       DVAL  = 32'd5;        // 5 cycles per display phase

    // --- State encoding (must match vending_fsmd.v) ---
    localparam [2:0] S_WAIT    = 3'd0;
    localparam [2:0] S_COLLECT = 3'd1;
    localparam [2:0] S_VEND    = 3'd2;
    localparam [2:0] S_DISP1   = 3'd3;
    localparam [2:0] S_DISP2   = 3'd4;

    // --- Signals ---
    reg         clk = 1'b0;
    reg         rst = 1'b1;
    reg         coin_pulse = 1'b0;
    reg  [6:0]  coin_val   = 7'd0;
    wire        vend;
    wire [13:0] disp;
    wire [1:0]  disp_mode;
    wire [2:0]  state_dbg;

    integer fail_count = 0;
    integer test_num   = 0;

    // 100 MHz clock
    always #5 clk = ~clk;

    vending_fsmd #(.PRICE(PRICE), .DVAL(DVAL)) dut (
        .clk(clk),
        .rst(rst),
        .coin_pulse(coin_pulse),
        .coin_val(coin_val),
        .vend(vend),
        .disp(disp),
        .disp_mode(disp_mode),
        .state_dbg(state_dbg)
    );

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------
    task drop_coin(input [6:0] val);
        begin
            @(negedge clk);
            coin_val   = val;
            coin_pulse = 1'b1;
            @(negedge clk);
            coin_pulse = 1'b0;
            coin_val   = 7'd0;
        end
    endtask

    task check_state(input [2:0] expected, input [255:0] label);
        begin
            test_num = test_num + 1;
            if (state_dbg !== expected) begin
                $display("  FAIL Test %0d (%0s): expected state %0d, got %0d",
                         test_num, label, expected, state_dbg);
                fail_count = fail_count + 1;
            end else begin
                $display("  PASS Test %0d (%0s): state == %0d", test_num, label, expected);
            end
        end
    endtask

    task check_money(input [6:0] expected, input [255:0] label);
        begin
            test_num = test_num + 1;
            if (dut.money !== expected) begin
                $display("  FAIL Test %0d (%0s): expected money %0d, got %0d",
                         test_num, label, expected, dut.money);
                fail_count = fail_count + 1;
            end else begin
                $display("  PASS Test %0d (%0s): money == %0d", test_num, label, expected);
            end
        end
    endtask

    task check_change(input [6:0] expected, input [255:0] label);
        begin
            test_num = test_num + 1;
            if (dut.change !== expected) begin
                $display("  FAIL Test %0d (%0s): expected change %0d, got %0d",
                         test_num, label, expected, dut.change);
                fail_count = fail_count + 1;
            end else begin
                $display("  PASS Test %0d (%0s): change == %0d", test_num, label, expected);
            end
        end
    endtask

    // Advance one clock and let NBAs settle before checks read the registers.
    task tick;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) tick;
        end
    endtask

    // ------------------------------------------------------------------
    // Test sequence
    // ------------------------------------------------------------------
    initial begin
        $dumpfile("vending.vcd");
        $dumpvars(0, vending_fsmd_tb);

        $display("================================================================");
        $display("Vending FSMD Testbench  (PRICE=%0d, DVAL=%0d)", PRICE, DVAL);
        $display("================================================================");

        // --- TEST 1: Reset -> WAIT, then auto-advance to COLLECT ---
        $display("\n--- Test 1: Reset and auto-advance ---");
        rst = 1'b1;
        tick; tick;
        check_state(S_WAIT, "post-reset == WAIT");
        rst = 1'b0;
        tick;                                // auto-advance to COLLECT
        check_state(S_COLLECT, "auto-advance to COLLECT");
        check_money(7'd0, "money cleared");

        // --- TEST 2: Single nickel ---
        $display("\n--- Test 2: Single nickel ---");
        drop_coin(7'd5);
        check_money(7'd5, "after nickel");
        check_state(S_COLLECT, "still collecting");

        // --- TEST 3: + dime ---
        $display("\n--- Test 3: Add dime (total 15) ---");
        drop_coin(7'd10);
        check_money(7'd15, "after dime");
        check_state(S_COLLECT, "still collecting");

        // Reset to start fresh for the next test
        rst = 1'b1; tick; tick; rst = 1'b0;
        tick;
        check_state(S_COLLECT, "fresh COLLECT");

        // --- TEST 4: Exact payment (3 quarters = 75c) ---
        $display("\n--- Test 4: Three quarters = exact PRICE ---");
        drop_coin(7'd25);
        drop_coin(7'd25);
        drop_coin(7'd25);
        tick;                                // allow next-state to propagate
        check_state(S_VEND, "advanced to VEND");
        if (vend !== 1'b1) begin
            test_num = test_num + 1;
            $display("  FAIL Test %0d: vend not asserted in VEND state", test_num);
            fail_count = fail_count + 1;
        end else begin
            test_num = test_num + 1;
            $display("  PASS Test %0d: vend asserted", test_num);
        end
        tick;                                // change latches at posedge of VEND
        check_change(7'd0, "exact change");

        // Walk through DISP1 + DISP2 back to WAIT
        wait_cycles(DVAL + 2);               // through DISP1
        wait_cycles(DVAL + 2);               // through DISP2 -> WAIT
        check_state(S_COLLECT, "returned via WAIT to COLLECT (auto-advance)");
        check_money(7'd0, "money cleared after vend");

        // --- TEST 5: Mixed exact (Q+Q+D+D+N = 75) ---
        $display("\n--- Test 5: Q+Q+D+D+N = 75c exact ---");
        drop_coin(7'd25);
        drop_coin(7'd25);
        drop_coin(7'd10);
        drop_coin(7'd10);
        drop_coin(7'd5);
        tick;
        check_state(S_VEND, "advanced to VEND");
        tick;
        check_change(7'd0, "exact change");

        wait_cycles(DVAL + 2);
        wait_cycles(DVAL + 2);
        check_state(S_COLLECT, "back to COLLECT");

        // --- TEST 6: Overpay (Q+Q+D+D+D = 80, last dime takes us 70 -> 80) ---
        // Note: once money >= PRICE the FSM commits to VEND, so the *increment*
        // itself must overshoot to produce nonzero change.
        $display("\n--- Test 6: Q+Q+D+D+D = 80c (last dime overshoots) ---");
        drop_coin(7'd25);
        drop_coin(7'd25);
        drop_coin(7'd10);
        drop_coin(7'd10);
        drop_coin(7'd10);                    // 25+25+10+10+10 = 80
        tick;
        check_state(S_VEND, "advanced to VEND");
        tick;
        check_change(7'd5, "change of 5c");

        // --- TEST 7: Display sequence timing ---
        $display("\n--- Test 7: Display phase walks DISP1 -> DISP2 -> WAIT ---");
        // We are now in early DISP1.  Wait long enough to reach DISP2.
        wait_cycles(DVAL);
        check_state(S_DISP2, "advanced to DISP2");
        wait_cycles(DVAL + 2);
        // After DISP2 + WAIT auto-advance, should be in COLLECT
        check_state(S_COLLECT, "back to COLLECT");

        // --- TEST 8: Money cleared, change cleared after WAIT ---
        check_money(7'd0, "money cleared");
        check_change(7'd0, "change cleared");

        // ------------------------------------------------------------------
        // Summary
        // ------------------------------------------------------------------
        $display("\n================================================================");
        if (fail_count == 0)
            $display("ALL TESTS PASS (%0d/%0d)", test_num, test_num);
        else
            $display("SOME TESTS FAILED (%0d failures out of %0d)", fail_count, test_num);
        $display("================================================================");

        #100 $finish;
    end

    // Watchdog
    initial begin
        #50_000;
        $display("TIMEOUT");
        $finish;
    end

endmodule

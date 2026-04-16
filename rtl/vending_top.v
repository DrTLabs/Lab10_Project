`timescale 1ns / 1ps
//==============================================================================
// Module: vending_top  (STUDENT TEMPLATE)
//
// Basys3 wrapper for the vending FSMD.
//
//   Buttons:  btnC = reset  |  btnN = nickel (5)  |  btnD = dime (10)  |  btnQ = quarter (25)
//   Display:  4-digit 7-segment shows running money during COLLECT,
//             "FOOd" during DISP1, "C0xx" + change during DISP2.
//   LEDs:     led[0]   = vend dispense pulse
//             led[4:1] = current FSM state (debug)
//
// Reused library modules (provided complete, no edits):
//   - debounced_edge_detector.v
//   - hex_tdm.v + double_dabble_14bit + counter + tdm_scan + anode_decode +
//     digit_mux + hex_to_7seg
//==============================================================================

module vending_top #(
    parameter [6:0]  PRICE         = 7'd75,
    parameter        DVAL          = 32'd200_000_000,  // ~2 sec @ 100 MHz
    parameter        DEBOUNCE_TIME = 1_000_000,        // ~10 ms @ 100 MHz
    parameter        TDM_N         = 16                 // ~763 Hz refresh
)(
    input  wire       clk,
    input  wire       btnC,
    input  wire       btnN,
    input  wire       btnD,
    input  wire       btnQ,
    output wire [6:0] seg,
    output wire [3:0] an,
    output wire [4:0] led
);

    wire rst = btnC;

    //--------------------------------------------------------------------------
    // TODO 1: Internal wires
    //
    // Declare every wire you'll need below.  Suggested names + widths:
    //
    //   wire        pulse_n;           // nickel  edge pulse
    //   wire        pulse_d;           // dime    edge pulse
    //   wire        pulse_q;           // quarter edge pulse
    //   wire        coin_pulse;        // OR of the three pulses
    //   wire [6:0]  coin_val;          // 5, 10, or 25 -- selected by which fired
    //   wire        vend;              // vend output from FSMD
    //   wire [13:0] disp_val;          // numeric value to display
    //   wire [1:0]  disp_mode;         // 0=money, 1=FOOD, 2=change, 3=blank
    //   wire [2:0]  state_dbg;         // FSM state (for LED debug)
    //   wire [3:0]  bcd_ones, bcd_tens, bcd_hundreds, bcd_thousands;  // BCD nibbles
    //--------------------------------------------------------------------------

    // TODO: declare wires here


    //--------------------------------------------------------------------------
    // TODO 2: Three button debouncers
    //
    // Instantiate `debounced_edge_detector` three times -- one per coin
    // button.  All three share the same DEBOUNCE_TIME parameter.
    //
    // EXAMPLE (provided): the nickel debouncer is wired up below.  Copy the
    // pattern for the dime (btnD -> pulse_d) and quarter (btnQ -> pulse_q).
    //--------------------------------------------------------------------------

    debounced_edge_detector #(.DEBOUNCE_TIME(DEBOUNCE_TIME)) u_btn_n (
        .clk(clk), .rst(rst), .sig(btnN), .edge_out(pulse_n)
    );

    // TODO: u_btn_d (dime)

    // TODO: u_btn_q (quarter)


    //--------------------------------------------------------------------------
    // TODO 3: Combine pulses + select coin_val
    //
    // - coin_pulse = OR of the three edge pulses (any coin = something happened)
    // - coin_val   = priority mux: quarter > dime > nickel
    //                 if pulse_q -> 25
    //                 elif pulse_d -> 10
    //                 elif pulse_n ->  5
    //                 else 0
    //
    // Use continuous assigns (`assign coin_pulse = ...;`).
    //--------------------------------------------------------------------------

    // TODO: coin_pulse and coin_val assigns


    //--------------------------------------------------------------------------
    // TODO 4: Vending FSMD
    //
    // Instantiate `vending_fsmd` with parameters PRICE and DVAL.  Connect:
    //   .clk(clk), .rst(rst),
    //   .coin_pulse(coin_pulse), .coin_val(coin_val),
    //   .vend(vend), .disp(disp_val), .disp_mode(disp_mode), .state_dbg(state_dbg)
    //--------------------------------------------------------------------------

    // TODO: vending_fsmd instantiation


    //--------------------------------------------------------------------------
    // TODO 5: Binary -> BCD
    //
    // Instantiate `double_dabble_14bit` to convert disp_val to 4 BCD nibbles.
    // Connect: .binary(disp_val), .bcd_ones(...), .bcd_tens(...), etc.
    //--------------------------------------------------------------------------

    // TODO: double_dabble_14bit instantiation


    //--------------------------------------------------------------------------
    // TODO 6: Build the 16-bit packed display word per disp_mode
    //
    // Nibble layout (rightmost = LSBs):
    //   disp_word[3:0]   -> rightmost digit
    //   disp_word[7:4]   -> next
    //   disp_word[11:8]  -> next
    //   disp_word[15:12] -> leftmost digit
    //
    // Per disp_mode value:
    //   0 (money) :  {bcd_thousands, bcd_hundreds, bcd_tens, bcd_ones}
    //   1 (FOOD)  :  16'hF00D            // hex_to_7seg renders 0/D as letters
    //   2 (change):  {4'hC, 4'h0, bcd_tens, bcd_ones}
    //   3 (blank) :  16'h0000
    //
    // Use a `reg [15:0] disp_word;` plus an `always @(*)` case statement.
    //--------------------------------------------------------------------------

    // TODO: declare disp_word and the case statement


    //--------------------------------------------------------------------------
    // TODO 7: hex_tdm display driver
    //
    // Instantiate `hex_tdm` with parameter .N(TDM_N).
    // Connect: .clk(clk), .rst(rst), .disp(disp_word), .seg(seg), .an(an)
    //--------------------------------------------------------------------------

    // TODO: hex_tdm instantiation


    //--------------------------------------------------------------------------
    // TODO 8: LED outputs
    //
    // Drive the 5-bit `led` bus:
    //   led[0]   = vend
    //   led[4:1] = state_dbg debug (concatenate state_dbg with a zero pad)
    //
    // Suggestion: `assign led = {state_dbg[2:0], 1'b0, vend};`
    //--------------------------------------------------------------------------

    // TODO: led assign

endmodule

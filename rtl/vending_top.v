`timescale 1ns / 1ps
// Vending Machine Top (Basys3) -- YOU COMPLETE THE TODOs
//
//   Buttons:  btnC = reset   btnN = nickel (5)   btnD = dime (10)   btnQ = quarter (25)
//   Display:  money while collecting, "FOOd" in DISP1, "C0" + change in DISP2
//   LEDs:     led[0] = vend,  led[4:2] = state,  led[1] = 0
//
//   btnN/btnD/btnQ -> 3 debouncers -> coin_pulse, coin_val -> vending_fsmd
//   vending_fsmd -> disp_val -> double_dabble_14bit -> disp_word -> hex_tdm -> seg, an
//
// The parameters let the testbench run this exact module fast.
// Leave the defaults alone for hardware.

module vending_top #(
    parameter [6:0] PRICE         = 7'd75,
    parameter       DVAL          = 200_000_000,   // 2 s at 100 MHz
    parameter       DEBOUNCE_TIME = 1_000_000,     // 10 ms at 100 MHz
    parameter       TDM_N         = 16             // about 763 Hz digit refresh
) (
    input        clk,
    input        btnC,          // reset
    input        btnN,          // nickel  (5 cents)
    input        btnD,          // dime    (10 cents)
    input        btnQ,          // quarter (25 cents)
    output [6:0] seg,
    output [3:0] an,
    output [4:0] led
);
    wire rst = btnC;

    // ---------------- 1. Coin buttons -> coin_pulse, coin_val ----------------
    wire pulse_n, pulse_d, pulse_q;

    debounced_edge_detector #(.DEBOUNCE_TIME(DEBOUNCE_TIME)) u_btn_n (
        .clk(clk), .rst(rst), .sig(btnN), .edge_out(pulse_n)
    );

    // TODO: two more debouncers, u_btn_d (btnD -> pulse_d) and
    //       u_btn_q (btnQ -> pulse_q). Copy the shape of u_btn_n.
    //
    // TODO: wire coin_pulse: 1 when any of the three pulses is 1.
    //       wire [6:0] coin_val: the value of the coin that fired
    //       (25, 10 or 5; 0 when none). Quarter wins if two fire at once.



    // ---------------- 2. The FSMD ----------------
    // TODO: declare the four wires that carry the FSMD's outputs:
    //       vend (1 bit), disp_val (14 bits), disp_mode (2 bits), state_dbg (3 bits)
    //
    // TODO: instantiate vending_fsmd with instance name u_fsmd.
    //       Pass PRICE and DVAL down as parameters, and connect every port.
    //       Its disp port connects to disp_val.



    // ---------------- Binary -> BCD (given) ----------------
    wire [3:0] bcd_ones, bcd_tens, bcd_hundreds, bcd_thousands;

    double_dabble_14bit u_bcd (
        .binary(disp_val),
        .bcd_ones(bcd_ones),
        .bcd_tens(bcd_tens),
        .bcd_hundreds(bcd_hundreds),
        .bcd_thousands(bcd_thousands)
    );

    // ---------------- 3. Display word ----------------
    // Four hex digits for hex_tdm, leftmost digit in [15:12].
    //   disp_mode 0 (money)  : the four BCD digits
    //   disp_mode 1 (FOOd)   : F, 0, 0, D (hex_to_7seg shows D as d)
    //   disp_mode 2 (change) : C, 0, then the tens and ones digits
    //   disp_mode 3 (unused) : all zeros
    reg [15:0] disp_word;

    // TODO: an always @(*) block with a case on disp_mode that sets disp_word.
    //       Include a default.



    // ---------------- 7-segment driver (given) ----------------
    hex_tdm #(.N(TDM_N)) u_tdm (
        .clk(clk),
        .rst(rst),
        .disp(disp_word),
        .seg(seg),
        .an(an)
    );

    // ---------------- LEDs (given) ----------------
    assign led = {state_dbg, 1'b0, vend};
endmodule

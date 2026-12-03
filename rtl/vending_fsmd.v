`timescale 1ns / 1ps
// Vending Machine FSMD -- YOU COMPLETE THIS FILE
//
// Build this from the state diagram (docs/vending_fsm_simplified.png).
//
// In Lab 9 the controller and the datapath were two modules joined by control
// wires (st_inc, m_load, ...). Here they are ONE module and there are no
// control wires: each data register reads `state` directly, and the synthesis
// tool builds the adder, subtractor, comparators and muxes for you.
//
//   WAIT --> COLLECT --> VEND --> DISP1 --> DISP2 --+
//    ^                                              |
//    +----------------------------------------------+
//
// The register transfers are written next to each bubble in the diagram.
// The diagram's DTIME < DVAL arrows become one status signal, dtime_done,
// that is 1 on the LAST clock of a display phase (dtime == DVAL - 1).
// DISP1 and DISP2 each last exactly DVAL clocks.
//
// Moore outputs (the diagram's DISP and Vend, plus disp_mode for the top):
//
//   state    vend  disp     disp_mode
//   WAIT      0    0        M_MONEY
//   COLLECT   0    money    M_MONEY
//   VEND      1    money    M_MONEY   (one clock; change is not loaded yet)
//   DISP1     0    0        M_FOOD
//   DISP2     0    change   M_CHANGE
//
// Keep every name below: the testbench reads dut.money and dut.change.

module vending_fsmd #(
    parameter [6:0] PRICE = 7'd75,           // cents
    parameter       DVAL  = 200_000_000      // clocks per display phase (2 s at 100 MHz)
) (
    input             clk,
    input             rst,
    input             coin_pulse,            // 1-clock pulse: a coin arrived
    input      [6:0]  coin_val,              // its value: 5, 10 or 25

    output reg        vend,                  // 1 for the one clock in VEND
    output reg [13:0] disp,                  // number to show (binary)
    output reg [1:0]  disp_mode,             // what the top shows (below)
    output     [2:0]  state_dbg              // state, for the LEDs
);
    // ---------------- State encoding (given) ----------------
    localparam WAIT    = 3'd0,
               COLLECT = 3'd1,
               VEND    = 3'd2,
               DISP1   = 3'd3,
               DISP2   = 3'd4;

    // ---------------- disp_mode codes (given; vending_top uses the same) ----------------
    localparam M_MONEY  = 2'd0,              // disp as 4 decimal digits
               M_FOOD   = 2'd1,              // the word FOOd
               M_CHANGE = 2'd2,              // C0 and disp as 2 digits
               M_BLANK  = 2'd3;

    reg [2:0] state, next_state;

    // ---------------- Data registers (given) ----------------
    // money is 7 bits: the most it can reach is 70 + 25 = 95 (below 128).
    reg [6:0]  money;
    reg [6:0]  change;
    reg [27:0] dtime;                        // 28 bits holds 200,000,000

    wire dtime_done;                         // TODO 6 assigns it

    assign state_dbg = state;

    // ======================= The control half =======================

    // ---------------- 1. State register ----------------
    // TODO: on every rising clock edge, go to WAIT if rst is 1,
    //       otherwise move to next_state.



    // ---------------- 2. Next-state logic ----------------
    // TODO: an always @(*) block with a case on state.
    //  - Start with next_state = state; so a self-loop needs no code.
    //  - One case item per state, from the arrows in the diagram.
    //    An arrow labeled 1 has no condition.
    //  - The DTIME < DVAL loops end when dtime_done is 1.
    //  - Add a default item that goes to WAIT.



    // ---------------- 3. Output logic (Moore) ----------------
    // TODO: an always @(*) block.
    //  - First give vend, disp and disp_mode a default value.
    //  - Then a case on state that sets them from the table at the top.



    // ======================= The data half =======================
    // Each register is its own always @(posedge clk) block:
    //   rst first, then a case on state. A state the case does not list
    //   (or a branch with no assignment) means the register HOLDS.

    // ---------------- 4. money register ----------------
    // TODO: the diagram's MONEY transfers in WAIT and COLLECT.
    //       A coin counts only on the clock when coin_pulse is 1.



    // ---------------- 5. change register ----------------
    // TODO: the diagram's CHANGE transfers in WAIT and VEND.



    // ---------------- 6. Display timer ----------------
    // TODO: an assign for dtime_done (see the top of the file), and
    //       a register that counts 0, 1, ... DVAL-1 in DISP1 and DISP2,
    //       goes back to 0 on the clock when dtime_done is 1,
    //       and is 0 in every other state.



endmodule

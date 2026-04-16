`timescale 1ns / 1ps
//==============================================================================
// Module: vending_fsmd  (STUDENT TEMPLATE)
//
// Single-FSMD vending machine.  Complete the TODOs below so the behavior
// matches the simplified state diagram in `Lab10/vending_fsm_simplified.png`.
//
//       WAIT  -->  COLLECT  -->  VEND  -->  DISP1  -->  DISP2  --+
//        ^                                                       |
//        +-------------------------------------------------------+
//
// State actions (datapath updates):
//   WAIT    : MONEY=0, CHANGE=0, DTIME=0, DISP=0          (init / between vends)
//   COLLECT : on coin_pulse, MONEY <= MONEY + COIN_VAL
//             stay while MONEY < PRICE, leave when MONEY >= PRICE
//   VEND    : CHANGE <= MONEY - PRICE, vend = 1
//   DISP1   : show "FOOD" for DVAL cycles
//   DISP2   : show CHANGE for DVAL cycles, then back to WAIT
//
// IMPORTANT: keep the port list, state names, and register names below
// unchanged.  The testbench reads dut.money / dut.change / dut.state directly.
//==============================================================================

module vending_fsmd #(
    parameter [6:0]  PRICE = 7'd75,
    parameter        DVAL  = 32'd200_000_000   // ~2 s @ 100 MHz; testbench overrides
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        coin_pulse,
    input  wire [6:0]  coin_val,

    output reg         vend,
    output reg  [13:0] disp,
    output reg  [1:0]  disp_mode,        // 0=money, 1=FOOD, 2=change, 3=blank
    output wire [2:0]  state_dbg
);

    // ------------------------------------------------------------------------
    // State encoding (provided)
    // ------------------------------------------------------------------------
    localparam [2:0] S_WAIT    = 3'd0;
    localparam [2:0] S_COLLECT = 3'd1;
    localparam [2:0] S_VEND    = 3'd2;
    localparam [2:0] S_DISP1   = 3'd3;
    localparam [2:0] S_DISP2   = 3'd4;

    // ------------------------------------------------------------------------
    // Datapath registers (DO NOT rename -- the testbench reads these by name)
    // ------------------------------------------------------------------------
    reg [2:0]  state, next_state;
    reg [6:0]  money;
    reg [6:0]  change;
    reg [31:0] dtime;

    assign state_dbg = state;

    // ------------------------------------------------------------------------
    // State register (provided)
    // ------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) state <= S_WAIT;
        else     state <= next_state;
    end

    // ------------------------------------------------------------------------
    // TODO 1: Next-state logic
    //
    // Complete the case statement.  Transition table from the diagram:
    //   S_WAIT    -> S_COLLECT     (auto-advance, no condition)
    //   S_COLLECT -> S_VEND        when (money >= PRICE)
    //   S_VEND    -> S_DISP1       (unconditional)
    //   S_DISP1   -> S_DISP2       when (dtime >= DVAL - 1)
    //   S_DISP2   -> S_WAIT        when (dtime >= DVAL - 1)
    //
    // EXAMPLE (provided): the WAIT branch is filled in for you.
    // ------------------------------------------------------------------------
    always @(*) begin
        next_state = state;        // default: stay in current state
        case (state)
            S_WAIT: next_state = S_COLLECT;     // worked example

            S_COLLECT: begin
                // TODO: if money >= PRICE, set next_state = S_VEND
            end

            S_VEND: begin
                // TODO: unconditional transition to S_DISP1
            end

            S_DISP1: begin
                // TODO: when dtime >= DVAL - 1, go to S_DISP2
            end

            S_DISP2: begin
                // TODO: when dtime >= DVAL - 1, return to S_WAIT
            end

            default: next_state = S_WAIT;
        endcase
    end

    // ------------------------------------------------------------------------
    // TODO 2: money register
    //
    // Behavior:
    //   - rst                              -> money <= 0
    //   - state == S_WAIT                  -> money <= 0    (clear between vends)
    //   - state == S_COLLECT and coin_pulse -> money <= money + coin_val
    //   - all other states                 -> hold
    // ------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            money <= 7'd0;
        end else begin
            // TODO: case (state) ... endcase

        end
    end

    // ------------------------------------------------------------------------
    // TODO 3: change register
    //
    // Behavior:
    //   - rst                  -> change <= 0
    //   - state == S_VEND      -> change <= money - PRICE
    //   - state == S_WAIT      -> change <= 0
    //   - otherwise            -> hold
    // ------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            change <= 7'd0;
        end else begin
            // TODO: latch (money - PRICE) when state == S_VEND;
            //       clear when state == S_WAIT.

        end
    end

    // ------------------------------------------------------------------------
    // TODO 4: dtime counter
    //
    // Behavior:
    //   - rst                              -> dtime <= 0
    //   - if next_state is S_DISP1 or S_DISP2:
    //       - if state == next_state       -> dtime <= dtime + 1   (still in phase)
    //       - else                          -> dtime <= 0           (entering phase)
    //   - otherwise                        -> dtime <= 0
    // ------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            dtime <= 32'd0;
        end else begin
            // TODO: increment while staying in DISP1/DISP2; reset on entry/elsewhere.

        end
    end

    // ------------------------------------------------------------------------
    // TODO 5: outputs (Moore -- function of current state only)
    //
    // For each state, set the three outputs:
    //   S_WAIT    : vend=0, disp=0,                disp_mode=0 (money)
    //   S_COLLECT : vend=0, disp={7'd0,money},     disp_mode=0
    //   S_VEND    : vend=1, disp={7'd0,change},    disp_mode=2 (change)
    //   S_DISP1   : vend=0, disp=0,                disp_mode=1 (FOOD)
    //   S_DISP2   : vend=0, disp={7'd0,change},    disp_mode=2
    //
    // EXAMPLE (provided): the S_VEND branch is filled in.
    // ------------------------------------------------------------------------
    always @(*) begin
        // Defaults
        vend      = 1'b0;
        disp      = 14'd0;
        disp_mode = 2'd3;          // blank

        case (state)
            S_VEND: begin
                vend      = 1'b1;
                disp      = {7'd0, change};
                disp_mode = 2'd2;
            end

            // TODO: S_WAIT branch

            // TODO: S_COLLECT branch

            // TODO: S_DISP1 branch

            // TODO: S_DISP2 branch

            default: begin
                vend      = 1'b0;
                disp      = 14'd0;
                disp_mode = 2'd3;
            end
        endcase
    end

endmodule

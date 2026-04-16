# Lab 10: Vending Machine FSMD

## Overview

In this lab, you will complete a single-FSMD vending machine. Unlike Lab 9 (which split the controller and datapath into two modules), here the **finite state machine and datapath are fused into one module** -- a "fused FSMD." This is the textbook FSMD form: each state bubble in the diagram has its register-transfer actions written right next to it.

You will complete two files -- the FSMD itself and the top-level module that wires it to the Basys3 board. All other modules (debouncer, BCD converter, 7-segment TDM driver) are provided.

**State Diagram (5 states):**

```
                              +-------+
                              | WAIT  |   MONEY=0, CHANGE=0, DTIME=0, DISP=0
                              +-------+
                                  | (auto-advance)
                                  v
            (MONEY < PRICE) +---------+
                  +---------| COLLECT |   on coin_pulse: MONEY <= MONEY + COIN_VAL
                  |         +---------+
                  v              | (MONEY >= PRICE)
                  +------------->|
                                  v
                              +-------+
                              | VEND  |   CHANGE <= MONEY - PRICE,  vend = 1
                              +-------+
                                  |
                                  v
            (DTIME < DVAL) +-------+
                  +--------| DISP1 |   show "FOOd"
                  |        +-------+
                  v            | (DTIME == DVAL)
                  +----------->|
                                v
            (DTIME < DVAL) +-------+
                  +--------| DISP2 |   show "C0" + CHANGE
                  |        +-------+
                  v            | (DTIME == DVAL)
                  +----------->|
                                v
                            (back to WAIT)
```

**Design Hierarchy:**
```
vending_top (board interface -- YOU COMPLETE)
├── debounced_edge_detector x3   (one per coin button, provided)
├── vending_fsmd                  (5-state FSMD -- YOU COMPLETE)
├── double_dabble_14bit           (binary -> BCD, provided)
└── hex_tdm                       (4-digit 7-segment driver, provided)
    ├── counter
    ├── tdm_scan
    ├── anode_decode
    ├── digit_mux
    └── hex_to_7seg
```

### Signal Flow: Buttons -> FSMD

The FSMD expects two clean signals that describe coin insertion:

| Signal | What it means |
|--------|---------------|
| `coin_pulse` (1 bit) | "Any coin button just fired." Exactly one clock cycle wide. |
| `coin_val` (7 bits)  | The value of *that* coin -- 5, 10, or 25 cents. |

Physical buttons don't come in that form -- they're **noisy** (mechanical bounce can make one press look like a dozen), and there are **three separate buttons** (btnN, btnD, btnQ), not one combined line. The top-level module bridges that gap:

```
btnN (raw)  --> debounced_edge_detector --> pulse_n ---+
btnD (raw)  --> debounced_edge_detector --> pulse_d ---+--> coin_pulse
btnQ (raw)  --> debounced_edge_detector --> pulse_q ---+        \
                                                                 \  (feeds FSMD)
                                  +-- if pulse_q -> 25           /
                                  +-- if pulse_d -> 10  ----> coin_val
                                  +-- if pulse_n ->  5          /
                                  +-- else       ->  0
```

Each `debounced_edge_detector` watches one raw button and emits a **single 1-cycle pulse** on each clean press. ORing the three pulses gives `coin_pulse` ("a coin was inserted"), and a small priority mux picks `coin_val` based on which button fired. Keeping this plumbing in `vending_top.v` means the FSMD can just read "a coin of value X arrived" without worrying about bounce or multi-button logic.

This is exactly the work you'll do in TODOs 2 and 3 of `vending_top.v` -- instantiate the three debouncers and build `coin_pulse` + `coin_val`.

---

## Pre-Lab / Background

Read the **simplified state diagram** image (`vending_fsm_simplified.png` in the parent `Lab10/` directory). Each state bubble is annotated with its register-transfer actions -- those become the body of `always` blocks inside `vending_fsmd.v`.

Key idea: a **fused FSMD** keeps the state register, next-state logic, datapath registers, and output logic all in the *same* module. The state register decides what the datapath does each cycle. This contrasts with Lab 9's split style, where control and data lived in separate modules.

---

## Your Tasks

1. **Complete `rtl/vending_fsmd.v`** -- Implement the 5-state FSM, the three datapath registers (money, change, dtime), and the Moore output logic.
2. **Complete `rtl/vending_top.v`** -- Declare internal wires, build the coin pulse and value mux, and instantiate the FSMD plus the BCD/display chain.

---

## Lab Activities

### Step 1: Vivado Project Setup
- [ ] Clone or download the Lab 10 template files
- [ ] Launch Vivado and create a new project
- [ ] Set the project location *outside* of the template directory
- [ ] Add all `.v` files from `rtl/` as **design sources**
- [ ] Add `tb/vending_fsmd_tb.v` as **simulation source**
- [ ] Add `constraints/basys3.xdc`
- [ ] Select the Basys3 board as target

### Step 2: Study the Provided State Diagram
- [ ] Open `vending_fsm_simplified.png` (in the parent `Lab10/` folder)
- [ ] For each state bubble, identify:
  - The state name (WAIT, COLLECT, VEND, DISP1, DISP2)
  - The register-transfer actions
  - The exit conditions on outgoing arrows
- [ ] Read the worked example (the WAIT state transition) at the top of `vending_fsmd.v`

### Step 3: Implement the FSMD
- [ ] Open `rtl/vending_fsmd.v`
- [ ] Search for `// TODO 1: State encoding` -- declare the 5 state localparams
- [ ] Search for `// TODO 2: State register` -- write the synchronous state register with reset to WAIT
- [ ] Search for `// TODO 3: Next-state logic` -- complete the case statement (WAIT branch is provided as an example)
- [ ] Search for `// TODO 4: money register` -- accumulate on `coin_pulse` while in COLLECT, clear in WAIT
- [ ] Search for `// TODO 5: change register` -- latch `money - PRICE` in VEND, clear in WAIT
- [ ] Search for `// TODO 6: dtime counter` -- reset on entry to DISP1/DISP2, increment while staying
- [ ] Search for `// TODO 7: vend output` -- assert during VEND state
- [ ] Search for `// TODO 8: disp/disp_mode outputs` -- pick the right value and mode per state

### Step 4: Wire Up the Top
- [ ] Open `rtl/vending_top.v`
- [ ] Search for `// TODO 1: internal wires` -- declare the wires the FSMD and display chain will share
- [ ] Search for `// TODO 2: debouncers` -- instantiate three `debounced_edge_detector` modules
- [ ] Search for `// TODO 3: coin combine` -- OR the three pulses; build the coin_val priority mux
- [ ] Search for `// TODO 4: FSMD instance` -- instantiate `vending_fsmd` with the wires above
- [ ] Search for `// TODO 5: BCD` -- instantiate `double_dabble_14bit`
- [ ] Search for `// TODO 6: disp_word` -- build the 16-bit packed nibble vector based on `disp_mode`
- [ ] Search for `// TODO 7: hex_tdm` -- instantiate the 7-segment driver
- [ ] Search for `// TODO 8: led` -- drive `led[0]` from `vend`

### Step 5: Simulation
- [ ] Set `vending_fsmd_tb` as the simulation top module
- [ ] Run behavioral simulation
- [ ] Verify the testbench prints **ALL TESTS PASS**
- [ ] If a test fails, read the message: it tells you which state/value was wrong and what was expected
- [ ] Fix any failures before proceeding to hardware

### Step 6: Hardware Implementation
- [ ] Set `vending_top` as the synthesis top module
- [ ] Synthesize, implement, and generate bitstream
- [ ] Program the Basys3
- [ ] Press **btnC** to reset
- [ ] Press **btnU/btnL/btnR** (nickel/dime/quarter) to insert coins
- [ ] Verify the 7-segment shows the running money total
- [ ] Insert enough coins to reach 75 cents -- verify:
  - The display switches to **FOOd** for ~2 seconds
  - Then to **C0xx** showing change for ~2 seconds
  - Then back to 0
  - **led[0]** pulses during the dispense cycle

---

## Checking Your Work

When you push your code, GitHub Actions will compile and test your design:

| CI Job | What It Tests | Files Compiled |
|--------|---------------|----------------|
| `test-fsmd` | The 5-state FSM and all three datapath registers | `rtl/vending_fsmd.v` + `tb/vending_fsmd_tb.v` |
| `build-top` | Lint compile of the full board-level wrap (catches port mismatches) | All `rtl/*.v` |

The `test-fsmd` job must show **ALL TESTS PASS** for full credit. The testbench runs 22 checks covering reset behavior, coin accumulation, exact and overpaid vending, and the display sequence.

---

## File Structure

```
Lab10_Project/
├── README.md                        # This file
├── rtl/
│   ├── vending_fsmd.v               # FSMD (YOU COMPLETE)
│   ├── vending_top.v                # Board top (YOU COMPLETE)
│   ├── debounced_edge_detector.v    # Button debouncer (provided)
│   ├── double_dabble_14bit.v        # Binary -> BCD (provided)
│   ├── hex_tdm.v                    # 7-seg TDM wrapper (provided)
│   ├── counter.v                    # Clock divider (provided)
│   ├── tdm_scan.v                   # Scan index (provided)
│   ├── anode_decode.v               # Anode decoder (provided)
│   ├── digit_mux.v                  # Nibble mux (provided)
│   └── hex_to_7seg.v                # Hex -> 7-seg decoder (provided)
├── tb/
│   └── vending_fsmd_tb.v            # Self-checking testbench (provided)
├── constraints/
│   └── basys3.xdc                   # Pin assignments (provided)
└── .github/workflows/
    └── test.yml                     # CI -- auto-tests on push
```

---

## Hardware Interface

### Inputs
| Port  | Pin | Description                       |
|-------|-----|-----------------------------------|
| `clk` | W5  | 100 MHz system clock              |
| `btnC`| U18 | Center button = synchronous reset |
| `btnN`| T18 | Up button    = nickel (5 cents)   |
| `btnD`| W19 | Left button  = dime   (10 cents)  |
| `btnQ`| T17 | Right button = quarter (25 cents) |

### Outputs
| Port      | Pins        | Description                                  |
|-----------|-------------|----------------------------------------------|
| `seg[6:0]`| W7..U7      | 7-segment cathodes (active-low)              |
| `an[3:0]` | U2..W4      | 7-segment anodes (active-low)                |
| `led[0]`  | U16         | Vend dispense indicator (high during VEND)   |
| `led[4:1]`| E19..W18    | FSM state debug                              |

### Display Layout

| Phase    | Display                          |
|----------|----------------------------------|
| COLLECT  | Decimal cents accumulated (e.g., `0075` for 75 cents) |
| DISP1    | `FOOd` (literal hex word) for ~2 seconds              |
| DISP2    | `C0xx` where `xx` is the change in cents              |

---

## Common Issues and Troubleshooting

### State Register
- **State stuck at X**: Add `localparam`s for state names and use them; don't use raw integers
- **Doesn't reset**: Reset is synchronous -- it must be checked *inside* `always @(posedge clk)`, not `@(rst)`
- **Stuck in WAIT**: WAIT auto-advances to COLLECT unconditionally -- no `if` is needed

### Datapath
- **Money never increments**: `coin_pulse` is a 1-cycle pulse; sample it inside the COLLECT branch only
- **Money keeps incrementing past PRICE**: Make sure money only updates while `state == COLLECT`
- **Change is wrong**: Latch `change <= money - PRICE` *inside* the VEND state branch, not COLLECT
- **dtime never reaches DVAL**: Use `dtime >= DVAL - 1` for the exit condition (off-by-one is the most common bug)

### Top Module
- **Undeclared identifier**: Missing wire declarations -- check bit widths (`[13:0]` for `disp_val`, `[1:0]` for `disp_mode`)
- **Display blank or wrong**: Verify the `disp_word` mux maps each `disp_mode` value to the correct nibble layout
- **Buttons don't register coins**: Each button needs its OWN `debounced_edge_detector` instance
- **Wrong coin value**: The priority mux for `coin_val` must match the pulse you're combining

---

## What to Submit

Demo your working hardware to the instructor during lab. Insert at least three different coin combinations (exact, overpay, and an underpay sequence followed by completion) and show the display + LED behavior.

No code submission is required -- GitHub CI will verify your Verilog automatically when you push.

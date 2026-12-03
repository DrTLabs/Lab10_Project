# Lab 10: Vending Machine (One FSMD)

The state diagram is `docs/vending_fsm_simplified.png`. The interactive guide is linked from the Canvas assignment.

## Overview

A vending machine sells one item for **75 cents**. Press the nickel, dime and quarter buttons and the display counts your money. At 75 cents or more it vends: the display shows **FOOd** for 2 seconds, then **C0** and your change for 2 seconds, then goes back to 0000 for the next customer.

In Lab 9 you split a design into two modules: a controller that decided *when*, and a datapath you drew part by part (registers, a mux, comparators), joined by control wires like `st_inc` and `m_load`. That is a good way to *see* the hardware. Working designers usually write it more compactly:

- **One module, an FSMD.** The state register and the data registers live together.
- **No control wires.** Each data register reads `state` directly: `case (state) ... COLLECT: money <= money + coin_val;`
- **The tools build the datapath.** You write `+`, `-` and `>=`; synthesis builds the adder, the subtractor, the comparators and the muxes. You never draw or instantiate them.

| What | Points | Due |
|---|---|---|
| Write the FSMD and the top module, pass both CI jobs, demo the board | 100 | see Canvas |

**Late policy:** 10% of the possible points per day late (any part of a day counts as a day). For GitHub-graded work, the time of your last push is the submission time.

---

## How the Pieces Fit Together

```
 state diagram (docs/vending_fsm_simplified.png)
   arrows + bubbles      ──> rtl/vending_fsmd.v  control half (TODO 1-3) ─┐
   register transfers    ──> rtl/vending_fsmd.v  data half    (TODO 4-6) ─┴> test-fsmd
 buttons, display        ──> rtl/vending_top.v   (TODO 1-3)               ──> test-top, demo
```

| From | Becomes | You write | Tested by |
|---|---|---|---|
| the diagram's bubbles and arrows | the **control half** of `rtl/vending_fsmd.v` | state register, next-state logic, Moore outputs | `test-fsmd` |
| the transfers written next to each bubble | the **data half** of `rtl/vending_fsmd.v` | the `money`, `change` and display-timer registers | `test-fsmd` |
| the board: 3 coin buttons, 7-segment display | `rtl/vending_top.v` | 2 debouncers + coin logic, the FSMD instance, the display word | `test-top`, the board |

The debouncer, the binary-to-BCD converter and the 7-segment driver are provided: the same modules as Labs 7 and 8.

---

## Files

```
rtl/vending_fsmd.v      YOU COMPLETE (TODO 1-6)
rtl/vending_top.v       YOU COMPLETE (TODO 1-3)
rtl/debounced_edge_detector.v, double_dabble_14bit.v,
    hex_tdm.v, counter.v, tdm_scan.v, anode_decode.v,
    digit_mux.v, hex_to_7seg.v                       provided
tb/vending_fsmd_tb.v    FSMD unit test (33 checks)   provided
tb/vending_top_tb.v     system test (15 checks)      provided
constraints/basys3.xdc                                provided
```

---

## What You Edit

Every place you write code is marked `// TODO`. Everything else is provided. Do not edit anything in `.github/` or `tb/`.

| File | TODOs | What to write |
|---|---|---|
| `rtl/vending_fsmd.v` | 6 | **control half:** state register, next-state `case`, Moore output `case`; **data half:** `money` register, `change` register, display timer + `dtime_done` |
| `rtl/vending_top.v` | 3 | debouncers `u_btn_d`, `u_btn_q` and `coin_pulse`/`coin_val`; four wires and the `u_fsmd` instance; the `disp_word` case |

**Work in this order:** control half, data half, then the top. Get `test-fsmd` passing before you touch the top.

---

## Step 1: Vivado Project

1. Create a Vivado project **outside** your repo folder, targeting the **Basys3** board.
2. Add all of `rtl/` as **design sources**, both `tb/` files as **simulation sources**, and `constraints/basys3.xdc` as the constraint file.

## Step 2: Control Half (guide page 1)

Complete TODO 1–3 in `rtl/vending_fsmd.v` from the state diagram and the output table at the top of the file. Then run `vending_fsmd_tb`: every line still FAILs, but `state`, `vend` and `mode` should already match what the test expects. `money` and `change` stay `x` until Step 3.

## Step 3: Data Half (guide page 2)

1. Complete TODO 4–6: one `always @(posedge clk)` block per register, `rst` first, then `case (state)`. A state you don't list keeps the register's value.
2. Run `vending_fsmd_tb`. It ends with **`ALL TESTS PASS (33/33)`**. Each `FAIL` line prints what the test expected and what your FSMD did: state, `vend`, `disp_mode`, `disp`, `money` and `change`.
3. Commit and push. The **Test vending_fsmd** job turns green.

## Step 4: Top Module (guide page 3)

Complete TODO 1–3 in `rtl/vending_top.v`. Until the four FSMD wires are declared, the top doesn't compile: the given `u_bcd` and LED lines already use them.

## Step 5: System Simulation (guide page 4)

1. Set `vending_top_tb` as the simulation top. Vivado's default 1000 ns is not enough: type `run all` in the Tcl console (or run about 4 µs).
2. The test presses the coin buttons for two sales and checks the 16-bit word sent to the display after each press: the running total, **FOOd**, **C0** + change, one vend pulse per sale, and the display scan. It must end with **`ALL TESTS PASS (15/15)`**.
3. Commit and push. Both CI jobs must be green.

## Step 6: Program the Board and Demo

1. Right-click `vending_top` → **Set as Top**. **Generate Bitstream**, then **Program Device**.
2. **btnN** (up) = nickel, **btnD** (left) = dime, **btnQ** (right) = quarter, **btnC** = reset.
3. **Demo** to the instructor or TA: an exact sale (Q D N Q D → FOOd → C000), an overpay (Q Q D D D → C005), and the largest total (Q Q D D Q → C020). `led[4:2]` shows the state. `led0` (vend) is on for a single clock, too short to see.

---

## Grading

| Component | Points |
|---|---|
| `Test vending_fsmd` CI job | 35 |
| `Test full vending system` CI job | 35 |
| Hardware demo (instructor/TA sign-off) | 30 |
| **Lab 10** | **100** |

---

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| Every line says `money=x change=x` | TODO 4 and 5 are still empty, or have no `rst` branch |
| Every line says `got ???` | the state register (TODO 1) is empty, or `rst` doesn't go to `WAIT` |
| Stuck in WAIT | WAIT's arrow is labeled 1: no `if` |
| "no coin_pulse: money holds" fails | money adds `coin_val` without checking `coin_pulse` |
| Never leaves COLLECT, or leaves at 70 | compare `money` with `PRICE` using the diagram's condition |
| "after DVAL clocks DISP1 goes to DISP2" fails | `dtime_done` must be `dtime == DVAL - 1`; or the timer isn't cleared on `dtime_done` |
| DISP2 is too short or skipped | the timer must count in DISP1 **and** DISP2, starting from 0 in each |
| Change is 0 or wrong | `change` loads `money - PRICE` in VEND and holds through DISP1 and DISP2 |
| `=` vs `<=` mixed up | `=` in `always @(*)`, `<=` in `always @(posedge clk)` |
| `Unable to bind wire ... vend` | TODO 2 in the top: declare `vend`, `disp_val`, `disp_mode`, `state_dbg` |
| A coin shows the wrong total | `coin_val` constants, or a debouncer wired to the wrong button |
| FOOd never appears in `vending_top_tb` | `disp_word` case, or `.DVAL(DVAL)` not passed to `u_fsmd` |
| Change digits backwards (`c002`) | the change line of `disp_word`: tens before ones |
| Vivado passes but CI fails | a file was not committed, or a name differs in case |

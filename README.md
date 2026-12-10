# Challenge 2(B): 4-Bit Adder-Subtractor

## Design report

### 1. Objective

The circuit computes the sum or the difference of two 4-bit unsigned numbers,
selected by a single mode input. When the mode input is LOW the circuit adds
the two operands; when it is HIGH the circuit subtracts the second operand
from the first. Subtraction is performed using the standard two's-complement
method (invert the subtrahend and add 1) so that a single adder datapath
serves both operations, rather than building separate adder and subtractor
networks.

The arithmetic unit is implemented as a structural Verilog network using
2-input NAND gates only. No `always` blocks or `assign` statements are used
in the design.

### 2. Input and output definition

| Signal | Description |
|---|---|
| `A[3:0]` | 4-bit operand (minuend in subtract mode) |
| `B[3:0]` | 4-bit operand (subtrahend in subtract mode) |
| `SUB` | Mode select: `0` = add (`A + B`), `1` = subtract (`A − B`) |
| `RESULT[3:0]` | Sum or difference |
| `COUT` | Carry-out, meaningful only when `SUB = 0` |
| `BORROW` | Borrow-out, meaningful only when `SUB = 1` |

For the Boolean derivation, each bit position `i` is written with its own
local variables:

\[
A_i = A[i], \quad B_i = B[i], \quad S = SUB, \quad bx_i = B_i \oplus S.
\]

`bx_i` is the bit of `B` actually fed into the adder core: when `S = 0`,
`bx_i = B_i`; when `S = 1`, `bx_i = B_i'`, the one's-complement of `B_i`.
A prime denotes complementation, multiplication (or adjacency) denotes AND,
`+` denotes OR, and `⊕` denotes XOR.

### 3. Required truth behaviour

Because the inputs span 4 + 4 + 1 = 9 bits, the full truth table has 512
rows; it is not reproduced in full here but is generated and checked
exhaustively by the testbench (Section 9). A representative subset is shown
below to illustrate both modes:

| `A` | `B` | `SUB` | `RESULT` | `COUT` | `BORROW` | Meaning |
|:---:|:---:|:---:|:---:|:---:|:---:|---|
| 0000 | 0000 | 0 | 0000 | 0 | 0 | 0 + 0 |
| 0111 | 0001 | 0 | 1000 | 0 | 0 | 7 + 1 |
| 1111 | 0001 | 0 | 0000 | 1 | 0 | 15 + 1, carry out |
| 0101 | 0101 | 1 | 0000 | 0 | 0 | 5 − 5, exact |
| 0011 | 0101 | 1 | 1110 | 0 | 1 | 3 − 5, borrow |
| 1000 | 0001 | 1 | 0111 | 0 | 0 | 8 − 1 |

Every one of the 512 input combinations corresponds to a defined arithmetic
result — there are no don't-care conditions in this design, unlike a
code-conversion circuit with unused input patterns.

### 4. Boolean derivation and Karnaugh-map minimisation

#### 4.1 Bit 0 (special case)

At bit 0, the carry-in equals `SUB` directly (the "+1" of the two's-complement
operation enters here), and the sum uses the true value of `B_0`, not `bx_0`.
Writing the sum out in full:

\[
RESULT[0] = A_0 \oplus B_0 \oplus S \oplus S = A_0 \oplus B_0,
\]

since the two occurrences of `S` cancel under XOR. So `RESULT[0]` does not
depend on `SUB` at all, and no Karnaugh map is needed for it — it collapses
to a plain two-variable XOR.

`carry[1]`, the carry generated out of bit 0, does depend on all three
variables \(A_0, B_0, S\). Its truth table and Karnaugh map (`A_0` as rows,
`B_0 S` as columns in Gray-code order) are:

| `A_0 \ B_0 S` | 00 | 01 | 11 | 10 |
|:---:|:---:|:---:|:---:|:---:|
| 0 | 0 | 1 | 0 | 0 |
| 1 | 0 | 1 | 1 | 1 |

No don't-cares arise here. The groups give:
- `B_0' S`: the column where `B_0 = 0, S = 1`, covering both rows.
- `A_0 B_0`: the two cells where `A_0 = 1, B_0 = 1`, regardless of `S`.

Therefore,

\[
\boxed{carry[1] = A_0 B_0 + B_0' S}
\]

#### 4.2 Bits 1 through 3 (generic full adder)

Each of bits 1–3 is a standard full adder with inputs \(A_i\), \(bx_i\) and a
carry-in, so one generic 3-variable derivation covers all three bit
positions. Writing the propagate term \(P_i = A_i \oplus bx_i\) and the
generate term \(G_i = A_i \cdot bx_i\), the full-adder truth table (rows
`A`, columns `bx, Cin` in Gray-code order) gives:

Sum (`S_i = P_i \oplus Cin`):

| `A \ bx,Cin` | 00 | 01 | 11 | 10 |
|:---:|:---:|:---:|:---:|:---:|
| 0 | 0 | 1 | 0 | 1 |
| 1 | 1 | 0 | 1 | 0 |

This is a checkerboard pattern — no adjacent cells can be grouped, which is
expected, since XOR has no simpler two-level SOP form. It is implemented
directly as \(RESULT[i] = P_i \oplus Cin_i\).

Carry-out (`Cout`):

| `A \ bx,Cin` | 00 | 01 | 11 | 10 |
|:---:|:---:|:---:|:---:|:---:|
| 0 | 0 | 0 | 1 | 0 |
| 1 | 0 | 1 | 1 | 1 |

The groups give:
- \(bx_i \cdot Cin_i\): the column where both are 1, covering both rows.
- \(A_i \cdot Cin_i\): the two cells where `A = 1` and `Cin = 1`.
- \(A_i \cdot bx_i\): the two cells where `A = 1` and `bx = 1`.

Therefore,

\[
\boxed{carry[i+1] = A_i bx_i + bx_i \cdot Cin_i + A_i \cdot Cin_i = G_i + P_i \cdot Cin_i}
\]

which is the standard generate/propagate carry recurrence, applied here with
`bx_i` in place of a plain `B_i` so the same hardware handles both addition
and subtraction.

#### 4.3 Status outputs (`COUT`, `BORROW`)

`COUT` and `BORROW` are mutually exclusive — exactly one can be active,
depending on `SUB` and the final carry `carry[4]`. The truth table over
`SUB` and `carry[4]` is fully defined (no don't-cares):

| `SUB` | `carry[4]` | `COUT` | `BORROW` |
|:---:|:---:|:---:|:---:|
| 0 | 0 | 0 | 0 |
| 0 | 1 | 1 | 0 |
| 1 | 0 | 0 | 1 |
| 1 | 1 | 0 | 0 |

Both outputs read off directly as products of two variables — a Karnaugh map
is not needed to see the grouping:

\[
\boxed{COUT = SUB' \cdot carry[4]}
\qquad
\boxed{BORROW = SUB \cdot carry[4]'}
\]

### 5. Consolidated Boolean expressions

| Output | Minimised Boolean expression |
|:---:|---|
| `RESULT[0]` | \(A_0 \oplus B_0\) |
| `carry[1]` | \(A_0 B_0 + B_0' S\) |
| `RESULT[i]`, `i=1..3` | \(P_i \oplus carry[i]\), where \(P_i = A_i \oplus bx_i\) |
| `carry[i+1]`, `i=1..3` | \(A_i bx_i + bx_i \cdot carry[i] + A_i \cdot carry[i]\) |
| `COUT` | \(SUB' \cdot carry[4]\) |
| `BORROW` | \(SUB \cdot carry[4]'\) |

These expressions are the Boolean functions implemented by the submitted
NAND network.

### 6. NAND-only implementation and optimisation

All logic gates in the DUT are 2-input NAND primitives. An input inversion
is implemented by connecting both inputs of a NAND gate to the same signal:

\[
X' = \operatorname{NAND}(X, X).
\]

A 2-input XOR is built from four NAND gates (module `xor2_nand`), and its
first-stage output, \((A\cdot B)'\), is exposed separately so the carry logic
can reuse it instead of recomputing the same AND term.

The carry recurrence relies on De Morgan's theorem directly: if
\(F = G + P \cdot Cin\), then

\[
F = \big( (A\,bx)' \cdot (P \cdot Cin)' \big)',
\]

so a single two-level NAND pair produces the OR with no separate OR gate or
inverter anywhere in the carry chain.

#### 6.1 Shared intermediate logic

| Internal net | Function | Reuse in the circuit |
|---|---|---|
| `n_ab0` | \((A_0 B_0)'\) | Bit-0 sum (`RESULT[0]`, via `xor2_nand`) and bit-0 carry (`carry[1]`) |
| `bx[i]` | \(B_i \oplus S\) | Propagate term `p[i]` and generate term `n_g[i]` for the same bit |
| `n_g[i]` | \((A_i \cdot bx_i)'\) | Carry-generate term, feeds directly into `carry[i+1]` |
| `p[i]` | \(A_i \oplus bx_i\) | Sum output `RESULT[i]` and the carry-propagate term `n_pc[i]` |
| `n_sc` | \((SUB \cdot carry[4])'\) | Shared by both `COUT` and `BORROW` |

This sharing means every bit's XOR and carry logic reuses one internal NAND
output rather than rebuilding the same product term twice, and the two
status outputs share one NAND instead of being built independently.

#### 6.2 NAND gate-count calculation

The gate count below is taken directly from the NAND primitive instances in
`adder_subtractor_4bit.v`, counting each `xor2_nand` instantiation as 4
gates (`g1`–`g4` inside that module).

| Functional section | Gate instances | Number of 2-input NAND gates |
|---|---|---:|
| Bit-0 sum (`xor2_nand`) | `u_sum0` | 4 |
| Bit-0 carry logic | `g_b0_inv`, `g_sub_b0`, `g_carry1` | 3 |
| Bit-1 `bx`/propagate/sum (`xor2_nand` × 3) | `u_bx1`, `u_p1`, `u_sum1` | 12 |
| Bit-1 carry | `g_carry2` | 1 |
| Bit-2 `bx`/propagate/sum (`xor2_nand` × 3) | `u_bx2`, `u_p2`, `u_sum2` | 12 |
| Bit-2 carry | `g_carry3` | 1 |
| Bit-3 `bx`/propagate/sum (`xor2_nand` × 3) | `u_bx3`, `u_p3`, `u_sum3` | 12 |
| Bit-3 carry | `g_carry4` | 1 |
| Status outputs | `g_status1`–`g_status5` | 5 |
| **Total** | | **51** |

All 51 instances are 2-input NAND gates. No AND, OR, NOT, XOR or other gate
primitives are instantiated in the DUT.

### 7. Logic-depth calculation

Logic depth is measured as the number of cascaded NAND-gate levels from a
primary input to an output. Primary input signals (`A`, `B`, `SUB`) are
assigned depth 0. A NAND gate's output depth is one plus the maximum depth
of its inputs; a NAND used as an inverter still contributes one level.

The principal intermediate levels, worked through bit by bit:

| Signal | NAND depth |
|---|---:|
| `n_ab0`, `n_b0` | 1 |
| `n_sub_b0` | 2 |
| `RESULT[0]`, `carry[1]` | 3 |
| `bx[1]`, `bx[2]`, `bx[3]` | 3 |
| `p[1]`, `p[2]`, `p[3]` | 6 |
| `n_g[1]`, `n_g[2]`, `n_g[3]` | 4 |
| `n_pc[1]` | 7 |
| `carry[2]` | 8 |
| `n_pc[2]` | 9 |
| `carry[3]` | 10 |
| `n_pc[3]` | 11 |
| `carry[4]` | 12 |
| `n_sc` | 13 |
| `n_cout_pre`, `n_borrow_pre` | 14 |

The output depths are therefore:

| Output | NAND logic depth |
|:---:|---:|
| `RESULT[0]` | 3 |
| `RESULT[1]` | 9 |
| `RESULT[2]` | 11 |
| `RESULT[3]` | 13 |
| `COUT` | 15 |
| `BORROW` | 15 |

\[
\boxed{\text{Maximum logic depth} = 15 \text{ NAND levels, at outputs } COUT \text{ and } BORROW}
\]

This is the expected trade-off for a ripple-carry design: the carry has to
propagate through all four bits before the status outputs can settle, in
exchange for a smaller gate count than a carry-lookahead implementation.

### 8. Verilog implementation files

The project contains the following Verilog source files:

| File | Purpose |
|---|---|
| `adder_subtractor_4bit.v` | Structural 4-bit adder-subtractor using the 2-input NAND network (`xor2_nand` helper module + `adder_subtractor_4bit` top module) |
| `tb_adder_subtractor_4bit.v` | Self-checking testbench that sweeps all 512 input combinations and reports mismatches |

The source files included in this archive are the participant-provided
files. Their Verilog contents have been preserved without modification.

### 9. Simulation and functional verification

The testbench instantiates `adder_subtractor_4bit` and sweeps every
combination of `SUB` (2 values) × `A` (16 values) × `B` (16 values), giving
512 cases in total. Each case is compared against a behavioural reference
computed with Verilog's own `+` and `-` operators, and any mismatch is
printed with the inputs, the DUT's outputs, and the expected values. It also
creates a Value Change Dump file named `adder_subtractor.vcd` using
`$dumpfile` and `$dumpvars`.

#### Simulation environment

The design was simulated using Icarus Verilog on EDA Playground:

```
iverilog -o sim.out adder_subtractor_4bit.v tb_adder_subtractor_4bit.v
vvp sim.out
```

Console result:

```
Total combinations checked : 512
Total mismatches           : 0
PASS: all 512 combinations verified.
```

This console output is captured in `screenshots/eda_playground_console_pass.png`
and preserved as plain text in `sim_log.txt`.

The VCD trace was opened in GTKWave to inspect `A`, `B`, `SUB`, `RESULT`,
`COUT`, `BORROW` and the internal `carry[4:1]` bus. Three waveform captures
are included under `screenshots/`:

| Screenshot | What it shows |
|---|---|
| `gtkwave_add_mode_overview.png` | `SUB = 0` sweep with `B = 2` held, `RESULT` and `COUT` tracking addition correctly across the full range of `A` |
| `gtkwave_subtract_mode_zoom.png` | `A = 3, B = 5, SUB = 1`: `3 − 5 = −2 = 0xE` in two's complement, with `BORROW` asserted — matches the trace |
| `gtkwave_carry_overflow_zoom.png` | `A = F, B = 1, SUB = 0`: `0xF + 0x1 = 0x10`, so `RESULT` wraps to `0` with `COUT` asserted — matches the trace |

### 10. Conclusion

A 4-bit adder-subtractor with two's-complement-based subtraction has been
implemented as a structural network of 2-input NAND gates. The bit-0 sum and
carry were minimised with a dedicated Karnaugh map exploiting the fact that
the carry-in equals `SUB` directly; bits 1–3 use a generic generate/propagate
full-adder derivation applied uniformly across all three positions. Shared
intermediate terms (`n_ab0`, `bx[i]`, `n_g[i]`, `p[i]`, `n_sc`) are reused
across the sum and carry paths rather than recomputed. The submitted netlist
contains **51 two-input NAND gates**, and its maximum output logic depth is
**15 NAND levels**, at the `COUT`/`BORROW` outputs. Functional correctness
was verified exhaustively against all 512 input combinations, with 0
mismatches reported.

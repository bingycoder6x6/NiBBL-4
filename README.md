<div align="center">

# NibbleLoop

**4 bits of data. 16 bytes of code. One instruction per clock.**

![RTL](https://img.shields.io/badge/RTL-SystemVerilog-7357ff?style=flat-square)
![Core](https://img.shields.io/badge/core-single--cycle-126782?style=flat-square)
![Simulation](https://img.shields.io/badge/Verilator-16%2C777%2C216_cases_passed-17845e?style=flat-square)

[First program](#first-program) · [Datapath](#datapath) · [Instruction set](#instruction-set) · [Simulation](#simulation) · [Pipeline plans](#pipeline-plans)

</div>

I built NibbleLoop to learn pipelining on a processor small enough to trace by hand. Every register fits in one hex digit. The entire program fits in a single line of hex. When the PC rolls past address `F`, the program runs again.

The current core is single-cycle. It gives me a working reference for checking the pipelined version, down to the register that changes on each rising edge.

## First program

Load these 16 bytes in address order and watch **R0 count from 0 to F**.

```text
A1 22 00 00 00 00 00 00 00 00 00 00 00 00 00 00
```

| Address | Byte | Assembly | Effect |
|---|---|---|---|
| `0` | `A1` | `MOVI R2, 1` | Set the increment to one |
| `1` | `22` | `ADD R0, R2` | Increment R0 |
| `2–F` | `00` | `NOP` | Preserve the registers until the PC wraps |

The trick is leaving R0 alone at address zero. Reset clears it once, then every lap adds one. After 16 laps, R0 wraps from `F` to `0`. The program stays in memory the whole time.

## Datapath

```mermaid
flowchart TD
    PC["4-bit PC"] -->|address| MEM["16 × 8 instruction memory"]
    MEM -->|instruction| DEC["Decoder"]
    DEC -->|rs1, rs2, rd, reg_we| RF["4 × 4 register file"]
    DEC -->|imm, imm_sel| MUX["Operand B mux"]
    RF -->|opB| MUX
    RF -->|opA| ALU["4-bit ALU"]
    DEC -->|alu_op| ALU
    MUX -->|alu_B| ALU
    ALU -->|writeback on rising edge| RF
```

The instruction memory and both register read ports are asynchronous. During a cycle, the decoder selects the operands and the ALU computes the result. On the rising edge, the register file writes the result if enabled and the PC advances.

**Waveform tip** — Sample `result` before the rising edge and the destination register just after it. Once the PC advances, `result` starts reflecting the next instruction.

## Instruction set

Each instruction occupies one byte. In register operations, `dd` selects both the first operand and the destination. `ss` selects the second operand. All four registers are writable, including R0.

| Instruction | Encoding | Effect |
|---|---|---|
| `NOP` | `0000 xxxx` | Preserve all registers |
| `MOVI Rd, imm` | `10dd iiii` | Rd ← unsigned immediate |
| `ADD Rd, Rs` | `0010 ddss` | Rd ← Rd + Rs |
| `SUB Rd, Rs` | `0011 ddss` | Rd ← Rd − Rs |
| `AND Rd, Rs` | `0100 ddss` | Rd ← Rd AND Rs |
| `OR Rd, Rs` | `0101 ddss` | Rd ← Rd OR Rs |
| `XOR Rd, Rs` | `0110 ddss` | Rd ← Rd XOR Rs |
| `NOT Rd` | `0111 ddxx` | Rd ← bitwise complement of Rd |

`x` marks an ignored bit. Arithmetic wraps modulo 16. Reserved encodings disable writeback. The decoder translates the two-bit MOVI prefix `10` into the internal ALU control code `0001`, leaving room for all 16 immediate values.

## Programming the core

The top module is `RTL_proctop`. Load instructions through its write port while holding the CPU in synchronous reset.

1. Assert `rst` and `we`. Drive the 4-bit `wr_addr` and 8-bit `wr_data` before each rising edge.
2. Write all 16 addresses, filling unused slots with `8'h00`. Reset clears the PC and registers while preserving instruction memory.
3. After the last write, deassert `we` and `rst` on a falling edge. Execution begins at address zero.

## Simulation

The commands below use the simulation bundle's `rtl/` and `tb/` directories. Include only one definition of `RTL_programcounter`. The tested version uses nonblocking assignments for PC updates.

### Verilator

```bash
verilator --binary --timing -Wno-fatal --top-module tb_RTL_proctop rtl/*.sv tb/tb_RTL_proctop.sv
./obj_dir/Vtb_RTL_proctop
./obj_dir/Vtb_RTL_proctop +FULL
```

The default run checks 65,536 target cases. The full run uses four real MOVI instructions to establish each starting register state, then executes the target instruction at address 4.

### Vivado

Add `rtl/*.sv` as design sources and `tb/tb_RTL_proctop.sv` as a simulation source. Select `tb_RTL_proctop` as the simulation top and run behavioral simulation. Use **Run All** for the default suite.

For a quick waveform check, run the first 230 ns. The testbench starts with `MOVI R1, 5`, `MOVI R2, 3`, then `ADD R1, R2`. Look for R1 changing from 5 to 8.

## Verification results

The self-checking testbench compares the fetched instruction, ALU result and write controls against a reference model before writeback. After each edge it checks the PC and all four registers.

| Verilator run | Target cases | Instructions checked | Result |
|---|---:|---:|---|
| Default | 65,536 | 342,051 | Passed |
| Full | 16,777,216 | 83,900,451 | Passed |

The full sweep covers **256 instruction bytes × 65,536 register states**. Separate tests exercise every byte at every instruction address, PC hold and wraparound, and 128 deterministic mixed programs. PC hold uses a standalone PC instance because the integrated core ties its enable high.

The exhaustive claim applies to individual instructions across register states. Longer programs are sampled. These are RTL simulation results, with no physical timing claims.

## Pipeline plans

The first pipeline test will be just two instructions.

```asm
MOVI R1, 5
ADD  R2, R1
```

Starting from reset, R2 must end up holding 5. In a three-stage pipeline, ADD can capture the old R1 on the same edge that MOVI writes 5. That makes this tiny program a useful test for the first data hazard.

- [x] Single-cycle core and programmable instruction memory
- [x] Reference model and exhaustive instruction sweep
- [ ] Split fetch, decode and execute/writeback with IF/ID and ID/EX registers
- [ ] Reproduce the stale read, then implement stalling and forwarding
- [ ] Compare register writes against the single-cycle reference in program order

---

Built by [Jayanth R](https://github.com/bingycoder6x6)

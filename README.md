# 5-Stage Pipelined RISC-V Processor

![Verilog](https://img.shields.io/badge/HDL-Verilog-blue)
![ISA](https://img.shields.io/badge/ISA-RV64I%20subset-green)
![Simulator](https://img.shields.io/badge/sim-Icarus%20Verilog-orange)

A 64-bit, 5-stage pipelined RISC-V processor written in Verilog. It implements a useful subset of RV64I with full data forwarding, load-use stall detection and early branch resolution in the decode stage. The repository also includes a small assembler, self-checking test programs, a cycle-by-cycle trace testbench and GTKWave setup.

## Features

- Classic 5-stage pipeline: **IF, ID, EX, MEM, WB** with four pipeline registers
- **Forwarding unit** for EX/MEM and MEM/WB results, including double-hazard priority
- **Hazard detection unit** that inserts a one-cycle bubble on load-use hazards
- **Early branch resolution in ID** with a dedicated comparator and branch operand forwarding, so a taken branch costs a single flushed fetch
- **Write-through register file** that removes the WB-to-ID read hazard
- **Gate-level ALU** built from a 64-bit ripple-carry adder/subtractor made of full adders
- Python **assembler** that turns `.s` programs into the instruction memory image
- Two testbenches: a quiet one that dumps a VCD, and a verbose one that prints every pipeline stage each cycle

## Specifications

| Item | Value |
|---|---|
| Datapath width | 64 bit |
| Pipeline depth | 5 stages |
| Register file | 32 x 64 bit, `x0` hardwired to zero, 2 read ports and 1 write port |
| Instruction memory | 4 KiB, byte addressed, big-endian, loaded from a hex file |
| Data memory | 1 KiB, byte addressed, big-endian, 64-bit accesses |
| Branch policy | Predict not taken, resolved in ID, 1 cycle penalty when taken |
| Supported instructions | `add` `sub` `and` `or` `addi` `ld` `sd` `beq` |

## Pipeline overview

```mermaid
flowchart LR
    IF["IF<br/>PC, Instr Mem"] --> R1(["IF/ID"])
    R1 --> ID["ID<br/>Decode, Reg File,<br/>Imm Gen, Branch Compare"]
    ID --> R2(["ID/EX"])
    R2 --> EX["EX<br/>ALU, Forward Muxes"]
    EX --> R3(["EX/MEM"])
    R3 --> MEM["MEM<br/>Data Memory"]
    MEM --> R4(["MEM/WB"])
    R4 --> WB["WB<br/>Write Back"]

    FU{{"Forwarding Unit"}} -.-> EX
    R3 -.-> FU
    R4 -.-> FU
    HDU{{"Hazard Detection Unit"}} -.->|stall / flush| IF
    HDU -.->|stall / flush| R1
    HDU -.->|bubble| R2
    ID -.->|branch taken| IF
    WB -.-> ID
```

## Hazard handling

| Hazard | Example | Resolution |
|---|---|---|
| Data, result one instruction back | `addi x1,x0,5` then `add x3,x1,x2` | Forward from EX/MEM into the ALU |
| Data, result two instructions back | producer, any instruction, consumer | Forward from MEM/WB into the ALU |
| Double data hazard | two writes to `x1` then a read | EX/MEM has priority over MEM/WB |
| Write-back and decode in the same cycle | consumer in ID while producer is in WB | Register file write-through bypass |
| Load-use | `ld x2,0(x0)` then `add x3,x2,x1` | Freeze PC and IF/ID, insert a bubble, then forward |
| Branch operand from ALU | `addi x4,..` then `beq x3,x4,..` | Forward into the ID comparator, stall one cycle if the producer is still in EX |
| Branch operand from a load | `ld x7,..` then `beq x7,x1,..` | Stall until the loaded value is available |
| Taken branch | `beq` resolves in ID | Redirect PC and flush the wrong-path instruction in IF/ID |

The forwarding unit never forwards for `x0` and only forwards when the producing instruction actually writes a register. A full description of each mechanism is in [docs/design.md](docs/design.md).

## Getting started

**Requirements:** [Icarus Verilog](https://steveicarus.github.io/iverilog/), Python 3, and optionally [GTKWave](https://gtkwave.sourceforge.net/).

```bash
git clone https://github.com/rithikreddypalla/Pipelined_RISC-V_Processor.git
cd Pipelined_RISC-V_Processor

make run                  # assemble and simulate programs/default.s
make run PROG=hazards     # run another program from programs/
make fib                  # shortcut for the Fibonacci program
make verbose PROG=hazards # cycle-by-cycle trace of all five stages
make wave                 # open build/wave.vcd in GTKWave
make clean
```

Simulation output goes to `build/`:

| File | Content |
|---|---|
| `register_file.txt` | Final value of x0 to x31 in hex, followed by the cycle count on the last line |
| `data_mem.txt` | Final data memory, one byte per line |
| `wave.vcd` | Waveform dump of the whole design |

### Writing your own program

Put an assembly file in `programs/` and run it with `make run PROG=<name>`. The assembler accepts `add`, `sub`, `and`, `or`, `addi`, `ld`, `sd` and `beq` with numeric immediates and `#` comments. Branch offsets are in bytes relative to the branch. Finish the program with four NOPs (`add x0, x0, x0`) so the last instruction drains the pipeline, because the testbench stops once the instruction memory returns all zeros.

## Verification

Three programs ship with the repository, each checked against hand-computed expected values.

| Program | What it covers | Cycles | Key results |
|---|---|---|---|
| `default.s` | ALU ops, `ld`/`sd`, forwarding, taken branch | 20 | `x1=15` `x2=-5` `x10=15` `x13=30` |
| `hazards.s` | Load-use stall, branch operand forwarding, branch on ALU result and on a load, wrong-path flush | 21 | `x3=14` `x6=15` `x7=7` `x9=1`, flushed `x5=0` `x8=0`, `mem[0]=7` |
| `fibonacci.s` | Loop with back-to-back branches and loop-carried dependencies | 55 | `x2=8` (F(6)), `x3=13`, `mem[0]=8` |

The flushed writes to `x5` and `x8` in `hazards.s` stay zero, which confirms that wrong-path instructions never commit.

## Repository layout

```
.
├── rtl/                     Synthesizable design
│   ├── processor_pipelined.v  Top level, wires the five stages together
│   ├── forwarding_unit.v
│   ├── hazard_detection_unit.v
│   ├── if_id_stage_register_we.v, id_ex_stage_register.v,
│   │   ex_mem_stage_register.v, mem_wb_stage_register.v
│   ├── pc.v, instruction_mem.v, register.v, control.v,
│   │   immediate_gen.v, data_memory.v, mux.v
│   └── alu/                 ALU, ALU control, adder, subtractor, shifter
├── tb/
│   ├── pipe_tb.v            Quiet testbench with VCD dump
│   ├── pipe_tb_prints.v     Verbose per-cycle pipeline trace
│   └── wave.gtkw            GTKWave signal layout
├── programs/                Assembly test programs
├── scripts/assembler.py     Assembler for the supported subset
├── docs/design.md           Detailed design notes
└── Makefile
```

## Design notes and limitations

- Instruction and data memory are **big-endian**, which differs from the little-endian convention of standard RISC-V. This keeps the hex image readable and is handled consistently by the assembler and the memories.
- Only the eight instructions listed above are implemented. Jumps, shifts, comparisons and other branch types are not decoded.
- Branches are resolved in ID, which shortens the taken-branch penalty to one cycle at the cost of a comparator and extra forwarding paths in the decode stage.
- Simulation prints a harmless Icarus warning about the instruction memory image being shorter than the 4096-byte memory. The remainder is zero filled on purpose.

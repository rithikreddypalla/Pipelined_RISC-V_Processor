# Design notes

This document describes how the pipelined processor is built and how each hazard is handled. The design started from a single-cycle datapath and was split into five stages.

## 1. Single-cycle baseline

The baseline executes one instruction per clock cycle. Reads are asynchronous and writes are synchronous, so an instruction completes fully inside one cycle. Its blocks are the PC, instruction memory, register file, control unit, immediate generator, ALU control, ALU and data memory, connected by multiplexers and two adders (`PC+4` and the branch target).

Most of this hardware sits idle while one part works, and the clock period is set by the whole datapath. Pipelining overlaps instructions so each unit is busy every cycle, which raises throughput towards one instruction per cycle at a much shorter clock period.

## 2. Pipeline stages

| Stage | Work done |
|---|---|
| IF | Fetch the 32-bit instruction at PC and compute `PC+4` |
| ID | Decode, read the register file, generate the immediate, resolve branches |
| EX | ALU operation with forwarded operands |
| MEM | `ld` reads and `sd` writes data memory |
| WB | Write the ALU result or loaded data to the register file |

Four pipeline registers (IF/ID, ID/EX, EX/MEM, MEM/WB) hold the data and control signals that travel with each instruction. Control signals such as `RegWrite`, `MemRead` and `MemtoReg` are carried along so each stage acts on the instruction it actually holds.

Structural hazards do not occur. Instruction and data memory are separate, and the register file has two read ports and one write port.

## 3. Building blocks

### Control and datapath

| Block | Notes |
|---|---|
| Control unit | Combinational decode of the 7-bit opcode into `Branch`, `MemRead`, `MemtoReg`, `ALUOp`, `MemWrite`, `ALUSrc`, `RegWrite` |
| ALU control | Combines `ALUOp` with `funct3` and `funct7[5]` into a 4-bit ALU select |
| ALU | 64-bit. Adder and subtractor are ripple-carry chains of full adders, AND and OR are bitwise. All results are computed in parallel and selected by a mux. Also produces a zero flag |
| Immediate generator | Sign-extends I-type (`addi`, `ld`), S-type (`sd`) and B-type (`beq`) immediates to 64 bits |
| Branch shifter | Barrel shifter that forms `imm << 1` for the branch target |
| Register file | 32 x 64 bit, write on the rising edge, asynchronous reads, `x0` reads as zero |
| Instruction memory | 4 KiB, combinational read of four consecutive bytes, big-endian |
| Data memory | 1 KiB, synchronous write and asynchronous read, big-endian |

Control truth table for the supported instruction classes:

| Instruction | Branch | MemRead | MemtoReg | ALUOp | MemWrite | ALUSrc | RegWrite |
|---|---|---|---|---|---|---|---|
| R-type | 0 | 0 | 0 | 10 | 0 | 0 | 1 |
| I-type | 0 | 0 | 0 | 00 | 0 | 1 | 1 |
| Load | 0 | 1 | 1 | 00 | 0 | 1 | 1 |
| Store | 0 | 0 | X | 00 | 1 | 1 | 0 |
| Branch | 1 | 0 | X | 01 | 0 | 0 | 0 |

### Blocks added for pipelining

- **Forwarding unit** routes results from later stages back to the ALU inputs.
- **Hazard detection unit** detects load-use hazards and stalls the front of the pipeline.
- **Pipeline registers** with write-enable on IF/ID and flush on IF/ID and ID/EX.
- **Branch comparator** in ID, together with its own forwarding and stall logic.

## 4. Data hazards

### Forwarding

The forwarding unit compares the source registers of the instruction in EX with the destination registers held in EX/MEM and MEM/WB.

| `forwardA` / `forwardB` | Source of the ALU operand |
|---|---|
| `10` | ALU result from EX/MEM |
| `01` | Write-back value from MEM/WB |
| `00` | Register file output, no hazard |

```verilog
// ForwardA (rs1). ForwardB uses the same logic with rs2
if (mem_regwrite && (mem_rd != 0) && (mem_rd == ex_rs1))
    forwardA = 2'b10;      // from EX/MEM
else if (wb_regwrite && (wb_rd != 0) && (wb_rd == ex_rs1))
    forwardA = 2'b01;      // from MEM/WB
else
    forwardA = 2'b00;      // no hazard
```

Checking EX/MEM first gives the correct priority when two older instructions write the same register, because the EX/MEM value is the more recent one (double data hazard):

```
addi x1, x0, 5   # in WB,  older value
addi x1, x1, 3   # in MEM, newer value
add  x3, x1, x2  # in EX,  must see the newer x1
```

Forwarding is never applied to `x0` and only when the producer has `RegWrite` set.

### Load-use stall

A load only has its data after the MEM stage, which is too late for an instruction that needs it at the start of EX, so one stall cycle is required even with forwarding.

```verilog
if (ex_memread &&
    ((ex_rd == id_rs1) || (ex_rd == id_rs2)) &&
    (ex_rd != 5'd0))
    stall = 1'b1;
```

On a stall the PC and IF/ID register hold their values, so the dependent instruction stays in ID, and the ID/EX register is flushed so a bubble enters EX. After the bubble the loaded value is forwarded from MEM/WB.

### Register file bypass

The register file writes on the clock edge, so an instruction in ID would read stale data for a register that is being written back in the same cycle. The read ports therefore bypass the write data when the addresses match:

```verilog
assign read_data1 = (RegWrite && write_register_addr != 5'd0 &&
                     write_register_addr == rs1) ? write_data : reg_file[rs1];
assign read_data2 = (RegWrite && write_register_addr != 5'd0 &&
                     write_register_addr == rs2) ? write_data : reg_file[rs2];
```

## 5. Control hazards

The pipeline predicts that branches are not taken and keeps fetching `PC+4`. The branch is resolved in the ID stage instead of EX, which cuts the penalty of a taken branch to a single flushed instruction.

### Early resolution in ID

```verilog
// operands are subtracted and compared against zero
wire id_eq = (id_branch_diff == 64'd0);
assign branch_taken_ID = id_Branch & ~branch_stall & id_eq;
// branch_target = PC + (imm << 1)
```

When the branch is taken, the PC is loaded with the target and the instruction that was just fetched behind the branch is flushed from IF/ID.

### Branch operand forwarding

Because the comparison happens in ID, the operands may still be in flight. They are forwarded from EX/MEM and MEM/WB before the comparison:

```verilog
rs1_value = (EX_MEM.RegWrite && EX_MEM.rd == rs1) ? EX_MEM.ALU_result :
            (MEM_WB.RegWrite && MEM_WB.rd == rs1) ? WB_data :
            register_file[rs1];
// rs2_value is formed the same way
```

### Branch dependency stalls

Two cases cannot be forwarded in time and stall the branch in ID:

```verilog
branch_dep_on_id_ex       = Branch && ID_EX.RegWrite &&
                            (ID_EX.rd == rs1 || ID_EX.rd == rs2);
branch_dep_on_ex_mem_load = Branch && EX_MEM.MemtoReg &&
                            (EX_MEM.rd == rs1 || EX_MEM.rd == rs2);
branch_stall = branch_dep_on_id_ex || branch_dep_on_ex_mem_load;
```

While stalled, the PC update is disabled, IF/ID holds, and the pipeline waits until the operands are available.

## 6. Verification

The testbench stops when the combinational instruction memory output becomes all zeros, which happens right after the trailing NOPs are fetched. Each run writes the register file with a cycle count, the data memory, and a VCD.

| Program | Hazards exercised | Cycles |
|---|---|---|
| `programs/default.s` | EX/MEM and MEM/WB forwarding, store and load, a taken branch | 20 |
| `programs/hazards.s` | Load-use stall, ALU-to-branch and load-to-branch dependencies, wrong-path flush | 21 |
| `programs/fibonacci.s` | Loop-carried dependencies, repeated branch forwarding, back-to-back branches | 55 |

### Fibonacci loop trace

The loop runs six iterations and exits when `i == n`.

| Iteration | i (x5) | a (x2) | b (x3) | temp (x4) |
|---|---|---|---|---|
| start | 0 | 0 | 1 | none |
| 1 | 1 | 1 | 1 | 1 |
| 2 | 2 | 1 | 2 | 2 |
| 3 | 3 | 2 | 3 | 3 |
| 4 | 4 | 3 | 5 | 5 |
| 5 | 5 | 5 | 8 | 8 |
| 6 | 6 | 8 | 13 | 13 |

Final state: `x1=6`, `x2=8`, `x3=13`, `x4=13`, `x5=6`, and `mem[0]=8` after `sd x2, 0(x0)`. The unconditional back-branch is always taken, so it costs one flushed fetch per iteration.

### Reading the waveform

Open `make wave` and look at these signals to see each mechanism at work: `forward_a` and `forward_b` for forwarding, `pc_write`, `if_id_write` and `id_ex_flush_hdu` for load-use stalls, and `branch_taken_ID` with `if_id_flush` for branch flushes.

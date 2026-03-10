`timescale 1ns/1ps
`include "processor_pipelined.v"

// =============================================================
//  Comprehensive 5-Stage Pipeline Debug Testbench
//  Prints every pipeline register's contents each cycle,
//  plus forwarding/stall/flush signals, ALU I/O, memory ops,
//  and the register file snapshot (non-zero only).
//
//  NOPs are "add x0, x0, x0" = 32'h0000_0033.
//  The program ends with 4 such NOPs to flush the pipeline.
//  The instruction memory is combinational and zero-initialised
//  beyond the program.  We watch instruction_IF (the raw async
//  output).  The moment it becomes 32'h0000_0000, NOP 4 has just
//  been fetched into IF this cycle -- we stop immediately.
// =============================================================

module pipe_tb_prints;

// ---- clock / reset ----------------------------------------
reg clk, reset;
always #5 clk = ~clk;

// ---- DUT ---------------------------------------------------
processor_pipelined dut(
    .clk(clk),
    .reset(reset)
);

// ---- instruction descriptions (matches instructions_exp.txt) --
reg [600:0] instr_desc [0:18];
initial begin
    instr_desc[0]  = "addi x2, x0, 5          # x2 = 5";
    instr_desc[1]  = "addi x3, x0, 10         # x3 = 10";
    instr_desc[2]  = "add x1, x2, x3          # x1 = x2 + x3 = 15";
    instr_desc[3]  = "sub x2, x2, x3          # x2 = x2 - x3 = -5";
    instr_desc[4]  = "and x4, x3, x3          # x4 = x3 & x3 = 10";
    instr_desc[5]  = "and x5, x3, x4          # x5 = x3 & x4 = 10";
    instr_desc[6]  = "or x6, x2, x4           # x6 = x2 | x4 = -5";
    instr_desc[7]  = "or x7, x2, x3           # x7 = x2 | x3 = -5";
    instr_desc[8]  = "sd x1, 0(x5)            # x1 is stored at memory address x5 + 0 (10 + 0 = 10)";
    instr_desc[9]  = "ld x10, 0(x5)           # x10 = memory[x5 + 0] = memory[10] = 15";
    instr_desc[10]  = "sd x6, 24(x5)           # x6 is stored at memory address x5 + 24 (10 + 24 = 34)";
    instr_desc[11]  = "ld x11, 24(x5)          # x11 = memory[x5 + 24] = memory[34] = -5";
    instr_desc[12]  = "beq x4, x5, 8           # if x4 == x5, branch to PC + 8 (so skip the next instruction)";
    instr_desc[13]  = "beq x0, x0, 0           # if x0 == x0, branch to PC + 0 (infinite loop)";
    instr_desc[14]  = "add x13, x1, x10        # x13 = x1 + x10 = 30";
    instr_desc[15]  = "add x0, x0, x0          # dummy instructions to clear pipeline";
    instr_desc[16]  = "add x0, x0, x0";
    instr_desc[17]  = "add x0, x0, x0";
    instr_desc[18]  = "add x0, x0, x0";
end

// ---- helper function: decode opcode to a short string -------
// (Verilog-2005 doesn't have string functions; we use $sformat)
function [79:0] opcode_name;
    input [6:0] op;
    begin
        case (op)
            7'b0110011: opcode_name = "R-type ";
            7'b0010011: opcode_name = "I-ALU  ";
            7'b0000011: opcode_name = "LOAD   ";
            7'b0100011: opcode_name = "STORE  ";
            7'b1100011: opcode_name = "BRANCH ";
            7'b0000000: opcode_name = "NOP    ";
            default:    opcode_name = "UNKNOWN";
        endcase
    end
endfunction

// ---- helper: get instruction description from PC value ------
function [600:0] get_desc;
    input [63:0] pc;
    input [31:0] instr;
    integer idx;
    begin
        if (instr == 32'h0)
            get_desc = "--- NOP / bubble ---";
        else begin
            idx = pc / 4;
            if (idx >= 0 && idx <= 18)
                get_desc = instr_desc[idx];
            else
                get_desc = "--- unknown ---";
        end
    end
endfunction

// ---- cycle counter / stop logic ----------------------------
integer cycle_count;
integer i;

// ---- initialise + reset -------------------------------------
initial begin
    clk         = 0;
    reset       = 1;
    cycle_count = 0;
    #1 reset    = 0;

    $display("\n");
    $display("################################################################");
    $display("#      5-STAGE PIPELINED RISC-V PROCESSOR  --  SIMULATION     #");
    $display("################################################################");
    $display("  Each cycle shows all 5 pipeline stage registers,");
    $display("  forwarding/stall/flush signals, ALU I/O, memory ops,");
    $display("  and the non-zero register file state.\n");

    // ---- Print CYCLE 0: state right after reset, before first posedge ----
    // At this point (time 1ns) PC=0, instruction memory has combinationally
    // resolved instruction[0] onto instruction_IF. No pipeline registers
    // have been loaded yet — this is the very first IF fetch.
    #1; // settle combinational logic (time 2ns, still before posedge at 5ns)
    $display("================================================================");
    $display("  CYCLE 0  |  Time %0t ns  (after reset, before first posedge)", $time);
    $display("================================================================");
    $display("\n[IF]  PC = 0x%h (%0d)", dut.pc_current, dut.pc_current);
    $display("      Instruction fetched : 0x%h  (%s)",
             dut.instruction_IF, opcode_name(dut.instruction_IF[6:0]));
    $display("      PC+4               : 0x%h", dut.pc_plus4);
    $display("      (All pipeline registers empty — first fetch in progress)");
    $display("");
end

// ---- main per-cycle display block ---------------------------
always @(posedge clk) begin
    if (!reset) begin
        cycle_count = cycle_count + 1;
        #1; // let combinational signals settle

        $display("================================================================");
        $display("  CYCLE %0d  |  Time %0t ns", cycle_count, $time);
        $display("================================================================");

        // ------------------------------------------------
        // STAGE 1 – IF  (what is being fetched this cycle)
        // ------------------------------------------------
        $display("\n[IF]  PC = 0x%h (%0d)", dut.pc_current, dut.pc_current);
        $display("      Instruction fetched : 0x%h  (%s)",
                 dut.instruction_IF, opcode_name(dut.instruction_IF[6:0]));
        $display("      PC+4               : 0x%h", dut.pc_plus4);
        $display("      pc_write (HDU)     : %b   [0=PC frozen/stall, 1=normal]",
                 dut.pc_write);
        $display("      predict_taken_IF   : %b   [1=predictor says taken]",
                 dut.predict_taken_IF);
        $display("      id_mispredict      : %b   [1=misprediction, flush IF/ID]",
                 dut.id_mispredict);

        // ------------------------------------------------
        // IF/ID register
        // ------------------------------------------------
        $display("\n  ---- IF/ID register ----");
        $display("      PC                : 0x%h", dut.if_id_pc);
        $display("      Instruction       : 0x%h  (%s)  [%s]",
                 dut.if_id_instruction,
                 opcode_name(dut.if_id_instruction[6:0]),
                 get_desc(dut.if_id_pc, dut.if_id_instruction));
        $display("      if_id_write (HDU) : %b   [0=IF/ID frozen/stall]",
                 dut.if_id_write);
        $display("      predicted_taken   : %b   [prediction when this instr was in IF]",
                 dut.if_id_predicted_taken);
        $display("      if_id_flush       : %b   [1=flushed due to misprediction]",
                 dut.if_id_flush_ctrl);
        $display("      branch_stall      : %b   [1=branch in ID waiting for dependency]",
             dut.branch_stall);

        // ------------------------------------------------
        // STAGE 2 – ID
        // ------------------------------------------------
        $display("\n[ID]  Decoding IF/ID instruction:");
        $display("      opcode=%b  rs1=x%0d  rs2=x%0d  rd=x%0d",
                 dut.id_opcode, dut.id_rs1, dut.id_rs2, dut.id_rd);
        $display("      Imm (sign-ext)    : 0x%h (%0d)", dut.id_imm, $signed(dut.id_imm));
        $display("      rs1_data          : 0x%h (%0d)", dut.id_rs1_data, $signed(dut.id_rs1_data));
        $display("      rs2_data          : 0x%h (%0d)", dut.id_rs2_data, $signed(dut.id_rs2_data));
        $display("      Control (raw)     : Branch=%b MemRead=%b MemtoReg=%b MemWrite=%b",
                 dut.id_Branch, dut.id_MemRead, dut.id_MemtoReg, dut.id_MemWrite);
        $display("                          ALUSrc=%b RegWrite=%b ALUOp=%b",
                 dut.id_ALUSrc, dut.id_RegWrite, dut.id_ALUOp);
        $display("      Control (gated)   : Branch=%b MemRead=%b MemtoReg=%b MemWrite=%b",
                 dut.id_Branch_g, dut.id_MemRead_g, dut.id_MemtoReg_g, dut.id_MemWrite_g);
        $display("                          ALUSrc=%b RegWrite=%b ALUOp=%b",
                 dut.id_ALUSrc_g, dut.id_RegWrite_g, dut.id_ALUOp_g);

        // ------------------------------------------------
        // HDU / Stall signals
        // ------------------------------------------------
        $display("\n  ---- Hazard Detection Unit ----");
        $display("      id_ex_MemRead     : %b", dut.id_ex_MemRead_out);
        $display("      id_ex_rd          : x%0d", dut.id_ex_rd_out);
        $display("      if_id_rs1         : x%0d", dut.id_rs1);
        $display("      if_id_rs2         : x%0d", dut.id_rs2);
        $display("      >> pc_write=%b  if_id_write=%b  id_ex_flush_hdu=%b",
                 dut.pc_write, dut.if_id_write, dut.id_ex_flush_hdu);
        if (!dut.pc_write)
            $display("      *** LOAD-USE STALL detected: NOP bubble inserted ***");

        // ------------------------------------------------
        // ID/EX register
        // ------------------------------------------------
        $display("\n  ---- ID/EX register ----");
        $display("      PC                : 0x%h", dut.id_ex_pc);
        $display("      rs1=x%0d  rs2=x%0d  rd=x%0d  funct3=%b  funct7b=%b",
                 dut.id_ex_rs1, dut.id_ex_rs2, dut.id_ex_rd_out,
                 dut.id_ex_funct3, dut.id_ex_funct7b);
        $display("      rs1_data          : 0x%h (%0d)", dut.id_ex_rs1_data, $signed(dut.id_ex_rs1_data));
        $display("      rs2_data          : 0x%h (%0d)", dut.id_ex_rs2_data, $signed(dut.id_ex_rs2_data));
        $display("      Imm               : 0x%h (%0d)", dut.id_ex_imm, $signed(dut.id_ex_imm));
        $display("      Control           : Branch=%b MemRead=%b MemtoReg=%b MemWrite=%b ALUSrc=%b RegWrite=%b ALUOp=%b",
                 dut.id_ex_Branch, dut.id_ex_MemRead_out, dut.id_ex_MemtoReg,
                 dut.id_ex_MemWrite, dut.id_ex_ALUSrc, dut.id_ex_RegWrite, dut.id_ex_ALUOp);
        $display("      id_ex_flush       : %b  (hdu=%b | branch_stall=%b | mispredict=%b)",
             dut.id_ex_flush, dut.id_ex_flush_hdu, dut.branch_stall, dut.id_mispredict);

        // ------------------------------------------------
        // STAGE 3 – EX
        // ------------------------------------------------
        $display("\n[EX]  ALU execution:");
        $display("      forward_a=%b  forward_b=%b",
                 dut.forward_a, dut.forward_b);
        if (dut.forward_a == 2'b00) $display("        forwardA: using ID/EX rs1_data (no hazard)");
        if (dut.forward_a == 2'b01) $display("        forwardA: MEM hazard -> using WB writeback value");
        if (dut.forward_a == 2'b10) $display("        forwardA: EX  hazard -> using EX/MEM ALU result");
        if (dut.forward_b == 2'b00) $display("        forwardB: using ID/EX rs2_data (no hazard)");
        if (dut.forward_b == 2'b01) $display("        forwardB: MEM hazard -> using WB writeback value");
        if (dut.forward_b == 2'b10) $display("        forwardB: EX  hazard -> using EX/MEM ALU result");
        $display("      ALU input A       : 0x%h (%0d)", dut.alu_input_a, $signed(dut.alu_input_a));
        $display("      ALU input B (pre) : 0x%h (%0d) [before ALUSrc mux]",
                 dut.alu_input_b_reg, $signed(dut.alu_input_b_reg));
        $display("      ALU input B (fin) : 0x%h (%0d) [after ALUSrc mux, ALUSrc=%b]",
                 dut.alu_input_b, $signed(dut.alu_input_b), dut.id_ex_ALUSrc);
        $display("      ALU opcode        : %b", dut.alu_opcode);
        $display("      ALU result        : 0x%h (%0d)", dut.ex_alu_result, $signed(dut.ex_alu_result));
        $display("      zero_flag         : %b", dut.ex_zero_flag);
        $display("      Branch target(ID) : 0x%h", dut.branch_target_ID);
        $display("      branch resolves   : %b  actual_taken=%b  predicted=%b",
                 dut.id_branch_resolves, dut.id_actual_taken, dut.if_id_predicted_taken);
        if (dut.id_mispredict)
            $display("      *** MISPREDICTION: flushing IF/ID, redirecting to 0x%h ***",
                     dut.id_correct_pc);
        else if (dut.id_branch_resolves)
            $display("      (prediction correct -- no penalty)");

        // ------------------------------------------------
        // EX/MEM register
        // ------------------------------------------------
        $display("\n  ---- EX/MEM register ----");
        $display("      ALU result        : 0x%h (%0d)", dut.ex_mem_alu_result, $signed(dut.ex_mem_alu_result));
        $display("      rs2_data (store)  : 0x%h (%0d)", dut.ex_mem_rs2_data, $signed(dut.ex_mem_rs2_data));
        $display("      rd                : x%0d", dut.ex_mem_rd);
        $display("      Control           : MemRead=%b MemtoReg=%b MemWrite=%b RegWrite=%b",
             dut.ex_mem_MemRead, dut.ex_mem_MemtoReg,
                 dut.ex_mem_MemWrite, dut.ex_mem_RegWrite);

        // ------------------------------------------------
        // STAGE 4 – MEM
        // ------------------------------------------------
        $display("\n[MEM] Data memory access:");
        $display("      MemRead=%b  MemWrite=%b",
                 dut.ex_mem_MemRead, dut.ex_mem_MemWrite);
        $display("      Address (10-bit)  : 0x%h (%0d)",
                 dut.ex_mem_alu_result[9:0], dut.ex_mem_alu_result[9:0]);
        if (dut.ex_mem_MemWrite) begin
            $display("      ** WRITE: mem[0x%h] <- 0x%h (%0d)",
                     dut.ex_mem_alu_result[9:0],
                     dut.ex_mem_rs2_data, $signed(dut.ex_mem_rs2_data));
        end
        if (dut.ex_mem_MemRead) begin
            $display("      ** READ : mem[0x%h] -> 0x%h (%0d)",
                     dut.ex_mem_alu_result[9:0],
                     dut.mem_read_data, $signed(dut.mem_read_data));
        end
        if (!dut.ex_mem_MemRead && !dut.ex_mem_MemWrite)
            $display("      (no memory access this cycle)");

        // ------------------------------------------------
        // MEM/WB register
        // ------------------------------------------------
        $display("\n  ---- MEM/WB register ----");
        $display("      ALU result        : 0x%h (%0d)", dut.mem_wb_alu_result, $signed(dut.mem_wb_alu_result));
        $display("      mem_read_data     : 0x%h (%0d)", dut.mem_wb_mem_data, $signed(dut.mem_wb_mem_data));
        $display("      rd                : x%0d", dut.mem_wb_rd);
        $display("      Control           : MemtoReg=%b  RegWrite=%b",
                 dut.mem_wb_MemtoReg, dut.mem_wb_RegWrite);

        // ------------------------------------------------
        // STAGE 5 – WB
        // ------------------------------------------------
        $display("\n[WB]  Write-back:");
        $display("      RegWrite          : %b", dut.mem_wb_RegWrite);
        $display("      Write register    : x%0d", dut.mem_wb_rd);
        $display("      Write data        : 0x%h (%0d)  [MemtoReg=%b]",
                 dut.wb_write_data, $signed(dut.wb_write_data), dut.mem_wb_MemtoReg);

        // ------------------------------------------------
        // Register file snapshot (non-zero only)
        // ------------------------------------------------
        $display("\n  ---- Register File (non-zero after this cycle) ----");
        begin : rf_block
            integer any_nz;
            any_nz = 0;
            for (i = 1; i < 32; i = i + 1) begin
                if (dut.register_file.reg_file[i] !== 64'h0) begin
                    $display("      x%02d = 0x%016h  (%0d)",
                             i, dut.register_file.reg_file[i],
                             $signed(dut.register_file.reg_file[i]));
                    any_nz = 1;
                end
            end
            if (!any_nz)
                $display("      (all registers zero)");
        end

        $display("");

    end // if (!reset)
end // always @(posedge clk)

// ---- Stop trigger (checked at negedge, after combinational settle) ----
// instruction_IF is the async imem output.  After NOP 4 is fetched,
// the PC advances and instruction_IF becomes 32'h0000_0000 (past end
// of program).  At negedge that cycle, the posedge always block has
// already printed the full cycle -- now safe to finish.
// Guard pc_current != 0 to avoid false trigger on branch-flush cycles.
always @(negedge clk) begin
    if (!reset
        && dut.instruction_IF === 32'h00000000
        && dut.pc_current !== 64'h0) begin
        $display("\n################################################################");
        $display("#  Simulation complete after %0d cycles  #", cycle_count);
        $display("################################################################\n");
        $finish;
    end
end

endmodule

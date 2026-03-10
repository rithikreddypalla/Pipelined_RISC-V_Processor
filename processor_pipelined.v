`include "pc.v"
`include "if_id_stage_register_we.v"
`include "id_ex_stage_register.v"
`include "ex_mem_stage_register.v"
`include "mem_wb_stage_register.v"
`include "mux.v"
`include "instruction_mem.v"
`include "register.v"
`include "control.v"
`include "immediate_gen.v"
`include "data_memory.v"
`include "forwarding_unit.v"
`include "hazard_detection_unit.v"
`include "branch_predictor.v"
`include "alu/adder.v"
`include "alu/subtractor.v"
`include "alu/full_adder.v"
`include "alu/alu.v"
`include "alu/alu_control.v"
`include "alu/barrel_sll.v"
`include "alu/and.v"
`include "alu/or.v"

module processor_pipelined(
    input wire clk,
    input wire reset
);

// ============================================================
// ==================== IF STAGE ==============================
// ============================================================

wire [63:0] pc_current;         // current PC value
wire [63:0] pc_plus4;           // PC + 4
wire [63:0] branch_target_ID;   // branch target computed in ID stage
wire        pc_write;           // global PC write enable (0 = stall)

// Branch predictor wires (defined in ID stage below)
wire        predict_taken_IF;   // prediction for current IF instruction
wire        id_mispredict;      // misprediction detected in ID
wire [63:0] id_correct_pc;      // correct PC on misprediction

// Instruction memory (combinational read)
wire [31:0] instruction_IF;
instruction_mem instruction_memory(
    .clk(clk),
    .address(pc_current),
    .instr(instruction_IF)
);

// Compute B-type branch target in IF from raw instruction bits
// offset = sign-extended {imm[12|10:5|4:1|11], 1'b0}
wire [63:0] branch_offset_IF = {{52{instruction_IF[31]}},
                                 instruction_IF[7],
                                 instruction_IF[30:25],
                                 instruction_IF[11:8],
                                 1'b0};
wire [63:0] predicted_target_IF;
adder if_branch_adder(
    .a(pc_current),
    .b(branch_offset_IF),
    .cin(1'b0),
    .sum(predicted_target_IF),
    .cout(),
    .overflow()
);

// Branch predictor instance
branch_predictor bp(
    .clk(clk),
    .reset(reset),
    .opcode_IF(instruction_IF[6:0]),
    .predict_taken(predict_taken_IF),
    .update_en(id_branch_resolves),    // from ID stage
    .actual_taken(id_actual_taken)      // from ID stage
);

// PC mux chain: prediction -> misprediction override -> stall gate
wire [63:0] pc_predicted;
muxlayer64 pc_predict_mux(
    .select(predict_taken_IF),
    .in0(pc_plus4),
    .in1(predicted_target_IF),
    .out(pc_predicted)
);

wire [63:0] pc_next;
muxlayer64 pc_mispredict_mux(
    .select(id_mispredict),
    .in0(pc_predicted),
    .in1(id_correct_pc),
    .out(pc_next)
);

wire [63:0] pc_in_gated;
muxlayer64 pc_stall_mux(
    .select(pc_write),
    .in0(pc_current),   // pc_write=0 -> freeze
    .in1(pc_next),      // pc_write=1 -> advance
    .out(pc_in_gated)
);

program_counter pc_inst(
    .clk(clk),
    .rst(reset),
    .pc_in(pc_in_gated),
    .pc_out(pc_current)
);

adder pc_adder(
    .a(pc_current),
    .b(64'd4),
    .cin(1'b0),
    .sum(pc_plus4),
    .cout(),
    .overflow()
);

// ============================================================
// ============== IF/ID Pipeline Register =====================
// ============================================================

wire        if_id_write;                        // 0 = freeze (load-use stall)
wire        if_id_flush_ctrl;                   // 1 = flush (misprediction)
assign      if_id_flush_ctrl = id_mispredict;

wire [63:0] if_id_pc;
wire [63:0] if_id_pc_plus4;
wire [31:0] if_id_instruction;
wire        if_id_predicted_taken;

IF_ID_stage_register_we if_id_reg(
    .clk(clk),
    .flush(if_id_flush_ctrl),
    .write_enable(if_id_write),
    .pc_in(pc_current),
    .pc_plus4_in(pc_plus4),
    .instruction_in(instruction_IF),
    .predicted_taken_in(predict_taken_IF),
    .pc_out(if_id_pc),
    .pc_plus4_out(if_id_pc_plus4),
    .instruction_out(if_id_instruction),
    .predicted_taken_out(if_id_predicted_taken)
);

// ============================================================
// =================== ID STAGE ==============================
// ============================================================

wire [6:0]  id_opcode  = if_id_instruction[6:0];
wire [4:0]  id_rd      = if_id_instruction[11:7];
wire [2:0]  id_funct3  = if_id_instruction[14:12];
wire [4:0]  id_rs1     = if_id_instruction[19:15];
wire [4:0]  id_rs2     = if_id_instruction[24:20];
wire        id_funct7b = if_id_instruction[30];

wire id_Branch, id_MemRead, id_MemtoReg, id_MemWrite, id_ALUSrc, id_RegWrite;
wire [1:0] id_ALUOp;

control control_unit(
    .opcode(id_opcode),
    .Branch(id_Branch),
    .MemRead(id_MemRead),
    .MemtoReg(id_MemtoReg),
    .MemWrite(id_MemWrite),
    .ALUSrc(id_ALUSrc),
    .RegWrite(id_RegWrite),
    .ALUOp(id_ALUOp)
);

// Forward-declared wires needed by the hazard detection unit
wire        id_ex_MemRead_out;
wire [4:0]  id_ex_rd_out;
wire        id_ex_RegWrite;

wire        ex_mem_RegWrite;
wire [4:0]  ex_mem_rd;
wire [63:0] ex_mem_alu_result;
wire        ex_mem_MemtoReg;

wire        mem_wb_RegWrite;
wire [4:0]  mem_wb_rd;
wire [63:0] wb_write_data;

wire        id_ex_flush_hdu;   // load-use stall: NOP bubble into ID/EX
wire        pc_write_hdu;
wire        if_id_write_hdu;

hazard_detection_unit hdu(
    .id_ex_MemRead(id_ex_MemRead_out),
    .id_ex_rd(id_ex_rd_out),
    .if_id_rs1(id_rs1),
    .if_id_rs2(id_rs2),
    .pc_write(pc_write_hdu),
    .if_id_write(if_id_write_hdu),
    .id_ex_flush(id_ex_flush_hdu)
);

wire branch_dep_on_id_ex;
wire branch_dep_on_ex_mem_load;
wire branch_stall;

assign branch_dep_on_id_ex = id_Branch & id_ex_RegWrite & (id_ex_rd_out != 5'd0) &
                             ((id_ex_rd_out == id_rs1) | (id_ex_rd_out == id_rs2));

assign branch_dep_on_ex_mem_load = id_Branch & ex_mem_MemtoReg & (ex_mem_rd != 5'd0) &
                                   ((ex_mem_rd == id_rs1) | (ex_mem_rd == id_rs2));

assign branch_stall = branch_dep_on_id_ex | branch_dep_on_ex_mem_load;

assign pc_write = pc_write_hdu & ~branch_stall;
assign if_id_write = if_id_write_hdu & ~branch_stall;

// Gate all control signals to 0 (NOP) when HDU inserts a bubble
wire        id_Branch_g   = id_Branch   & ~id_ex_flush_hdu;
wire        id_MemRead_g  = id_MemRead  & ~id_ex_flush_hdu;
wire        id_MemtoReg_g = id_MemtoReg & ~id_ex_flush_hdu;
wire        id_MemWrite_g = id_MemWrite & ~id_ex_flush_hdu;
wire        id_ALUSrc_g   = id_ALUSrc   & ~id_ex_flush_hdu;
wire        id_RegWrite_g = id_RegWrite & ~id_ex_flush_hdu;
wire [1:0]  id_ALUOp_g    = id_ALUOp   & {2{~id_ex_flush_hdu}};

register register_file(
    .RegWrite(mem_wb_RegWrite),
    .clk(clk),
    .read_register1(id_rs1),
    .read_register2(id_rs2),
    .write_register(mem_wb_rd),
    .write_data(wb_write_data),
    .read_data1(id_rs1_data),
    .read_data2(id_rs2_data)
);

wire [63:0] id_rs1_data, id_rs2_data;

wire [63:0] id_imm;
immediate_gen imm_gen(
    .instr(if_id_instruction),
    .imm(id_imm)
);

wire [63:0] id_imm_shifted;
barrel_sll id_branch_shifter(
    .in(id_imm),
    .shift_amount(64'd1),
    .out(id_imm_shifted),
    .carry(),
    .overflow(),
    .zero()
);

adder id_branch_adder(
    .a(if_id_pc),
    .b(id_imm_shifted),
    .cin(1'b0),
    .sum(branch_target_ID),
    .cout(),
    .overflow()
);

wire [63:0] id_cmp_rs1;
wire [63:0] id_cmp_rs2;

assign id_cmp_rs1 = (ex_mem_RegWrite && ~ex_mem_MemtoReg && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_rs1)) ? ex_mem_alu_result :
                    (mem_wb_RegWrite && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_rs1)) ? wb_write_data :
                    id_rs1_data;

assign id_cmp_rs2 = (ex_mem_RegWrite && ~ex_mem_MemtoReg && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_rs2)) ? ex_mem_alu_result :
                    (mem_wb_RegWrite && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_rs2)) ? wb_write_data :
                    id_rs2_data;

wire [63:0] id_branch_diff;
subtractor id_branch_subtractor(
    .a(id_cmp_rs1),
    .b(id_cmp_rs2),
    .diff(id_branch_diff),
    .cout(),
    .overflow()
);

wire id_eq = (id_branch_diff == 64'd0);

// Branch prediction resolution
wire id_branch_resolves = id_Branch & ~branch_stall;
wire id_actual_taken    = id_branch_resolves & id_eq;

// Misprediction: prediction doesn't match actual outcome
assign id_mispredict = id_branch_resolves &
                       (id_actual_taken != if_id_predicted_taken);

// Correct PC on misprediction:
//   actually taken     -> branch_target_ID
//   actually not-taken -> if_id_pc_plus4 (fall through)
muxlayer64 mispredict_target_mux(
    .select(id_actual_taken),
    .in0(if_id_pc_plus4),
    .in1(branch_target_ID),
    .out(id_correct_pc)
);

// ============================================================
// ============= ID/EX Pipeline Register ======================
// ============================================================

// Flush ID/EX on load-use stall OR branch stall OR misprediction
wire id_ex_flush = id_ex_flush_hdu | branch_stall | id_mispredict;

wire [63:0] id_ex_pc;
wire [63:0] id_ex_rs1_data, id_ex_rs2_data;
wire [63:0] id_ex_imm;
wire [4:0]  id_ex_rs1, id_ex_rs2;
wire [2:0]  id_ex_funct3;
wire        id_ex_funct7b;
wire        id_ex_Branch, id_ex_MemtoReg, id_ex_MemWrite, id_ex_ALUSrc;
wire [1:0]  id_ex_ALUOp;

ID_EX_stage_register id_ex_reg(
    .clk(clk),
    .flush(id_ex_flush),

    .pc_in(if_id_pc),
    .rs1_data_in(id_rs1_data),
    .rs2_data_in(id_rs2_data),
    .imm_in(id_imm),
    .rs1_addr_in(id_rs1),
    .rs2_addr_in(id_rs2),
    .rd_addr_in(id_rd),
    .funct3_in(id_funct3),
    .funct7_bit_in(id_funct7b),

    .Branch_in(id_Branch_g),
    .MemRead_in(id_MemRead_g),
    .MemtoReg_in(id_MemtoReg_g),
    .MemWrite_in(id_MemWrite_g),
    .ALUSrc_in(id_ALUSrc_g),
    .RegWrite_in(id_RegWrite_g),
    .ALUOp_in(id_ALUOp_g),

    .pc_out(id_ex_pc),
    .rs1_data_out(id_ex_rs1_data),
    .rs2_data_out(id_ex_rs2_data),
    .imm_out(id_ex_imm),
    .rs1_addr_out(id_ex_rs1),
    .rs2_addr_out(id_ex_rs2),
    .rd_addr_out(id_ex_rd_out),
    .funct3_out(id_ex_funct3),
    .funct7_bit_out(id_ex_funct7b),

    .Branch_out(id_ex_Branch),
    .MemRead_out(id_ex_MemRead_out),
    .MemtoReg_out(id_ex_MemtoReg),
    .MemWrite_out(id_ex_MemWrite),
    .ALUSrc_out(id_ex_ALUSrc),
    .RegWrite_out(id_ex_RegWrite),
    .ALUOp_out(id_ex_ALUOp)
);

// ============================================================
// =================== EX STAGE ==============================
// ============================================================

wire [1:0] forward_a, forward_b;

forwarding_unit fwd_unit(
    .ex_mem_regwrite(ex_mem_RegWrite),
    .ex_mem_rd(ex_mem_rd),
    .mem_wb_regwrite(mem_wb_RegWrite),
    .mem_wb_rd(mem_wb_rd),
    .id_ex_rs1(id_ex_rs1),
    .id_ex_rs2(id_ex_rs2),
    .forward_a(forward_a),
    .forward_b(forward_b)
);

// 3-way forwarding mux for ALU input A (rs1)
// 2'b00 = register file value
// 2'b01 = WB stage writeback  (MEM hazard)
// 2'b10 = EX/MEM ALU result   (EX hazard)
wire [63:0] alu_input_a;
mux3layer64 fwd_mux_a(
    .select(forward_a),
    .in0(id_ex_rs1_data),
    .in1(wb_write_data),
    .in2(ex_mem_alu_result),
    .out(alu_input_a)
);

// 3-way forwarding mux for ALU input B (rs2), before ALUSrc mux
wire [63:0] alu_input_b_reg;
mux3layer64 fwd_mux_b(
    .select(forward_b),
    .in0(id_ex_rs2_data),
    .in1(wb_write_data),
    .in2(ex_mem_alu_result),
    .out(alu_input_b_reg)
);

// ALUSrc mux: forwarded rs2 or sign-extended immediate
wire [63:0] alu_input_b;
muxlayer64 alu_src_mux(
    .select(id_ex_ALUSrc),
    .in0(alu_input_b_reg),
    .in1(id_ex_imm),
    .out(alu_input_b)
);

wire [63:0] ex_alu_result;
wire        ex_zero_flag;
wire [3:0]  alu_opcode;

alu_control alu_ctrl(
    .ALUOp(id_ex_ALUOp),
    .funct3(id_ex_funct3),
    .funct7_bit(id_ex_funct7b),
    .ALUControl(alu_opcode)
);

alu alu_unit(
    .a(alu_input_a),
    .b(alu_input_b),
    .opcode(alu_opcode),
    .result(ex_alu_result),
    .zero_flag(ex_zero_flag)
);

// ============================================================
// ============= EX/MEM Pipeline Register =====================
// ============================================================

wire [63:0] ex_mem_rs2_data;
wire        ex_mem_MemRead, ex_mem_MemWrite;

EX_MEM_stage_register ex_mem_reg(
    .clk(clk),

    .alu_result_in(ex_alu_result),
    .rs2_data_in(alu_input_b_reg),   // forwarded rs2 for store instructions
    .rd_addr_in(id_ex_rd_out),

    .MemRead_in(id_ex_MemRead_out),
    .MemtoReg_in(id_ex_MemtoReg),
    .MemWrite_in(id_ex_MemWrite),
    .RegWrite_in(id_ex_RegWrite),

    .alu_result_out(ex_mem_alu_result),
    .rs2_data_out(ex_mem_rs2_data),
    .rd_addr_out(ex_mem_rd),

    .MemRead_out(ex_mem_MemRead),
    .MemtoReg_out(ex_mem_MemtoReg),
    .MemWrite_out(ex_mem_MemWrite),
    .RegWrite_out(ex_mem_RegWrite)
);

// ============================================================
// =================== MEM STAGE ==============================
// ============================================================

wire [63:0] mem_read_data;

data_memory data_mem(
    .clk(clk),
    .reset(reset),
    .MemRead(ex_mem_MemRead),
    .MemWrite(ex_mem_MemWrite),
    .address(ex_mem_alu_result[9:0]),
    .write_data(ex_mem_rs2_data),
    .read_data(mem_read_data)
);

// ============================================================
// ============= MEM/WB Pipeline Register =====================
// ============================================================

wire [63:0] mem_wb_alu_result;
wire [63:0] mem_wb_mem_data;
wire        mem_wb_MemtoReg;

MEM_WB_stage_register mem_wb_reg(
    .clk(clk),

    .mem_read_data_in(mem_read_data),
    .alu_result_in(ex_mem_alu_result),
    .rd_addr_in(ex_mem_rd),

    .MemtoReg_in(ex_mem_MemtoReg),
    .RegWrite_in(ex_mem_RegWrite),

    .mem_read_data_out(mem_wb_mem_data),
    .alu_result_out(mem_wb_alu_result),
    .rd_addr_out(mem_wb_rd),

    .MemtoReg_out(mem_wb_MemtoReg),
    .RegWrite_out(mem_wb_RegWrite)
);

// ============================================================
// =================== WB STAGE ==============================
// ============================================================

// WB mux: ALU result (R-type/I-type) or memory data (load)
// wb_write_data feeds BOTH the register file AND the forwarding paths
muxlayer64 wb_mux(
    .select(mem_wb_MemtoReg),
    .in0(mem_wb_alu_result),
    .in1(mem_wb_mem_data),
    .out(wb_write_data)
);

endmodule
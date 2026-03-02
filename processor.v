`include "alu/alu.v"
`include "alu/alu_control.v"
`include "register.v"
`include "instruction_mem.v"
`include "control.v"
`include "data_memory.v"
`include "pc.v"
`include "mux.v"
`include "alu/barrel_sll.v"
`include "immediate_gen.v"
`include "alu/full_adder.v"
`include "alu/adder.v"
`include "alu/subtractor.v"
`include "alu/and.v"
`include "alu/or.v"

module processor(
    input wire clk,
    input wire reset
);

wire [63:0] pc_input;
wire [63:0] pc_current;
wire Branch, MemRead, MemtoReg, MemWrite, ALUSrc, RegWrite;
wire [1:0] ALUOp;
wire zero_flag;

program_counter pc_inst(
    .clk(clk),
    .rst(reset),
    .pc_in(pc_input),
    .pc_out(pc_current)
);

wire [63:0] mux_pc_input0;
wire [63:0] mux_pc_input1;

adder pc_adder_normal(
    .a(pc_current),
    .b(64'd4), //increment by 4 to get the next instruction address
    .cin(1'b0),
    .sum(mux_pc_input0), //next instruction address
    .cout(),
    .overflow()
);

wire pc_select;
and(pc_select, zero_flag, Branch);

muxlayer64 pc_mux(
    .select(pc_select),
    .in0(mux_pc_input0), //next instruction address(current PC + 4)
    .in1(mux_pc_input1), //branch target address(current PC + (immediate << 1))
    .out(pc_input)
);

wire [31:0] instruction; //instruction memory output wire

instruction_mem instruction_memory(
    .clk(clk),
    .address(pc_current),
    .instr(instruction) 
);

control control_unit(
    .opcode(instruction[6:0]), //extracted opcode from instruction
    .Branch(Branch),
    .MemRead(MemRead),
    .MemtoReg(MemtoReg),
    .MemWrite(MemWrite),
    .ALUSrc(ALUSrc),
    .RegWrite(RegWrite),
    .ALUOp(ALUOp)
);

wire [63:0] register_write_data; //register write data input wire
wire [63:0] register_read_data1; //register read output 1
wire [63:0] register_read_data2; //register read output 2

register register_file(
    .RegWrite(RegWrite),
    .clk(clk),
    .read_register1(instruction[19:15]), //read register 1 address from instruction
    .read_register2(instruction[24:20]), //read register 2 address from instruction
    .write_register(instruction[11:7]),  //write register address from instruction
    .write_data(register_write_data),
    .read_data1(register_read_data1),
    .read_data2(register_read_data2)
);

wire [63:0] immediate; //immediate generator output

immediate_gen immediate_generator(
    .instr(instruction),
    .imm(immediate) //connected to ALU input for immediate instructions
);

wire [63:0] sll_output; //connected to adder input for branch instructions

barrel_sll shifter(
    .in(immediate), //sign extended immediate
    .shift_amount(64'd1), //shift by 1 for branch target address calculation
    .out(sll_output), //connected to pc_adder_branch input for branch type instructions
    .carry(),
    .overflow(),
    .zero()
);

adder pc_adder_branch(
    .a(pc_current),
    .b(sll_output), //output from barrel sll
    .cin(1'b0),
    .sum(mux_pc_input1),
    .cout(),
    .overflow()
);

wire [63:0] alu_input_b; //connected to ALU input based on ALUSrc

muxlayer64 alu_input_mux(
    .select(ALUSrc),
    .in0(register_read_data2), //connected to register file output
    .in1(immediate), //connected to immediate generator output
    .out(alu_input_b) //connected to ALU input
);

wire [63:0] alu_result; //ALU output result
wire [3:0] alu_opcode; //ALU control unit output

alu_control alu_control_unit(
    .ALUOp(ALUOp), //controls the type of ALU operation based on instruction type
    .funct3(instruction[14:12]), //funct3 field from instruction
    .funct7_bit(instruction[30]), //bit 30 of instruction (funct7[5])
    .ALUControl(alu_opcode)
);

alu alu_unit(
    .a(register_read_data1), //connected to register file output
    .b(alu_input_b), //connected to ALU input mux output
    .opcode(alu_opcode), //connected to control unit output
    .result(alu_result),
    .zero_flag(zero_flag) //connected to control unit for branch decisions
);

wire [63:0] data_memory_read_data;

data_memory data_mem(
    .clk(clk),
    .reset(reset),
    .MemRead(MemRead), //control signal for load instructions
    .MemWrite(MemWrite), //control signal for store instructions
    .address(alu_result[9:0]),   // truncate to 10-bit address bus (1024 byte space)
    .write_data(register_read_data2), //connected to register file output for store instructions
    .read_data(data_memory_read_data) //connected to register file write data input for load instructions
);

muxlayer64 write_data_mux(
    .select(MemtoReg), //controll for load instructions
    .in0(alu_result),
    .in1(data_memory_read_data), //data memory output
    .out(register_write_data) //connected to register file write data input
);

endmodule
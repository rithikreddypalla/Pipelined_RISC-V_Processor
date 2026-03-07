`include "pc.v"
`include "if_id_stage_register_we.v"
`include "id_ex_stage_register.v"
`include "ex_mem_stage_register.v"
`include "mem_wb_stage_register.v"
`include "mux.v"
`include "instruction_mem.v"
`include "alu/adder.v"

module processor_pipelined(
    input wire clk,
    input wire reset
);


wire next_pc,branch_target;
wire pc_mux_output;
wire pc_output;
wire [31:0] instruction;

muxlayer64 pc_mux(
    .select(), //to be connected
    .in0(next_pc), //current PC + 4
    .in1(branch_target), //branch target address
    .out(pc_mux_output)
);

program_counter pc_inst(
    .clk(clk),
    .rst(reset),
    .pc_in(pc_mux_output),
    .pc_out(pc_output)
);

adder pc_adder(
    .a(pc_output),
    .b(64'd4),
    .cin(1'b0),
    .sum(next_pc),
    .cout(),
    .overflow()
);

adder branch_target_calculator(
    .a(pc_output),
    .b(),//to be connected
    .cin(1'b0),
    .sum(branch_target),
    .cout(),
    .overflow()
);

instruction_mem instruction_memory(
    .clk(clk),
    .address(pc_output),
    .instr(instruction) 
);

IF_ID_stage_register_we if_id_reg(
    .clk(clk),
    .flush(), //to be connected
    .write_enable(1'b1),
    .pc_in(pc_output),
    .instruction_in(instruction),
    .pc_out(), //to be connected to ID stage-----------------------
    .instruction_out() //to be connected to ID stage---------------
);

endmodule
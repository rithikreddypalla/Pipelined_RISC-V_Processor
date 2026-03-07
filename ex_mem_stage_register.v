module EX_MEM_stage_register(
	input wire clk,

	input wire [63:0] branch_target_in,
	input wire zero_flag_in,
	input wire [63:0] alu_result_in,
	input wire [63:0] rs2_data_in,
	input wire [4:0] rd_addr_in,

	input wire Branch_in,
	input wire MemRead_in,
	input wire MemtoReg_in,
	input wire MemWrite_in,
	input wire RegWrite_in,

	output wire [63:0] branch_target_out,
	output wire zero_flag_out,
	output wire [63:0] alu_result_out,
	output wire [63:0] rs2_data_out,
	output wire [4:0] rd_addr_out,

	output wire Branch_out,
	output wire MemRead_out,
	output wire MemtoReg_out,
	output wire MemWrite_out,
	output wire RegWrite_out
);

reg [63:0] branch_target_reg;
reg zero_flag_reg;
reg [63:0] alu_result_reg;
reg [63:0] rs2_data_reg;
reg [4:0] rd_addr_reg;

reg Branch_reg;
reg MemRead_reg;
reg MemtoReg_reg;
reg MemWrite_reg;
reg RegWrite_reg;

initial begin
	branch_target_reg = 64'd0;
	zero_flag_reg = 1'b0;
	alu_result_reg = 64'd0;
	rs2_data_reg = 64'd0;
	rd_addr_reg = 5'd0;

	Branch_reg = 1'b0;
	MemRead_reg = 1'b0;
	MemtoReg_reg = 1'b0;
	MemWrite_reg = 1'b0;
	RegWrite_reg = 1'b0;
end

always @(posedge clk) begin
	branch_target_reg <= branch_target_in;
	zero_flag_reg <= zero_flag_in;
	alu_result_reg <= alu_result_in;
	rs2_data_reg <= rs2_data_in;
	rd_addr_reg <= rd_addr_in;

	Branch_reg <= Branch_in;
	MemRead_reg <= MemRead_in;
	MemtoReg_reg <= MemtoReg_in;
	MemWrite_reg <= MemWrite_in;
	RegWrite_reg <= RegWrite_in;
end

assign branch_target_out = branch_target_reg;
assign zero_flag_out = zero_flag_reg;
assign alu_result_out = alu_result_reg;
assign rs2_data_out = rs2_data_reg;
assign rd_addr_out = rd_addr_reg;

assign Branch_out = Branch_reg;
assign MemRead_out = MemRead_reg;
assign MemtoReg_out = MemtoReg_reg;
assign MemWrite_out = MemWrite_reg;
assign RegWrite_out = RegWrite_reg;

endmodule

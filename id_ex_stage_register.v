module ID_EX_stage_register(
	input wire clk,
	input wire flush,

	input wire [63:0] pc_in,
	input wire [63:0] rs1_data_in,
	input wire [63:0] rs2_data_in,
	input wire [63:0] imm_in,
	input wire [4:0] rs1_addr_in,
	input wire [4:0] rs2_addr_in,
	input wire [4:0] rd_addr_in,
	input wire [2:0] funct3_in,
	input wire funct7_bit_in,

	input wire Branch_in,
	input wire MemRead_in,
	input wire MemtoReg_in,
	input wire MemWrite_in,
	input wire ALUSrc_in,
	input wire RegWrite_in,
	input wire [1:0] ALUOp_in,

	output wire [63:0] pc_out,
	output wire [63:0] rs1_data_out,
	output wire [63:0] rs2_data_out,
	output wire [63:0] imm_out,
	output wire [4:0] rs1_addr_out,
	output wire [4:0] rs2_addr_out,
	output wire [4:0] rd_addr_out,
	output wire [2:0] funct3_out,
	output wire funct7_bit_out,

	output wire Branch_out,
	output wire MemRead_out,
	output wire MemtoReg_out,
	output wire MemWrite_out,
	output wire ALUSrc_out,
	output wire RegWrite_out,
	output wire [1:0] ALUOp_out
);

reg [63:0] pc_reg;
reg [63:0] rs1_data_reg;
reg [63:0] rs2_data_reg;
reg [63:0] imm_reg;
reg [4:0] rs1_addr_reg;
reg [4:0] rs2_addr_reg;
reg [4:0] rd_addr_reg;
reg [2:0] funct3_reg;
reg funct7_bit_reg;

reg Branch_reg;
reg MemRead_reg;
reg MemtoReg_reg;
reg MemWrite_reg;
reg ALUSrc_reg;
reg RegWrite_reg;
reg [1:0] ALUOp_reg;

initial begin
	pc_reg = 64'd0;
	rs1_data_reg = 64'd0;
	rs2_data_reg = 64'd0;
	imm_reg = 64'd0;
	rs1_addr_reg = 5'd0;
	rs2_addr_reg = 5'd0;
	rd_addr_reg = 5'd0;
	funct3_reg = 3'd0;
	funct7_bit_reg = 1'b0;

	Branch_reg = 1'b0;
	MemRead_reg = 1'b0;
	MemtoReg_reg = 1'b0;
	MemWrite_reg = 1'b0;
	ALUSrc_reg = 1'b0;
	RegWrite_reg = 1'b0;
	ALUOp_reg = 2'b00;
end

always @(posedge clk) begin
	if (flush) begin
		pc_reg <= 64'd0;
		rs1_data_reg <= 64'd0;
		rs2_data_reg <= 64'd0;
		imm_reg <= 64'd0;
		rs1_addr_reg <= 5'd0;
		rs2_addr_reg <= 5'd0;
		rd_addr_reg <= 5'd0;
		funct3_reg <= 3'd0;
		funct7_bit_reg <= 1'b0;

		Branch_reg <= 1'b0;
		MemRead_reg <= 1'b0;
		MemtoReg_reg <= 1'b0;
		MemWrite_reg <= 1'b0;
		ALUSrc_reg <= 1'b0;
		RegWrite_reg <= 1'b0;
		ALUOp_reg <= 2'b00;
	end
	else begin
		pc_reg <= pc_in;
		rs1_data_reg <= rs1_data_in;
		rs2_data_reg <= rs2_data_in;
		imm_reg <= imm_in;
		rs1_addr_reg <= rs1_addr_in;
		rs2_addr_reg <= rs2_addr_in;
		rd_addr_reg <= rd_addr_in;
		funct3_reg <= funct3_in;
		funct7_bit_reg <= funct7_bit_in;

		Branch_reg <= Branch_in;
		MemRead_reg <= MemRead_in;
		MemtoReg_reg <= MemtoReg_in;
		MemWrite_reg <= MemWrite_in;
		ALUSrc_reg <= ALUSrc_in;
		RegWrite_reg <= RegWrite_in;
		ALUOp_reg <= ALUOp_in;
	end
end

assign pc_out = pc_reg;
assign rs1_data_out = rs1_data_reg;
assign rs2_data_out = rs2_data_reg;
assign imm_out = imm_reg;
assign rs1_addr_out = rs1_addr_reg;
assign rs2_addr_out = rs2_addr_reg;
assign rd_addr_out = rd_addr_reg;
assign funct3_out = funct3_reg;
assign funct7_bit_out = funct7_bit_reg;

assign Branch_out = Branch_reg;
assign MemRead_out = MemRead_reg;
assign MemtoReg_out = MemtoReg_reg;
assign MemWrite_out = MemWrite_reg;
assign ALUSrc_out = ALUSrc_reg;
assign RegWrite_out = RegWrite_reg;
assign ALUOp_out = ALUOp_reg;

endmodule

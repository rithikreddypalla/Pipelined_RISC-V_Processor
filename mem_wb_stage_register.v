module MEM_WB_stage_register(
	input wire clk,

	input wire [63:0] mem_read_data_in,
	input wire [63:0] alu_result_in,
	input wire [4:0] rd_addr_in,

	input wire MemtoReg_in,
	input wire RegWrite_in,

	output wire [63:0] mem_read_data_out,
	output wire [63:0] alu_result_out,
	output wire [4:0] rd_addr_out,

	output wire MemtoReg_out,
	output wire RegWrite_out
);

reg [63:0] mem_read_data_reg;
reg [63:0] alu_result_reg;
reg [4:0] rd_addr_reg;

reg MemtoReg_reg;
reg RegWrite_reg;

initial begin
	mem_read_data_reg = 64'd0;
	alu_result_reg = 64'd0;
	rd_addr_reg = 5'd0;

	MemtoReg_reg = 1'b0;
	RegWrite_reg = 1'b0;
end

always @(posedge clk) begin
	mem_read_data_reg <= mem_read_data_in;
	alu_result_reg <= alu_result_in;
	rd_addr_reg <= rd_addr_in;

	MemtoReg_reg <= MemtoReg_in;
	RegWrite_reg <= RegWrite_in;
end

assign mem_read_data_out = mem_read_data_reg;
assign alu_result_out = alu_result_reg;
assign rd_addr_out = rd_addr_reg;

assign MemtoReg_out = MemtoReg_reg;
assign RegWrite_out = RegWrite_reg;

endmodule

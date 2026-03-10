module IF_ID_stage_register_we(
	input wire clk,
	input wire flush,
	input wire write_enable,
	input wire [63:0] pc_in,
	input wire [31:0] instruction_in,
	output wire [63:0] pc_out,
	output wire [31:0] instruction_out
);

reg [63:0] pc_reg;
reg [31:0] instruction_reg;

initial begin
	pc_reg = 64'd0;
	instruction_reg = 32'd0;
end

always @(posedge clk) begin
	if (flush) begin
		pc_reg <= 64'd0;
		instruction_reg <= 32'h00000033;
	end
	else if (write_enable) begin
		pc_reg <= pc_in;
		instruction_reg <= instruction_in;
	end
end

assign pc_out = pc_reg;
assign instruction_out = instruction_reg;

endmodule

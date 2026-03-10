module IF_ID_stage_register_we(
	input wire clk,
	input wire flush,
	input wire write_enable,
	input wire [63:0] pc_in,
	input wire [63:0] pc_plus4_in,
	input wire [31:0] instruction_in,
	input wire        predicted_taken_in,
	output wire [63:0] pc_out,
	output wire [63:0] pc_plus4_out,
	output wire [31:0] instruction_out,
	output wire        predicted_taken_out
);

reg [63:0] pc_reg;
reg [63:0] pc_plus4_reg;
reg [31:0] instruction_reg;
reg        predicted_taken_reg;

initial begin
	pc_reg = 64'd0;
	pc_plus4_reg = 64'd0;
	instruction_reg = 32'd0;
	predicted_taken_reg = 1'b0;
end

always @(posedge clk) begin
	if (flush) begin
		pc_reg <= 64'd0;
		pc_plus4_reg <= 64'd0;
		instruction_reg <= 32'd0;
		predicted_taken_reg <= 1'b0;
	end
	else if (write_enable) begin
		pc_reg <= pc_in;
		pc_plus4_reg <= pc_plus4_in;
		instruction_reg <= instruction_in;
		predicted_taken_reg <= predicted_taken_in;
	end
end

assign pc_out = pc_reg;
assign pc_plus4_out = pc_plus4_reg;
assign instruction_out = instruction_reg;
assign predicted_taken_out = predicted_taken_reg;

endmodule

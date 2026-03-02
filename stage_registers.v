module ID_IF_stage_register(
    input wire clk,
    input wire flush,
    input wire [63:0] pc_in,
    input wire [31:0] instruction_in,
    output wire [63:0] pc_out,
    output wire [31:0] instruction_out
);

reg [63:0] pc_reg;
reg [31:0] instruction_reg;

always @(posedge clk) begin
    if (flush) begin
        pc_reg <= 64'd0;
        instruction_reg <= 32'd0;
    end 
    else begin
        pc_reg <= pc_in;
        instruction_reg <= instruction_in;
    end
end

assign pc_out = pc_reg;
assign instruction_out = instruction_reg;
endmodule

// module IF_EXE_stage_register(
//     input wire clk,
//     input wire flush,
//     input wire [63:0] rs1_in,
//     input wire [63:0] rs2_in,
//     output wire [63:0] rs1_out,
//     output wire [63:0] rs2_out,
//     input wire [5:0] rs1_addr_in,
//     input wire [5:0] rs2_addr_in,
//     output wire [5:0] rs1_addr_out,
//     output wire [5:0] rs2_addr_out,
//     input wire [63:0] imm_in,
//     output wire [63:0] imm_out,

// );  
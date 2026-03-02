module program_counter(
    input wire clk,
    input wire rst,
    input wire [63:0] pc_in,
    output wire [63:0] pc_out
);

    reg [63:0] pc_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pc_reg <= 64'd0;
        end else begin
            pc_reg <= pc_in;
        end
    end

    assign pc_out = pc_reg;

endmodule

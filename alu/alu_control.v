module alu_control(
    input  [1:0] ALUOp,
    input  [2:0] funct3,
    input        funct7_bit,  // bit 30 of instruction (funct7[5])
    output reg [3:0] ALUControl
);

    always @(*) begin
        case (ALUOp)
            2'b00: begin
                // (ld, sd) addi also
                // ADD for address calc
                ALUControl = 4'b0000;
            end
            
            2'b01: begin
                // (beq)
                ALUControl = 4'b1000;
            end
            
            2'b10: begin
                // R-type 
                case (funct3)
                    3'b000: begin
                        // ADD or SUB based on funct7_bit
                        if (funct7_bit)
                            ALUControl = 4'b1000;
                        else
                            ALUControl = 4'b0000;  
                    end
                    3'b110: ALUControl = 4'b0110;  // OR 
                    3'b111: ALUControl = 4'b0111;  // AND
                    default: ALUControl = 4'b0000; // Default to ADD
                endcase
            end
            
            default: begin
                ALUControl = 4'b0000;  // Default to ADD
            end
        endcase
    end

endmodule
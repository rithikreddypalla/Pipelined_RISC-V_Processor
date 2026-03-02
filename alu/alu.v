// `include "full_adder.v"
// `include "adder.v"
// `include "subtractor.v"
// `include "and.v"
// `include "or.v"

module alu(
    input  [63:0] a,
    input  [63:0] b,
    input  [3:0]  opcode,
    output [63:0] result,
    output zero_flag
);

    wire [63:0] add_result, sub_result, and_result, or_result;
    wire add_cout, add_overflow, sub_cout, sub_overflow;
    
    reg [63:0] result_reg;
    
    adder adder_inst(
        .a(a),
        .b(b),
        .cin(1'b0),
        .sum(add_result),
        .cout(add_cout),
        .overflow(add_overflow)
    );
    
    subtractor sub_inst(
        .a(a),
        .b(b),
        .diff(sub_result),
        .cout(sub_cout),
        .overflow(sub_overflow)
    );
    
    and_op and_inst(
        .a(a),
        .b(b),
        .result(and_result)
    );
    
    or_op or_inst(
        .a(a),
        .b(b),
        .result(or_result)
    );
    
    always @(*) begin
        case(opcode)
            4'b0000: begin // ADD (for add, addi, ld, sd address calc)
                result_reg = add_result;
            end
            4'b0110: begin // OR
                result_reg = or_result;
            end
            4'b0111: begin // AND
                result_reg = and_result;
            end
            4'b1000: begin // SUB (for sub, beq comparison)
                result_reg = sub_result;
            end
            default: begin
                result_reg = 64'b0;
            end
        endcase
    end
    
    assign result = result_reg;
    assign zero_flag = (result_reg == 64'b0);

endmodule
module sll(
    input [63:0] a,
    input [63:0] b,
    output [63:0] result
);
    wire [63:0] s1, s2, s3, s4, s5;

    assign s1 = b[0] ? {a[62:0], 1'b0} : a;

    assign s2 = b[1] ? {s1[61:0], 2'b0} : s1;

    assign s3 = b[2] ? {s2[59:0], 4'b0} : s2;

    assign s4 = b[3] ? {s3[55:0], 8'b0} : s3;

    assign s5 = b[4] ? {s4[47:0], 16'b0} : s4;

    assign result = b[5] ? {s5[31:0], 32'b0} : s5;
    
endmodule

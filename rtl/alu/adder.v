module adder(
    input [63:0] a,
    input [63:0] b,
    input cin,
    output [63:0] sum,
    output cout,
    output overflow
);
    wire [63:0] carry;
    
    genvar i;
    generate
        for (i = 0; i < 64; i = i + 1) begin : adder_chain
            if (i == 0)
                full_adder fa(a[i], b[i], cin, sum[i], carry[i]);
            else
                full_adder fa(a[i], b[i], carry[i-1], sum[i], carry[i]);
        end
    endgenerate
    
    assign cout = carry[63];
    
    xor(overflow, carry[62], carry[63]);
    
endmodule

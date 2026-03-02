module subtractor(
    input [63:0] a,
    input [63:0] b,
    output [63:0] diff,
    output cout,
    output overflow
);
    wire [63:0] b_inv;
    
    genvar i;
    generate
        for (i = 0; i < 64; i = i + 1) begin : invert_b
            not(b_inv[i], b[i]);
        end
    endgenerate
    
    adder sub_adder(a, b_inv, 1'b1, diff, cout, overflow);
    
endmodule

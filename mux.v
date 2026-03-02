module mux2to1(
    input wire sel,
    input in0,
    input in1,
    output wire out
);

    wire w1, w2, w3;

    not (w1, sel);
    and (w2, w1, in0);
    and (w3, sel, in1);
    or  (out, w2, w3);

endmodule

module mux4to1(
    input wire [1:0] select,
    input [3:0] in0,
    output wire out
);

    wire w0, w1;
    mux2to1 mux0(.sel(select[0]), .in0(in0[0]), .in1(in0[1]), .out(w0));
    mux2to1 mux1(.sel(select[0]), .in0(in0[2]), .in1(in0[3]), .out(w1));
    mux2to1 mux2(.sel(select[1]), .in0(w0), .in1(w1), .out(out));

endmodule

module mux8to1(
    input wire [2:0] select,
    input [7:0] in0,
    output wire out
);

    wire w0, w1;
    mux4to1 mux0(.select(select[1:0]), .in0(in0[3:0]), .out(w0));
    mux4to1 mux1(.select(select[1:0]), .in0(in0[7:4]), .out(w1));
    mux2to1 mux2(.sel(select[2]), .in0(w0), .in1(w1), .out(out));

endmodule

module mux16to1(
    input wire [3:0] select,
    input [15:0] in0,
    output wire out
);

    wire w0, w1;
    mux8to1 mux0(.select(select[2:0]), .in0(in0[7:0]), .out(w0));
    mux8to1 mux1(.select(select[2:0]), .in0(in0[15:8]), .out(w1));
    mux2to1 mux2(.sel(select[3]), .in0(w0), .in1(w1), .out(out));

endmodule

module mux32x1(
    input wire [4:0] select,
    input wire [31:0] in,
    output wire out
);

    wire w0, w1;
    mux16to1 mux0(.select(select[3:0]), .in0(in[15:0]), .out(w0));
    mux16to1 mux1(.select(select[3:0]), .in0(in[31:16]), .out(w1));
    mux2to1 mux2(.sel(select[4]), .in0(w0), .in1(w1), .out(out));
endmodule


module muxlayer64(
    input [63:0] in0,
    input [63:0] in1,
    input select,
    output [63:0] out
);
genvar i;
generate
    for (i=0;i<64;i=i+1) begin
        mux2to1 mux_inst (
            .sel(select),
            .in0(in0[i]),
            .in1(in1[i]),
            .out(out[i])
        );
    end
endgenerate
endmodule

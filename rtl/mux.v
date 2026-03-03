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

// 3-input 64-bit mux used by the forwarding unit
// select: 2'b00 -> in0 (register file data)
//         2'b01 -> in1 (MEM/WB writeback value)
//         2'b10 -> in2 (EX/MEM ALU result)
module mux3layer64(
    input  [1:0]  select,
    input  [63:0] in0,
    input  [63:0] in1,
    input  [63:0] in2,
    output [63:0] out
);
    wire [63:0] stage1;
    // first pick between in0 and in1 on select[0]
    muxlayer64 m0 (.select(select[0]), .in0(in0), .in1(in1), .out(stage1));
    // then pick between stage1 and in2 on select[1]
    muxlayer64 m1 (.select(select[1]), .in0(stage1), .in1(in2), .out(out));
endmodule

module control(
    input wire [6:0] opcode,
    output wire Branch,MemRead,MemtoReg,MemWrite,ALUSrc,RegWrite,
    output wire [1:0]ALUOp
);
    //assuming '00' is strict add '01' is strict subtract and '10' is for choosing R-type like and/or/sub/add.(depending on fun3 and fun7)
    wire R,I,load,store,branch;

    assign R=(opcode==7'b0110011);
    assign I=(opcode==7'b0010011);
    assign load=(opcode==7'b0000011);
    assign store=(opcode==7'b0100011);
    assign branch=(opcode==7'b1100011);

    assign Branch=branch;
    assign MemRead=load;
    assign MemtoReg=load;
    assign MemWrite=store;
    or(ALUSrc,I,load,store);
    or(RegWrite,R,I,load);
    assign ALUOp[1]=R;
    assign ALUOp[0]=branch;

endmodule
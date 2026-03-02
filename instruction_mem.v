`define IMEM_SIZE 4096 // 1024 instructions * 4 bytes/instruction

module instruction_mem(
    input wire clk,
    input wire [63:0] address,
    output wire [31:0] instr
);

    reg [7:0] mem [0:`IMEM_SIZE-1];

    integer i;
    initial begin
        for (i = 0; i < `IMEM_SIZE; i = i + 1)
            mem[i] = 8'd0;
        // Then load instructions from file (leftover bytes remain zero)
        $readmemh("instructions.txt", mem);
    end

    // for a given address, it reads 4 bytes from the instruction memory 1byte per line/address
    // Combinational/async read instruction always reflects current address
    assign instr = {mem[address], mem[address+1], mem[address+2], mem[address+3]};

endmodule
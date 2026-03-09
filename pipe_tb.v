`include "processor_pipelined.v"

// Testbench for the 5-stage Pipelined RISC-V Processor
// The program ends with 4 dummy add x0,x0,x0 instructions to drain the pipeline.
// Instruction memory is zero-initialised, so the first 32'h00000000 fetched
// into IF/ID means we are past the program — stop immediately.

module pipe_tb;

reg clk;
reg reset;

processor_pipelined dut(
    .clk(clk),
    .reset(reset)
);

always #5 clk = ~clk;

initial begin
    clk   = 0;
    reset = 1;
    #1 reset = 0;
end

initial begin
    @(negedge reset);

    forever begin
        @(posedge clk);
        #1; // let IF/ID settle

        if (dut.if_id_instruction === 32'h00000000) begin
            @(negedge clk);
            #1 $finish;
        end
    end
end

endmodule

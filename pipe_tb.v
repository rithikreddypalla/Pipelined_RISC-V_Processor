`include "processor_pipelined.v"

// Testbench for the 5-stage Pipelined RISC-V Processor
// NOPs are encoded as "add x0, x0, x0" = 32'h0000_0033.
// The program ends with 4 such NOPs to flush the pipeline.
// The instruction memory is combinational and zero-initialised beyond
// the program, so after NOP 4 is presented at IF the very next
// combinational fetch is 32'h0000_0000 (all zeroes).
// We watch instruction_IF (the raw combinational output of the
// instruction memory).  The moment it goes to 32'h0000_0000 we know
// NOP 4 has just been fetched into IF this cycle -- stop immediately.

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

// Stop when the combinational instruction memory output (instruction_IF)
// becomes 32'h0000_0000 -- that happens the cycle after NOP 4 is fetched,
// meaning NOP 4 has just entered IF.  Sampled at negedge so all
// combinational paths from the posedge have settled.
// Guard pc_current != 0 to avoid a false trigger on branch-flush cycles.
initial begin
    @(negedge reset);
    forever begin
        @(negedge clk);
        if (dut.instruction_IF === 32'h00000000
            && dut.pc_current !== 64'h0)
            $finish;
    end
end

endmodule
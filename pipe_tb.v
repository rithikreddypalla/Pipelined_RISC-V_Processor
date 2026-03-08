`include "processor_pipelined.v"

// Testbench for the 5-stage Pipelined RISC-V Processor
// After the last real instruction is fetched, the doc requires
// 4 additional dummy instructions (add x0,x0,x0 = 0x00000033) so
// every in-flight instruction can write back.  We detect the
// sentinel NOP (0x00000000) in the IF/ID register and wait 4 more
// rising edges before stopping.

module pipe_tb;

reg clk;
reg reset;
integer drain_count;
reg draining;

processor_pipelined dut(
    .clk(clk),
    .reset(reset)
);

always #5 clk = ~clk;

initial begin
    clk        = 0;
    reset      = 1;
    drain_count = 0;
    draining   = 0;
    #1 reset   = 0;
end

initial begin
    @(negedge reset);

    forever begin
        @(posedge clk);

        if (draining) begin
            drain_count = drain_count + 1;
            if (drain_count >= 4) begin
                @(negedge clk);
                #1 $finish;
            end
        end

        // Start draining when a NOP (all-zeros) reaches the IF/ID stage
        if (!draining && dut.if_id_instruction === 32'h00000000) begin
            draining = 1;
        end
    end
end

endmodule

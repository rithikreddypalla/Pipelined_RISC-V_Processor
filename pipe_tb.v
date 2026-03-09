`include "processor_pipelined.v"

// Testbench for the 5-stage Pipelined RISC-V Processor
// The program ends with 4 dummy NOPs (add x0,x0,x0 = 0x00000033).
// After the zero sentinel (0x00000000 from past the program) reaches
// IF/ID, we wait 2 more cycles for the last NOP to write back, then
// compare register_file.txt against register_file_valid.txt.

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
    clk         = 0;
    reset       = 1;
    drain_count = 0;
    draining    = 0;
    #1 reset    = 0;
end

initial begin
    @(negedge reset);

    forever begin
        @(posedge clk);
        #1; // let IF/ID settle

        if (draining) begin
            drain_count = drain_count + 1;
            if (drain_count >= 4) begin
                @(negedge clk);
                #1 $finish;
            end
        end

        // Stop when zero sentinel (past end of program) reaches IF/ID.
        // Branch flush bubbles also zero the instruction AND the PC,
        // so we require pc != 0 to avoid a false trigger.
        if (!draining && dut.if_id_instruction === 32'h00000000
            && dut.if_id_pc !== 64'h0) begin
            draining = 1;
        end
    end
end
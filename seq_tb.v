`include "processor.v"

module seq_tb;

reg clk;
reg reset;
reg stop;

processor dut(
    .clk(clk),
    .reset(reset)
);

always #5 clk = ~clk;

initial begin
    clk = 0;
    reset = 1;
    #1 reset = 0;
end

initial begin
    stop = 0;
    @(negedge reset);

    forever begin
        @(posedge clk);

        // Stop after one extra cycle after first seeing instruction == 0.
        if (stop) begin
            @(negedge clk);
            #1 $finish;
        end

        if (dut.instruction === 32'h00000000) begin
            stop = 1;
        end
    end
end

endmodule
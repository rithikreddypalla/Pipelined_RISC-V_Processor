module data_memory(
    input wire clk, reset, MemWrite, MemRead,
    input wire [9:0] address,
    input wire [63:0] write_data,
    output wire [63:0] read_data
);

reg [7:0] datamem[0:1023];
integer i;

integer file_handle = 0;

always @(posedge clk or posedge reset) begin
    if (reset) begin
        for(i=0;i<1024;i=i+1)begin
            datamem[i]<=8'd0;
        end
    end

    else begin
        // Write (non-blocking, commits at end of cycle)
        if (MemWrite) begin
            datamem[address]   <= write_data[63:56];
            datamem[address+1] <= write_data[55:48];
            datamem[address+2] <= write_data[47:40];
            datamem[address+3] <= write_data[39:32];
            datamem[address+4] <= write_data[31:24];
            datamem[address+5] <= write_data[23:16];
            datamem[address+6] <= write_data[15:8];
            datamem[address+7] <= write_data[7:0];
        end

        // Dump memory every cycle
        file_handle = $fopen("data_mem.txt", "w");
        for (i = 0; i < 1024; i = i + 1) begin
            $fwrite(file_handle, "%02h\n", datamem[i]);
        end
        $fflush(file_handle);
        $fclose(file_handle);
    end

end

assign read_data = MemRead ? {datamem[address], datamem[address+1], datamem[address+2], datamem[address+3],
                     datamem[address+4], datamem[address+5], datamem[address+6], datamem[address+7]} :
                     64'd0;
endmodule
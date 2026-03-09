module register(
    input wire RegWrite,
    input wire clk,
    input wire [4:0] read_register1,
    input wire [4:0] read_register2,
    input wire [4:0] write_register,
    input wire [63:0] write_data,
    output wire [63:0] read_data1,
    output wire [63:0] read_data2
);

    reg [63:0] reg_file [31:0];
    integer i;
    integer file_handle;
    integer cycle_count;

    initial begin
        cycle_count = 0;
        for (i = 0; i < 32; i = i + 1) begin
            reg_file[i] = 64'd0;
        end
    end

    // Read-after-write forwarding: if WB is writing to the same register being
    // read in ID this cycle, forward the write_data directly so ID sees the
    // correct value without needing an extra forwarding path.
    // this happens due to synchronous writeback in the same cycle as ID reads
    assign read_data1 = (RegWrite && write_register != 5'd0 && write_register == read_register1)
                        ? write_data : reg_file[read_register1];
    assign read_data2 = (RegWrite && write_register != 5'd0 && write_register == read_register2)
                        ? write_data : reg_file[read_register2];
    // assign read_data1 = reg_file[read_register1];
    // assign read_data2 = reg_file[read_register2];
    always @(posedge clk) begin
        cycle_count = cycle_count + 1;

        if (RegWrite) begin
            reg_file[write_register] <= write_data;
            reg_file[0] <= 64'd0; // x0 is always 0
        end
    #1;

        file_handle = $fopen("register_file.txt", "w");
        if (file_handle != 0) begin
            for (i = 0; i < 32; i = i + 1) begin
                $fwrite(file_handle, "%016h\n", reg_file[i]);
            end
            $fwrite(file_handle, "%0d", cycle_count);
            $fclose(file_handle);
        end
    end


endmodule
// Hazard Detection Unit
// Detects load-use data hazards:
//   When an instruction in EX is a load (MemRead asserted) AND its
//   destination register matches a source register of the instruction
//   currently in ID, we must stall for one cycle.
//
// Stall action:
//   - pc_write    = 0  → freeze the PC
//   - if_id_write = 0  → freeze the IF/ID register (repeat same instruction)
//   - id_ex_flush = 1  → insert a NOP bubble into the ID/EX register

module hazard_detection_unit(
    input wire  id_ex_MemRead,      // MemRead signal from ID/EX register
    input wire  [4:0] id_ex_rd,     // destination register in EX stage
    input wire  [4:0] if_id_rs1,    // rs1 of instruction currently in ID
    input wire  [4:0] if_id_rs2,    // rs2 of instruction currently in ID

    output reg  pc_write,           // 1 = PC updates normally, 0 = stall (freeze PC)
    output reg  if_id_write,        // 1 = IF/ID updates normally, 0 = stall (freeze)
    output reg  id_ex_flush         // 1 = flush (insert NOP bubble into ID/EX)
);

always @(*) begin
    // Default: no stall
    pc_write    = 1'b1;
    if_id_write = 1'b1;
    id_ex_flush = 1'b0;

    // Load-use hazard detection
    if (id_ex_MemRead &&
        (id_ex_rd != 5'd0) &&
        ((id_ex_rd == if_id_rs1) || (id_ex_rd == if_id_rs2)))
    begin
        pc_write    = 1'b0;  // freeze PC
        if_id_write = 1'b0;  // freeze IF/ID register
        id_ex_flush = 1'b1;  // flush ID/EX register (NOP bubble)
    end
end

endmodule

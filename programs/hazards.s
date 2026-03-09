# Exercises every hazard path
#   load-use stall, EX/MEM and MEM/WB forwarding, branch operand forwarding,
#   branch depending on an ALU result, branch depending on a load, taken-branch flush
addi x1, x0, 7       # x1 = 7
sd   x1, 0(x0)       # mem[0] = 7
ld   x2, 0(x0)       # x2 = 7
add  x3, x2, x1      # load-use stall, x3 = 14
addi x4, x0, 14      # x4 = 14
beq  x3, x4, 8       # branch needs x3 and x4 right away, taken, skips next
addi x5, x0, 99      # flushed, x5 stays 0
addi x6, x3, 1       # x6 = 15
ld   x7, 0(x0)       # x7 = 7
beq  x7, x1, 8       # branch on a loaded value, taken, skips next
addi x8, x0, 99      # flushed, x8 stays 0
addi x9, x0, 1       # x9 = 1
add  x0, x0, x0      # NOPs to drain the pipeline
add  x0, x0, x0
add  x0, x0, x0
add  x0, x0, x0

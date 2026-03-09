# Fibonacci loop, stresses branch forwarding and back-to-back branches
# Result F(6) = 8 is stored to data memory address 0
addi x1, x0, 6       # n = 6  (run 6 iterations)
addi x2, x0, 0       # a = 0  (F(0))
addi x3, x0, 1       # b = 1  (F(1))
addi x5, x0, 0       # i = 0
beq  x5, x1, 24      # if i == n, exit loop (jump to sd)
add  x4, x2, x3      # temp = a + b
add  x2, x3, x0      # a = b
add  x3, x4, x0      # b = temp
addi x5, x5, 1       # i++
beq  x0, x0, -20     # unconditional back-branch to the loop top
sd   x2, 0(x0)       # store result, mem[0] = a = F(6) = 8
add  x0, x0, x0      # NOPs to drain the pipeline
add  x0, x0, x0
add  x0, x0, x0
add  x0, x0, x0

# RV64I Minimal Assembler (BIG-ENDIAN)
# Supports: addi, add, sub, and, or, ld, sd, beq
# Also emits instr_desc.vh, the per-instruction text used by tb/pipe_tb_prints.v
#
# Usage: python3 scripts/assembler.py <program.s> <output_dir>
#   writes <output_dir>/instructions.txt (one hex byte per line, big-endian)
#   and    <output_dir>/instr_desc.vh

import os
import re
import sys

# Opcodes
OP_R      = 0b0110011
OP_I      = 0b0010011
OP_LOAD   = 0b0000011
OP_STORE  = 0b0100011
OP_BRANCH = 0b1100011


# -----------------------------
# Utility
# -----------------------------

def reg_num(reg):
    return int(reg.replace("x", ""))

def sign_extend(value, bits):
    return value & ((1 << bits) - 1)

def encode_r(funct7, rs2, rs1, funct3, rd, opcode):
    return (
        (funct7 << 25) |
        (rs2 << 20) |
        (rs1 << 15) |
        (funct3 << 12) |
        (rd << 7) |
        opcode
    )

def encode_i(imm, rs1, funct3, rd, opcode):
    imm = sign_extend(imm, 12)
    return (
        (imm << 20) |
        (rs1 << 15) |
        (funct3 << 12) |
        (rd << 7) |
        opcode
    )

def encode_s(imm, rs2, rs1, funct3, opcode):
    imm = sign_extend(imm, 12)
    imm_11_5 = (imm >> 5) & 0x7F
    imm_4_0  = imm & 0x1F
    return (
        (imm_11_5 << 25) |
        (rs2 << 20) |
        (rs1 << 15) |
        (funct3 << 12) |
        (imm_4_0 << 7) |
        opcode
    )

def encode_b(imm, rs2, rs1, funct3, opcode):
    imm = sign_extend(imm, 13)
    imm_12   = (imm >> 12) & 0x1
    imm_10_5 = (imm >> 5) & 0x3F
    imm_4_1  = (imm >> 1) & 0xF
    imm_11   = (imm >> 11) & 0x1

    return (
        (imm_12 << 31) |
        (imm_10_5 << 25) |
        (rs2 << 20) |
        (rs1 << 15) |
        (funct3 << 12) |
        (imm_4_1 << 8) |
        (imm_11 << 7) |
        opcode
    )


# -----------------------------
# Assembler
# -----------------------------

def assemble_line(line):
    parts = re.split(r'[,\s()]+', line.strip())
    parts = [p for p in parts if p]
    inst = parts[0]

    if inst == "add":
        rd, rs1, rs2 = map(reg_num, parts[1:4])
        return encode_r(0b0000000, rs2, rs1, 0b000, rd, OP_R)

    elif inst == "sub":
        rd, rs1, rs2 = map(reg_num, parts[1:4])
        return encode_r(0b0100000, rs2, rs1, 0b000, rd, OP_R)

    elif inst == "and":
        rd, rs1, rs2 = map(reg_num, parts[1:4])
        return encode_r(0b0000000, rs2, rs1, 0b111, rd, OP_R)

    elif inst == "or":
        rd, rs1, rs2 = map(reg_num, parts[1:4])
        return encode_r(0b0000000, rs2, rs1, 0b110, rd, OP_R)

    elif inst == "addi":
        rd = reg_num(parts[1])
        rs1 = reg_num(parts[2])
        imm = int(parts[3])
        return encode_i(imm, rs1, 0b000, rd, OP_I)

    elif inst == "ld":
        rd = reg_num(parts[1])
        imm = int(parts[2])
        rs1 = reg_num(parts[3])
        return encode_i(imm, rs1, 0b011, rd, OP_LOAD)

    elif inst == "sd":
        rs2 = reg_num(parts[1])
        imm = int(parts[2])
        rs1 = reg_num(parts[3])
        return encode_s(imm, rs2, rs1, 0b011, OP_STORE)

    elif inst == "beq":
        rs1 = reg_num(parts[1])
        rs2 = reg_num(parts[2])
        imm = int(parts[3])
        return encode_b(imm, rs2, rs1, 0b000, OP_BRANCH)

    else:
        raise ValueError(f"Unsupported instruction: {inst}")


# -----------------------------
# MAIN FLOW
# -----------------------------

def main():
    if len(sys.argv) != 3:
        sys.exit("usage: assembler.py <program.s> <output_dir>")

    src, out_dir = sys.argv[1], sys.argv[2]
    os.makedirs(out_dir, exist_ok=True)

    assembly_lines = []
    machine_codes = []

    with open(src, "r") as f:
        for line in f:
            stripped = line.strip()
            if not stripped or stripped.startswith("#"):
                continue

            # keep the full line (with inline comment) for the debug testbench
            assembly_lines.append(stripped)

            clean_line = stripped.split("#")[0].strip()
            machine_codes.append(assemble_line(clean_line))

    # Big-endian instruction memory image, one byte per line
    with open(os.path.join(out_dir, "instructions.txt"), "w") as f:
        for code in machine_codes:
            for i in reversed(range(4)):
                f.write(f"{(code >> (8 * i)) & 0xFF:02x}\n")

    # Instruction text for the verbose testbench
    with open(os.path.join(out_dir, "instr_desc.vh"), "w") as f:
        f.write(f"`define NUM_INSTR {len(assembly_lines)}\n")
        for idx, asm_line in enumerate(assembly_lines):
            f.write(f'instr_desc[{idx}] = "{asm_line}";\n')

    print(f"assembled {len(machine_codes)} instructions from {src}")


if __name__ == "__main__":
    main()

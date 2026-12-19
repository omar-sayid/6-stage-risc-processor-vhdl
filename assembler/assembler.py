#!/usr/bin/env python3
"""
CMPS 301 Two-Pass Assembler for the 6-Stage Pipelined RISC Processor.

Generates both:
  - Simulation memory image (.mem): 4096 lines, each 8 uppercase hex digits (32-bit word).
  - Quartus Memory Initialization File (.mif): WIDTH=32, DEPTH=4096, HEX radices.

Numeric syntax (unambiguous):
  - Decimal: 123, -45, +10
  - Explicit Hex: 0x1A2B, -0x10, 0xFFFF
  - Binary: 0b10101
  - Labels: identifier starting with letter or underscore (resolved to word address)

Instruction encoding (32-bit words):
  Word 1: [31:27] Opcode (5 bits)
          [26:24] Rdst   (3 bits)
          [23:21] Rsrc1  (3 bits)
          [20:18] Rsrc2  (3 bits)
          [17:1]  0
          [0]     INT index (for INT only, 0 or 1)
  Word 2 (for the 11 two-word instructions):
          [31:16] 0x0000
          [15:0]  16-bit immediate / offset / target
"""

import argparse
import os
import re
import sys
from typing import Dict, List, Optional, Tuple

RAM_DEPTH = 4096

# (opcode_int, word_count, format_kind)
INSTRUCTIONS: Dict[str, Tuple[int, int, str]] = {
    "NOP":  (0b00000, 1, "NONE"),
    "HLT":  (0b00001, 1, "NONE"),
    "SETC": (0b00010, 1, "NONE"),
    "NOT":  (0b00011, 1, "RDST"),
    "INC":  (0b00100, 1, "RDST"),
    "OUT":  (0b00101, 1, "RSRC1"),
    "IN":   (0b00110, 1, "RDST"),
    "MOV":  (0b00111, 1, "RDST_RSRC1"),
    "SWAP": (0b01000, 1, "RDST_RSRC2"),
    "ADD":  (0b01001, 1, "RDST_RSRC1_RSRC2"),
    "SUB":  (0b01010, 1, "RDST_RSRC1_RSRC2"),
    "AND":  (0b01011, 1, "RDST_RSRC1_RSRC2"),
    "IADD": (0b01100, 2, "RDST_RSRC1_SIMM"),
    "CMP":  (0b01101, 1, "RSRC1_RSRC2"),
    "SHR":  (0b01110, 2, "RDST_UIMM"),
    "SHL":  (0b01111, 2, "RDST_UIMM"),
    "PUSH": (0b10000, 1, "RSRC1"),
    "POP":  (0b10001, 1, "RDST"),
    "LDM":  (0b10010, 2, "RDST_SIMM"),
    "LDD":  (0b10011, 2, "RDST_OFF_RSRC1"),
    "STD":  (0b10100, 2, "RSRC1_OFF_RSRC2"),
    "JZ":   (0b10101, 2, "UIMM"),
    "JN":   (0b10110, 2, "UIMM"),
    "JC":   (0b10111, 2, "UIMM"),
    "JMP":  (0b11000, 2, "UIMM"),
    "CALL": (0b11001, 2, "UIMM"),
    "RET":  (0b11010, 1, "NONE"),
    "INT":  (0b11011, 1, "INDEX"),
    "RTI":  (0b11100, 1, "NONE"),
}


class AssemblerError(Exception):
    pass


def strip_comment(line: str) -> str:
    # Support ;, #, and // comments
    for marker in (";", "#", "//"):
        idx = line.find(marker)
        if idx != -1:
            line = line[:idx]
    return line.strip()


def parse_reg(token: str, lineno: int) -> int:
    t = token.strip().upper()
    m = re.fullmatch(r"R([0-7])", t)
    if not m:
        raise AssemblerError(f"Line {lineno}: Invalid register '{token}' (expected R0..R7)")
    return int(m.group(1))


def parse_number_or_label(
    token: str, labels: Dict[str, int], lineno: int, default_hex: bool = False
) -> int:
    t = token.strip()
    if not t:
        raise AssemblerError(f"Line {lineno}: Empty numeric/label operand")
    # Explicit hex / binary
    if re.fullmatch(r"[+-]?0[xX][0-9a-fA-F_]+", t):
        return int(t.replace("_", ""), 16)
    if re.fullmatch(r"[+-]?0[bB][01_]+", t):
        return int(t.replace("_", ""), 2)
    # Label lookup (case-insensitive) before unprefixed hex
    key = t.upper()
    if key in labels:
        return labels[key]
    if default_hex:
        if re.fullmatch(r"[+-]?[0-9a-fA-F]+", t):
            return int(t, 16)
    else:
        if re.fullmatch(r"[+-]?[0-9]+", t):
            return int(t, 10)
    raise AssemblerError(f"Line {lineno}: Undefined label or invalid number '{token}'")


def encode_imm16(val: int, allow_signed: bool, lineno: int, raw_token: str) -> int:
    if allow_signed:
        # Accept signed [-32768, 32767] OR raw 16-bit unsigned [0, 65535]
        if -32768 <= val <= 65535:
            return val & 0xFFFF
        raise AssemblerError(
            f"Line {lineno}: Immediate '{raw_token}' ({val}) out of 16-bit range [-32768..65535]"
        )
    else:
        if 0 <= val <= 65535:
            return val & 0xFFFF
        raise AssemblerError(
            f"Line {lineno}: Unsigned 16-bit immediate '{raw_token}' ({val}) out of range [0..65535]"
        )


def parse_offset_base(
    operand: str, labels: Dict[str, int], lineno: int, default_hex: bool = False
) -> Tuple[int, int]:
    """Parse 'offset(Rsrc)' with optional spaces around parentheses."""
    m = re.fullmatch(r"(.+?)\s*\(\s*([^)]+?)\s*\)", operand.strip())
    if not m:
        raise AssemblerError(
            f"Line {lineno}: Expected offset(Rbase) syntax, got '{operand}'"
        )
    off_str, reg_str = m.group(1).strip(), m.group(2).strip()
    off_val = parse_number_or_label(off_str, labels, lineno, default_hex)
    off16 = encode_imm16(off_val, allow_signed=True, lineno=lineno, raw_token=off_str)
    reg_num = parse_reg(reg_str, lineno)
    return off16, reg_num


def split_operands(op_str: str) -> List[str]:
    if not op_str.strip():
        return []
    return [p.strip() for p in op_str.split(",")]


def pack_word1(opcode: int, rdst: int = 0, rsrc1: int = 0, rsrc2: int = 0, index: int = 0) -> int:
    return (
        ((opcode & 0x1F) << 27)
        | ((rdst & 0x7) << 24)
        | ((rsrc1 & 0x7) << 21)
        | ((rsrc2 & 0x7) << 18)
        | (index & 0x1)
    )


def assemble(
    source_text: str, default_hex: Optional[bool] = None
) -> Tuple[List[int], Dict[int, str], Dict[str, int]]:
    """
    Two-pass assembler.
    Returns:
      mem: list of 4096 32-bit integers
      listing: dict mapping address -> source annotation
      labels: dict mapping UPPERCASE label -> address
    """
    if default_hex is None:
        default_hex = ("hex format" in source_text.lower())

    raw_lines = source_text.splitlines()
    parsed_items: List[Tuple[int, str, str]] = []  # (lineno, mnemonic_or_dir, operands)
    labels: Dict[str, int] = {}

    # ---------------- PASS 1: Labels & address tracking ----------------
    pc = 0
    for lineno, raw in enumerate(raw_lines, start=1):
        line = strip_comment(raw)
        if not line:
            continue

        # Handle one or more labels on the same line (e.g. "LOOP: ADD R1, R2, R3")
        while True:
            m_lbl = re.match(r"^([A-Za-z_][A-Za-z0-9_]*)\s*:(.*)$", line)
            if not m_lbl:
                break
            lbl_name = m_lbl.group(1).upper()
            if lbl_name in labels:
                raise AssemblerError(f"Line {lineno}: Duplicate label '{m_lbl.group(1)}'")
            labels[lbl_name] = pc
            line = m_lbl.group(2).strip()
            if not line:
                break

        if not line:
            continue

        parts = line.split(None, 1)
        head = parts[0].upper()
        rest = parts[1].strip() if len(parts) > 1 else ""

        if head == ".ORG":
            if not rest:
                raise AssemblerError(f"Line {lineno}: .ORG requires an address")
            # .ORG must be a numeric literal
            addr = parse_number_or_label(rest, {}, lineno, default_hex)
            if not (0 <= addr < RAM_DEPTH):
                raise AssemblerError(f"Line {lineno}: .ORG address {addr} out of range [0..{RAM_DEPTH-1}]")
            pc = addr
            parsed_items.append((lineno, head, rest))
        elif head == ".WORD":
            ops = split_operands(rest)
            if not ops:
                raise AssemblerError(f"Line {lineno}: .WORD requires at least one value")
            if pc + len(ops) > RAM_DEPTH:
                raise AssemblerError(f"Line {lineno}: .WORD exceeds RAM depth ({RAM_DEPTH})")
            parsed_items.append((lineno, head, rest))
            pc += len(ops)
        elif head in INSTRUCTIONS:
            _, wcnt, _ = INSTRUCTIONS[head]
            if pc + wcnt > RAM_DEPTH:
                raise AssemblerError(f"Line {lineno}: Instruction '{head}' exceeds RAM depth ({RAM_DEPTH})")
            parsed_items.append((lineno, head, rest))
            pc += wcnt
        elif (not rest) and (
            re.fullmatch(r"[+-]?0[xX][0-9a-fA-F_]+", head)
            or (default_hex and re.fullmatch(r"[+-]?[0-9A-F]+", head))
            or re.fullmatch(r"[+-]?[0-9]+", head)
        ):
            # Bare numeric data word (e.g. "200" after ".ORG 0")
            if pc + 1 > RAM_DEPTH:
                raise AssemblerError(f"Line {lineno}: Data word exceeds RAM depth ({RAM_DEPTH})")
            parsed_items.append((lineno, ".WORD", head))
            pc += 1
        else:
            raise AssemblerError(f"Line {lineno}: Unknown mnemonic or directive '{parts[0]}'")

    # ---------------- PASS 2: Code & data emission ----------------
    mem = [0] * RAM_DEPTH
    occupied: Dict[int, int] = {}  # addr -> lineno
    listing: Dict[int, str] = {}
    pc = 0

    def emit(addr: int, word: int, lineno: int, note: str) -> None:
        if not (0 <= addr < RAM_DEPTH):
            raise AssemblerError(f"Line {lineno}: Address {addr} out of range [0..{RAM_DEPTH-1}]")
        if addr in occupied:
            raise AssemblerError(
                f"Line {lineno}: Memory overlap at address 0x{addr:03X} ({addr}), "
                f"previously written at line {occupied[addr]}"
            )
        occupied[addr] = lineno
        mem[addr] = word & 0xFFFFFFFF
        listing[addr] = note

    for lineno, head, rest in parsed_items:
        if head == ".ORG":
            pc = parse_number_or_label(rest, {}, lineno, default_hex)
            continue

        if head == ".WORD":
            ops = split_operands(rest)
            for op in ops:
                val = parse_number_or_label(op, labels, lineno, default_hex)
                if not (-0x80000000 <= val <= 0xFFFFFFFF):
                    raise AssemblerError(f"Line {lineno}: .WORD value '{op}' out of 32-bit range")
                emit(pc, val & 0xFFFFFFFF, lineno, f".WORD {op}")
                pc += 1
            continue

        opcode, wcnt, fmt = INSTRUCTIONS[head]
        ops = split_operands(rest)
        w1 = 0
        w2: Optional[int] = None

        if fmt == "NONE":
            if len(ops) != 0:
                raise AssemblerError(f"Line {lineno}: {head} takes 0 operands, got {len(ops)}")
            w1 = pack_word1(opcode)
        elif fmt == "RDST":
            if len(ops) != 1:
                raise AssemblerError(f"Line {lineno}: {head} takes 1 operand (Rdst)")
            w1 = pack_word1(opcode, rdst=parse_reg(ops[0], lineno))
        elif fmt == "RSRC1":
            if len(ops) != 1:
                raise AssemblerError(f"Line {lineno}: {head} takes 1 operand (Rsrc1)")
            w1 = pack_word1(opcode, rsrc1=parse_reg(ops[0], lineno))
        elif fmt == "RDST_RSRC1":
            if len(ops) != 2:
                raise AssemblerError(f"Line {lineno}: {head} takes 2 operands (Rdst, Rsrc1)")
            w1 = pack_word1(opcode, rdst=parse_reg(ops[0], lineno), rsrc1=parse_reg(ops[1], lineno))
        elif fmt == "RDST_RSRC2":
            if len(ops) != 2:
                raise AssemblerError(f"Line {lineno}: {head} takes 2 operands (Rdst, Rsrc2)")
            w1 = pack_word1(opcode, rdst=parse_reg(ops[0], lineno), rsrc2=parse_reg(ops[1], lineno))
        elif fmt == "RSRC1_RSRC2":
            if len(ops) != 2:
                raise AssemblerError(f"Line {lineno}: {head} takes 2 operands (Rsrc1, Rsrc2)")
            w1 = pack_word1(opcode, rsrc1=parse_reg(ops[0], lineno), rsrc2=parse_reg(ops[1], lineno))
        elif fmt == "RDST_RSRC1_RSRC2":
            if len(ops) != 3:
                raise AssemblerError(f"Line {lineno}: {head} takes 3 operands (Rdst, Rsrc1, Rsrc2)")
            w1 = pack_word1(
                opcode,
                rdst=parse_reg(ops[0], lineno),
                rsrc1=parse_reg(ops[1], lineno),
                rsrc2=parse_reg(ops[2], lineno),
            )
        elif fmt == "RDST_RSRC1_SIMM":
            if len(ops) != 3:
                raise AssemblerError(f"Line {lineno}: {head} takes 3 operands (Rdst, Rsrc1, Imm)")
            w1 = pack_word1(opcode, rdst=parse_reg(ops[0], lineno), rsrc1=parse_reg(ops[1], lineno))
            val = parse_number_or_label(ops[2], labels, lineno, default_hex)
            w2 = encode_imm16(val, allow_signed=True, lineno=lineno, raw_token=ops[2])
        elif fmt == "RDST_UIMM":
            if len(ops) != 2:
                raise AssemblerError(f"Line {lineno}: {head} takes 2 operands (Rdst, Imm)")
            w1 = pack_word1(opcode, rdst=parse_reg(ops[0], lineno))
            val = parse_number_or_label(ops[1], labels, lineno, default_hex)
            w2 = encode_imm16(val, allow_signed=False, lineno=lineno, raw_token=ops[1])
        elif fmt == "RDST_SIMM":
            if len(ops) != 2:
                raise AssemblerError(f"Line {lineno}: {head} takes 2 operands (Rdst, Imm)")
            w1 = pack_word1(opcode, rdst=parse_reg(ops[0], lineno))
            val = parse_number_or_label(ops[1], labels, lineno, default_hex)
            w2 = encode_imm16(val, allow_signed=True, lineno=lineno, raw_token=ops[1])
        elif fmt == "RDST_OFF_RSRC1":
            if len(ops) != 2:
                raise AssemblerError(f"Line {lineno}: {head} takes 2 operands (Rdst, offset(Rsrc1))")
            rdst = parse_reg(ops[0], lineno)
            off16, rsrc1 = parse_offset_base(ops[1], labels, lineno, default_hex)
            w1 = pack_word1(opcode, rdst=rdst, rsrc1=rsrc1)
            w2 = off16
        elif fmt == "RSRC1_OFF_RSRC2":
            if len(ops) != 2:
                raise AssemblerError(f"Line {lineno}: {head} takes 2 operands (Rsrc1, offset(Rsrc2))")
            rsrc1 = parse_reg(ops[0], lineno)
            off16, rsrc2 = parse_offset_base(ops[1], labels, lineno, default_hex)
            w1 = pack_word1(opcode, rsrc1=rsrc1, rsrc2=rsrc2)
            w2 = off16
        elif fmt == "UIMM":
            if len(ops) != 1:
                raise AssemblerError(f"Line {lineno}: {head} takes 1 operand (Imm/Label)")
            w1 = pack_word1(opcode)
            val = parse_number_or_label(ops[0], labels, lineno, default_hex)
            w2 = encode_imm16(val, allow_signed=False, lineno=lineno, raw_token=ops[0])
        elif fmt == "INDEX":
            if len(ops) != 1:
                raise AssemblerError(f"Line {lineno}: {head} takes 1 operand (index 0 or 1)")
            idx = parse_number_or_label(ops[0], labels, lineno, default_hex)
            if idx not in (0, 1):
                raise AssemblerError(f"Line {lineno}: INT index must be 0 or 1, got {idx}")
            w1 = pack_word1(opcode, index=idx)
        else:
            raise AssemblerError(f"Internal error: unhandled format '{fmt}'")

        emit(pc, w1, lineno, f"{head} {rest}".strip())
        pc += 1
        if wcnt == 2:
            assert w2 is not None
            emit(pc, w2 & 0xFFFF, lineno, f"  (imm16 = 0x{w2:04X})")
            pc += 1

    return mem, listing, labels


def write_mem_file(mem: List[int], path: str) -> None:
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        for word in mem:
            f.write(f"{word:08X}\n")


def write_mif_file(mem: List[int], path: str) -> None:
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("-- Quartus Prime Memory Initialization File (.mif)\n")
        f.write(f"WIDTH=32;\n")
        f.write(f"DEPTH={len(mem)};\n\n")
        f.write("ADDRESS_RADIX=HEX;\n")
        f.write("DATA_RADIX=HEX;\n\n")
        f.write("CONTENT BEGIN\n")
        # Compact consecutive identical values using ranges [start..end] : val;
        i = 0
        n = len(mem)
        while i < n:
            val = mem[i]
            j = i + 1
            while j < n and mem[j] == val:
                j += 1
            if j - i == 1:
                f.write(f"    {i:03X} : {val:08X};\n")
            else:
                f.write(f"    [{i:03X}..{j-1:03X}] : {val:08X};\n")
            i = j
        f.write("END;\n")


def main(argv: Optional[List[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="CMPS 301 Two-Pass CPU Assembler")
    parser.add_argument("input", help="Input assembly file (.asm)")
    parser.add_argument("-o", "--mem", required=True, help="Output simulation memory image (.mem)")
    parser.add_argument("--mif", help="Optional output Quartus MIF file (.mif)")
    parser.add_argument("--lst", help="Optional listing file (.lst)")
    parser.add_argument("--hex", action="store_true", help="Treat unprefixed numbers as hexadecimal")
    args = parser.parse_args(argv)

    with open(args.input, "r", encoding="utf-8") as f:
        src = f.read()

    try:
        mem, listing, labels = assemble(src, default_hex=True if args.hex else None)
    except AssemblerError as e:
        print(f"Assembler error: {e}", file=sys.stderr)
        return 1

    write_mem_file(mem, args.mem)
    if args.mif:
        write_mif_file(mem, args.mif)
    if args.lst:
        os.makedirs(os.path.dirname(os.path.abspath(args.lst)), exist_ok=True)
        with open(args.lst, "w", encoding="utf-8", newline="\n") as f:
            f.write("; Labels:\n")
            for k, v in sorted(labels.items(), key=lambda kv: kv[1]):
                f.write(f";   {k} = 0x{v:03X} ({v})\n")
            f.write("\n; Addr  Word      Source\n")
            for addr in sorted(listing.keys()):
                f.write(f"  0x{addr:03X} {mem[addr]:08X}  {listing[addr]}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Unit tests for the CMPS 301 Two-Pass Assembler."""

import unittest
from assembler import assemble, AssemblerError


class TestAssembler(unittest.TestCase):
    def test_all_29_opcodes_hand_encoded(self):
        asm = """
        .ORG 0
        .WORD MAIN
        .WORD ISR_EXT
        .WORD ISR_SW0
        .WORD ISR_SW1

        .ORG 0x10
        MAIN:
            NOP
            HLT
            SETC
            NOT R1
            INC R2
            OUT R3
            IN R4
            MOV R5, R6
            SWAP R1, R7
            ADD R2, R3, R4
            SUB R5, R6, R7
            AND R0, R1, R2
            IADD R3, R4, -5
            CMP R5, R6
            SHR R7, 3
            SHL R1, 0x001F
            PUSH R2
            POP R3
            LDM R4, 0xFFFF
            LDD R5, -4(R6)
            STD R1, 0x10(R2)
            JZ AFTER_2W
            JN AFTER_2W
            JC AFTER_2W
            JMP AFTER_2W
            CALL SUBR
        AFTER_2W:
            RET
            INT 0
            INT 1
            RTI
        SUBR:
            RET
        ISR_EXT:
            RTI
        ISR_SW0:
            RTI
        ISR_SW1:
            RTI
        """
        mem, _, labels = assemble(asm)
        self.assertEqual(mem[0], 0x00000010)
        self.assertEqual(mem[1], labels["ISR_EXT"])
        self.assertEqual(mem[2], labels["ISR_SW0"])
        self.assertEqual(mem[3], labels["ISR_SW1"])

        # Hand-check encodings starting at 0x10
        expected = [
            (0x10, 0b00000 << 27),  # NOP
            (0x11, 0b00001 << 27),  # HLT
            (0x12, 0b00010 << 27),  # SETC
            (0x13, (0b00011 << 27) | (1 << 24)),  # NOT R1
            (0x14, (0b00100 << 27) | (2 << 24)),  # INC R2
            (0x15, (0b00101 << 27) | (3 << 21)),  # OUT R3
            (0x16, (0b00110 << 27) | (4 << 24)),  # IN R4
            (0x17, (0b00111 << 27) | (5 << 24) | (6 << 21)),  # MOV R5, R6
            (0x18, (0b01000 << 27) | (1 << 24) | (7 << 18)),  # SWAP R1, R7
            (0x19, (0b01001 << 27) | (2 << 24) | (3 << 21) | (4 << 18)),  # ADD
            (0x1A, (0b01010 << 27) | (5 << 24) | (6 << 21) | (7 << 18)),  # SUB
            (0x1B, (0b01011 << 27) | (0 << 24) | (1 << 21) | (2 << 18)),  # AND R0, R1, R2
            (0x1C, (0b01100 << 27) | (3 << 24) | (4 << 21)),  # IADD R3, R4, -5
            (0x1D, 0x0000FFFB),  # -5 in low 16 bits, upper 16 bits 0
            (0x1E, (0b01101 << 27) | (5 << 21) | (6 << 18)),  # CMP R5, R6
            (0x1F, (0b01110 << 27) | (7 << 24)),  # SHR R7, 3
            (0x20, 0x00000003),
            (0x21, (0b01111 << 27) | (1 << 24)),  # SHL R1, 0x1F
            (0x22, 0x0000001F),
            (0x23, (0b10000 << 27) | (2 << 21)),  # PUSH R2
            (0x24, (0b10001 << 27) | (3 << 24)),  # POP R3
            (0x25, (0b10010 << 27) | (4 << 24)),  # LDM R4, 0xFFFF
            (0x26, 0x0000FFFF),
            (0x27, (0b10011 << 27) | (5 << 24) | (6 << 21)),  # LDD R5, -4(R6)
            (0x28, 0x0000FFFC),
            (0x29, (0b10100 << 27) | (1 << 21) | (2 << 18)),  # STD R1, 0x10(R2)
            (0x2A, 0x00000010),
        ]
        for addr, word in expected:
            self.assertEqual(mem[addr], word, f"Mismatch at 0x{addr:03X}: got 0x{mem[addr]:08X}, exp 0x{word:08X}")

        # Verify label after two-word instructions (5 two-word branches at 0x2B..0x34 -> AFTER_2W = 0x35)
        self.assertEqual(labels["AFTER_2W"], 0x35)
        self.assertEqual(mem[0x2C], 0x35)  # JZ target
        self.assertEqual(mem[0x35], 0b11010 << 27)  # RET
        self.assertEqual(mem[0x36], (0b11011 << 27) | 0)  # INT 0
        self.assertEqual(mem[0x37], (0b11011 << 27) | 1)  # INT 1
        self.assertEqual(mem[0x38], 0b11100 << 27)  # RTI

    def test_overlap_detection(self):
        asm = """
        .ORG 0x10
        NOP
        .ORG 0x10
        HLT
        """
        with self.assertRaises(AssemblerError):
            assemble(asm)

    def test_invalid_int_index(self):
        with self.assertRaises(AssemblerError):
            assemble("INT 2")

    def test_invalid_register(self):
        with self.assertRaises(AssemblerError):
            assemble("ADD R8, R1, R2")

    def test_negative_unsigned_imm_rejected(self):
        with self.assertRaises(AssemblerError):
            assemble("SHR R1, -1")


if __name__ == "__main__":
    unittest.main()

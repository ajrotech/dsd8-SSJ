; Carry, borrow, signed overflow, sign and zero behavior.
        LDI R0, 0xFF
        LDI R1, 1
        ADD R2, R0, R1
        LDI R3, 0x7F
        ADD R4, R3, R1
        LDI R5, 0x80
        SUB R6, R5, R1
        AND R7, R0, R1
        OR  R7, R0, R1
        XOR R7, R0, R0
        HLT

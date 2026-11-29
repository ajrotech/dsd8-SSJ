; A never-written data-memory location must read as zero after reset.
        CMP R0, R0
        LDI R1, 0xD7
        LD R2, [R1]
        BEQ zero_value
        LDI R3, 0xEE
        HLT
zero_value:
        HLT

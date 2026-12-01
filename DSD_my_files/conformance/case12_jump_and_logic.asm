; Absolute JMP, MOV/NOT expansions, and logical flag updates.
        LDI R1, 0xF0
        LDI R2, 0x0F
        JMP start
        LDI R7, 0xEE
start:  OR R3, R1, R2
        MOV R4, R3
        XOR R5, R4, R3
        LDI R6, 0xFF
        NOT R7, R1, R6
        NOP
        HLT

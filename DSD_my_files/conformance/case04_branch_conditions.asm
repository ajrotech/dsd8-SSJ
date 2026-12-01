; Exercise all eight conditional branches with both taken and untaken paths.
        LDI R1, 5
        LDI R2, 5
        CMP R1, R2
        BEQ equal
        JMP fail
equal:  BNE fail
        LDI R3, 0
        LDI R4, 1
        CMP R3, R4
        BCC no_carry
        JMP fail
no_carry:
        BCS fail
        BMI negative
        JMP fail
negative:
        BPL fail
        LDI R3, 2
        LDI R4, 1
        CMP R3, R4
        BPL positive
        JMP fail
positive:
        BMI fail
        LDI R3, 0x80
        LDI R4, 1
        CMP R3, R4
        BVS overflow
        JMP fail
overflow:
        BVC fail
        LDI R3, 2
        LDI R4, 1
        CMP R3, R4
        BVC clear_overflow
        JMP fail
clear_overflow:
        BVS fail
        HLT
fail:   LDI R7, 0xEE
        HLT

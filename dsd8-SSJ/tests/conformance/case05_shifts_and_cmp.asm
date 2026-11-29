; Logical shifts, shifted-out carry, and CMP's no-borrow convention.
        LDI R1, 0x81
        SHL R2, R1
        BCS shl_carry
        JMP fail
shl_carry:
        SHR R3, R1
        BCS shr_carry
        JMP fail
shr_carry:
        LDI R4, 0x40
        CMP R3, R4
        BEQ equal
        JMP fail
equal:  BCS no_borrow
        JMP fail
no_borrow:
        HLT
fail:   LDI R7, 0xEE
        HLT

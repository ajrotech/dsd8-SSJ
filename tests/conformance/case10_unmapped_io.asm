; Unmapped I/O reads return zero and writes do not stall or alter state.
        LDI R1, 0x5A
        OUT 0x7F, R1
        IN  R2, 0x7F
        CMP R2, R0      ; R0 remains zero, and IN preserves the flags.
        BEQ read_zero
        LDI R3, 0xEE
        HLT
read_zero:
        HLT

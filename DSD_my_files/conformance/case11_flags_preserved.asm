; LDI, LD and IN must preserve the architectural flags.
        LDI R1, 0xFF
        LDI R2, 1
        ADD R3, R1, R2
        LDI R4, 9
        BEQ after_ldi
        JMP fail
after_ldi:
        LDI R5, 0x20
        LDI R6, 0x55
        ST [R5], R6
        LD R7, [R5]
        BEQ after_ld
        JMP fail
after_ld:
        IN R4, 0x7F
        BEQ after_in
        JMP fail
after_in:
        HLT
fail:   LDI R0, 0xEE
        HLT

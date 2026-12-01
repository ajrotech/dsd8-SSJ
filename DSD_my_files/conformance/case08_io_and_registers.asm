; Read board inputs, write board outputs, and exercise every register.
        IN  R0, 0x00
        IN  R1, 0x01
        LDI R2, 0x12
        LDI R3, 0x23
        LDI R4, 0x34
        LDI R5, 0x45
        LDI R6, 0x56
        LDI R7, 0x67
        OUT 0x02, R7
        OUT 0x10, R6
        OUT 0x11, R5
        HLT

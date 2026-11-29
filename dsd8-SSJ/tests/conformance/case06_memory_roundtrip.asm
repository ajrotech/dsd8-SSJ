; Register-indirect byte stores and loads, including address 0xFF.
        LDI R0, 0xFF
        LDI R1, 0xA5
        ST [R0], R1
        LD R2, [R0]
        LDI R3, 0x00
        LDI R4, 0x3C
        ST [R3], R4
        LD R5, [R3]
        LDI R6, 0xFF
        LD R7, [R6]
        HLT

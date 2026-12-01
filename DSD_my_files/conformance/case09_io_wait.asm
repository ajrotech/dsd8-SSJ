; SLOW_ECHO must hold the CPU in its I/O state until the peripheral is ready.
        LDI R1, 0xA6
        OUT 0x40, R1
        IN  R2, 0x40
        XOR R3, R1, R2
        HLT

# DSD-8 TAP Debug Add-on

The optional `dsd8_debug_top` system adds a compact JTAG-style debug
port without changing the frozen `dsd8_cpu` and `dsd8_top` interfaces.
It is a TAP-based internal debugger, not a complete IEEE 1149.1
boundary-scan implementation.

## Features

- TCK/TMS/TDI/TDO TAP interface with the standard 16 TAP states.
- Halt, resume, and one-instruction single-step control.
- One programmable 9-bit PC breakpoint.
- IDCODE, CPU status, register readout, and an eight-entry retire trace.
- System-reset initialization of the TAP and two-flop synchronization
  of command and breakpoint signals into the processor clock domain.

The trace is a rolling buffer with the newest entry at index zero. Each
entry is `{3'b000, PC[8:0], IR[15:0], flags[3:0]}`, where flags are
`{Z,N,C,V}`. Halt the processor before reading changing state for a
coherent snapshot.

## TAP instruction register

Shift the 4-bit instruction least-significant bit first.

| IR | Name | Data register |
|---|---|---|
| `1` | IDCODE | `0x44534438` |
| `2` | CONTROL | Halt/run/step, breakpoint and read index configuration |
| `3` | STATUS | Halted, flags, PC and current instruction |
| `4` | REG_READ | Zero-extended selected register |
| `5` | TRACE_READ | Selected retire-trace entry |

Each data register is 32 bits and shifts least-significant bit first.
The IDCODE is the ASCII-like value `DSD8`.

### CONTROL data register

The CONTROL register is scanned as one 32-bit word:

| Bits | Meaning |
|---|---|
| `[1:0]` | `00` keep run control; `01` halt; `10` single-step; `11` run |
| `[2]` | Breakpoint enable |
| `[11:3]` | Absolute 9-bit breakpoint address |
| `[14:12]` | Register index for REG_READ (R0-R7) |
| `[17:15]` | Trace index for TRACE_READ (0 is newest) |
| `[31:18]` | Reserved, write zero |

Every CONTROL update applies the breakpoint fields. A step request is
edge-detected in the processor domain, so repeated steps are supported
without changing the processor's instruction set.

### STATUS data register

`STATUS = {2'b00, halted, flags[3:0], PC[8:0], IR[15:0]}`.
The halted bit is one for either a debug halt or architectural HLT.

## Basic scan sequence

1. Reset the TAP by clocking TMS high for at least five TCK edges, then
   clock TMS low to enter Run-Test/Idle.
2. Select `CONTROL` by entering Shift-IR, shifting `4'h2` least
   significant bit first, then updating the instruction.
3. Shift a CONTROL word with command `01` to halt, or configure a
   breakpoint and use command `11` to run.
4. Select `STATUS`, `REG_READ`, or `TRACE_READ`, capture DR, then shift
   32 bits out through TDO.
5. Use command `10` for one instruction of execution; use command `11`
   to resume continuous execution.

## Integration and limitations

Use `dsd8_debug_top` when the external TCK/TMS/TDI/TDO pins are
available. The normal `dsd8_top` remains suitable for boards without
those pins and uses the same processor implementation with debug
controls tied inactive. The TAP samples system reset on TCK and can
also be reset using the standard TMS sequence; it has no external TRST
pin. This educational interface does not provide
boundary scan, chain discovery, or a full external debugger protocol.

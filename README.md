# DSD-8 Processor with a JTAG-Style Debugger

DSD-8 is an 8-bit microprocessor implemented in Verilog for a Digital System Design project. It runs a 16-bit instruction set and includes a four-wire debug interface for halting, single-stepping, setting a breakpoint, and inspecting processor state.

The project demonstrates how an instruction-set specification becomes working hardware. It also addresses a practical debugging problem: an incorrect LED result shows that something went wrong, but the instruction trace reveals where the hardware first diverged from the reference model.

## Processor architecture

| Block | Implementation |
| --- | --- |
| Program counter and instruction ROM | A 9-bit PC addresses 512 words of 16-bit program memory. |
| Instruction decoder and control unit | Decodes operands and enables arithmetic, memory access, branching, or I/O. |
| Register file and ALU | Eight 8-bit registers support arithmetic, logic, shifts, and comparisons. |
| Condition flags | Zero, Negative, Carry, and Overflow, stored as Z/N/C/V. |
| Data memory | 256 byte-addressable locations. |
| Port-mapped I/O | Inputs for switches and buttons, outputs for LEDs and the seven-segment display, and a ready handshake for peripheral transactions. |

The PC selects an instruction from ROM. The decoder extracts its fields, and the control unit routes operands to the ALU, memory, or I/O bus. The result is written when the instruction completes. A branch can load a new PC, and an I/O request waits for `io_ready` before it completes. The testbench records one retirement event per completed instruction.

| Board port | Direction | Purpose |
| --- | --- | --- |
| `0x00` | Read | Switches |
| `0x01` | Read | Buttons |
| `0x02` | Write | LEDs |
| `0x10` | Write | Seven-segment value |
| `0x11` | Write | Seven-segment enable |

## Project add-on

The project add-on is the **lightweight JTAG-style Test Access Port (TAP)**. The debug top connects `TCK`, `TMS`, `TDI`, and `TDO` to a scan controller. The controller selects an operation using a 4-bit instruction and exchanges a 32-bit data word, least-significant bit first.

| TAP instruction | Function |
| --- | --- |
| `0x1` · IDCODE | Read the project identifier, `0x44534438`. |
| `0x2` · CONTROL | Request halt, single-step, or run. Configure one PC breakpoint and select register or trace indices. |
| `0x3` · STATUS | Read halted state, flags, PC, and the current instruction word. |
| `0x4` · REG_READ | Read one of R0 through R7. |
| `0x5` · TRACE_READ | Read one of the last eight completed instructions. Each entry contains the PC, instruction word, and flags. Entry zero is the newest. |

Use [the debug top](rtl/dsd8_debug_top.v) for TAP access and [the standard top](rtl/dsd8_top.v) for standard board I/O. The CPU completes one instruction per debug step, including any cycles needed for an I/O transaction.

## Methodology and verification workflow

1. Write an assembly program and assemble it with [dsd8asm.py](tools/dsd8asm.py) to produce a machine-code image.
2. Execute that image with [dsd8sim.py](tools/dsd8sim.py) to generate the reference trace.
3. Execute the same image in Icarus Verilog using the [conformance testbench](tb/tb_dsd8.v).
4. Compare the traces instruction by instruction using [run_conformance.py](scripts/run_conformance.py). Use a VCD waveform to examine clock-level behavior.
5. Run the unit testbenches for the ALU, debugger CPU behavior, and TAP protocol. Use Verilator to lint both top modules.

## Run the project

Install Python 3, Make, Icarus Verilog (`iverilog` and `vvp`), and Verilator. From the repository root:

```sh
make all
python3 scripts/run_conformance.py sample01_multiply --vcd build/waveforms/sample01_multiply.vcd
```

Open the generated VCD in GTKWave to follow the PC, instruction word, flags, and register writes. See the [conformance suite guide](tests/conformance/README.md) for the additional team test folders.

## Demonstrations and results

| Program | Final result | Retired instructions |
| --- | --- | ---: |
| [Repeated-addition multiplication](tests/conformance/sample01_multiply.asm) | 13 × 7 = 91 in R3, LED output `0x5B` | 51 |
| [Population count](tests/conformance/sample02_popcount.asm) | Six set bits in `0xB7`, stored in R2, LED output `0x06` | 44 |
| [Unmapped I/O](tests/conformance/case10_unmapped_io.asm) | Reading port `0x7F` returns `0x00` in R2 | 6 |

To demonstrate the debugger, set a breakpoint at the multiplication loop's `ADD` instruction at `0x007`. Read R3, step once, and read R3 again. It increases by 13. Trace index zero shows the instruction that just completed. See [the TAP testbench](tb/tb_debug_tap.v) for example scan sequences.

The merged revision passed lint for both top modules, all three unit testbenches, and the three conformance cases in the root test folder. All 12 local conformance cases passed when the additional team test folders were combined in a temporary checkout.

## Source map

| Area | Files |
| --- | --- |
| Processor and board integration | [rtl/](rtl/), including [dsd8_cpu.v](rtl/dsd8_cpu.v) and [dsd8_top.v](rtl/dsd8_top.v) |
| Debugger | [dsd8_debug_tap.v](rtl/dsd8_debug_tap.v), [dsd8_debug_top.v](rtl/dsd8_debug_top.v), and [dsd8_cpu_impl.v](rtl/dsd8_cpu_impl.v) |
| Simulation and verification | [tb/](tb/), [sim/](sim/), [tools/](tools/), and [scripts/](scripts/) |
| Assembly examples and directed tests | [tests/conformance/](tests/conformance/), [DSD_my_files/conformance/](DSD_my_files/conformance/), and [dsd8-SSJ/tests/conformance/](dsd8-SSJ/tests/conformance/) |

## Scope and conclusion

The processor and its debug add-on are integrated and verified in simulation. The TAP implements the project's custom debug commands. The local suite covers arithmetic, branching, memory, and I/O behavior. FPGA operation and the official course conformance suite remain unverified.

After a breakpoint reached using Run, a second Run request can leave the CPU stopped. For a continuous run in the current implementation, issue Halt and then Run. Single-step is also available at the breakpoint.

The project connects assembly programs to working RTL and makes their execution observable through register reads and instruction traces. The [merged debugger contribution](https://github.com/iraslav/dsd8-SSJ/pull/5) includes the TAP, debug wrapper, and verification updates.

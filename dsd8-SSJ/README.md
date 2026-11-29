# DSD-8 Processor Project

This repository contains a working 8-bit DSD-8 microprocessor, its assembler and golden simulator, a trace-based conformance harness, and a lightweight JTAG-style debug interface.

The core implements the specified 16-bit ISA with an 8-bit datapath, 8 general-purpose registers, a 9-bit PC, 256-byte data memory, flags, and handshaked I/O.

## Project goal

The goal of this project is to design and verify a working DSD-8 CPU in Verilog.

The processor includes:
- register file
- arithmetic/logic unit (ALU)
- flags register
- control unit
- instruction memory
- data memory
- program counter
- I/O bus
- top-level integration module

The final result is checked using simulation and conformance tests, comparing the design against a golden reference implementation.

## Repository structure

```text
.
├── README.md                 # project overview and usage guide
├── Makefile                  # main certification commands
├── CONTRIBUTING.md           # contribution and workflow guidance
├── rtl/                      # processor implementation
│   ├── alu.v
│   ├── control_unit.v
│   ├── data_memory.v
│   ├── dsd8_cpu.v
│   ├── dsd8_top.v
│   ├── dsd8_debug_top.v
│   ├── dsd8_debug_tap.v
│   ├── flags_reg.v
│   ├── instr_decoder.v
│   ├── instr_memory.v
│   ├── io_bus.v
│   ├── prog_counter.v
│   └── register_file.v
├── tb/                       # testbench files
│   ├── README.md
│   ├── tb_dsd8.v
│   ├── tb_alu_example.v
│   └── tb_debug_tap.v
├── sim/                      # peripheral models for simulation
│   └── peripherals.v
├── tools/                    # assembler and reference simulator
│   ├── dsd8asm.py
│   └── dsd8sim.py
├── tests/
│   ├── conformance/
│   └── README.md
├── scripts/
│   ├── install_hooks.sh
│   ├── lint.sh
│   ├── run_conformance.py
│   └── run_unit_tests.py
├── doc/                      # design and verification templates
├── .github/                  # CI workflows and project automation
├── githooks/                 # repo hooks
└── .gitignore
```

## Main files to work with

### RTL design files
The most important files are inside `rtl/`:

- `rtl/dsd8_cpu.v`
  - Main processor core
  - Connects the fetch, decode, execute, and writeback stages

- `rtl/prog_counter.v`
  - Tracks the current instruction address

- `rtl/instr_memory.v`
  - Stores machine code instructions

- `rtl/instr_decoder.v`
  - Decodes the instruction word and generates control signals

- `rtl/register_file.v`
  - Stores general-purpose CPU registers

- `rtl/alu.v`
  - Performs arithmetic and logic operations

- `rtl/flags_reg.v`
  - Tracks condition flags such as zero, carry, negative, and overflow

- `rtl/data_memory.v`
  - Implements memory storage for data instructions

- `rtl/control_unit.v`
  - Coordinates the CPU state machine and control signals

- `rtl/io_bus.v`
  - Handles I/O accesses for ports and peripherals

- `rtl/dsd8_top.v`
  - Top-level system integration
- `rtl/dsd8_debug_top.v` and `rtl/dsd8_debug_tap.v`
  - Optional TAP-based halt, step, breakpoint, status, register, and trace access

### Verification and reference files
- `tools/dsd8asm.py`
  - Assembles `.asm` programs into machine code

- `tools/dsd8sim.py`
  - Golden simulator used as the reference model

- `tb/tb_dsd8.v`
  - Official conformance harness used by the grading flow

- `scripts/run_conformance.py`
  - Runs the conformance pipeline

- `scripts/run_unit_tests.py`
  - Runs the unit tests for each module

- `Makefile`
  - Central entry point for lint, test, and conformance

## How the project works

The repository uses a standard digital-design validation flow:

1. Write assembly code in `tests/conformance/`
2. Assemble it using `tools/dsd8asm.py`
3. Simulate the correct program behavior with `tools/dsd8sim.py`
4. Compile your hardware design with Icarus Verilog
5. Run the simulation of the RTL design
6. Compare the generated execution trace with the golden trace
7. Fix mismatches until the design is correct

The 12 programs in `tests/conformance/` cover the two reference examples and directed corner cases for ALU flags, all conditional branches, shifts, data memory, board and unmapped I/O, I/O stalls, jumps, and flag preservation. Use the same harness with another implementation by replacing the RTL sources in the compile command or working tree.

To run the same checks against a classmate's RTL directory without
replacing your own files:

```bash
python scripts/run_conformance.py --rtl-dir ../classmate/rtl
```

## Typical workflow

### 1. Start with the specification and files
Read:
- `README.md`
- `tools/dsd8asm.py`
- `rtl/dsd8_cpu.v`
- `tb/README.md`

### 2. Understand the instruction set
The assembler defines how instructions are encoded. This is essential because the CPU must match the ISA exactly.

### 3. Run the tests
The ALU unit test checks directed corner cases and 10,000 deterministic operand pairs per ALU opcode. The debug TAP/CPU tests exercise scans, stepping, breakpoints, and trace access; the I/O test checks that requests remain stable until ready.

### 4. Run lint
```bash
make lint
```

### 5. Run unit tests
```bash
make test
```

### 6. Run conformance tests
```bash
make conformance
```

### 7. Generate and view a waveform
```bash
make waveform
gtkwave build/waveforms/sample01_multiply.vcd
```

By default, the waveform target runs `sample01_multiply` and writes a VCD
file under `build/waveforms/`. Choose another conformance program and output
path with `make waveform PROGRAM=case03_arithmetic_edges WAVEFORM=build/waveforms/arithmetic.vcd`.
The VCD includes the testbench and complete CPU hierarchy.
If GTKWave initially shows only `X` values over a tiny time interval, choose
**Zoom → Zoom Full** to display the complete simulation. The processor remains
in reset for the first 35 ns, so values before then may be uninitialized.

## Design concept

This project is a small CPU architecture with:
- 8-bit register operations
- instruction memory fetch
- decoder-driven control
- ALU-based calculation
- branch and comparison support
- memory accesses
- I/O communication through ports

The processor behaves like a simple educational microcontroller-like CPU, and the project is intended to teach both hardware design and verification discipline.

## Why this repository matters

This project is not just about writing Verilog. It teaches a full engineering workflow:
- design the hardware
- define the ISA and its encoding
- implement the modules
- validate behavior with tests
- compare to a golden model
- pass CI and conformance checks

This is the same mindset used in real digital hardware development: specification, implementation, verification, and certification.

## Debug add-on

The optional `dsd8_debug_top` exposes TCK/TMS/TDI/TDO without changing the frozen `dsd8_cpu` or `dsd8_top` interfaces. It supports single-step, run/halt, one PC breakpoint, IDCODE, status, register reads, and an eight-entry retire trace. Protocol details and scan-register bit fields are in [docs/built_in_debugger_novelty.md](docs/built_in_debugger_novelty.md).

This makes the processor more practical for debugging and demonstration while still keeping the main architecture intact.

## Quick start

```bash
git clone <repo-url>
cd dsd8-SSJ
make lint
make test
make conformance
```

## Notes

The public CPU and board-top interfaces remain unchanged for compatibility with the supplied harness. Data memory is initialized to zero, I/O requests hold their address and data until `io_ready`, and the retire trace reports one record per completed instruction.

## Summary

This project is a small microprocessor design challenge built around:
- Verilog implementation
- assembler and simulator tools
- unit tests and conformance verification
- CI-style validation workflow
- CPU design and debugging practice

The main focus is not only writing HDL, but proving it works under a strict comparison-based verification process.

---

This repository is intended for learning, experimentation, and project-based digital system design work.

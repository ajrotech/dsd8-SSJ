# tests/conformance/

`sample01_multiply.asm` and `sample02_popcount.asm` are the two fully
deterministic worked examples from the spec's Appendix B (B.1 and
B.2). This directory also includes `case10_unmapped_io.asm`.
The other directed cases are stored in `DSD_my_files/conformance/` and
`dsd8-SSJ/tests/conformance/` at the repository root. To run them together,
copy those assembly files into this directory in a temporary checkout.
The `case03` through `case12` programs add directed coverage for
arithmetic edges, all conditional branches, shifts, memory bounds and
zero initialization, register-indirect addressing, board and unmapped
I/O, the SLOW_ECHO ready handshake, flags preservation, and jumps.
Together these form a 12-program regression suite for the supplied
trace-comparison harness.

**These 12 local programs are not the official 40-program conformance
suite** (T01-T40, Section 8.4). They provide a reproducible local
regression set; instructors' additional programs can be added here and
the runner will discover them automatically. The local programs are for:

- exercising the pipeline end to end (assemble -> golden trace -> RTL
  simulation -> diff),
- checking boundary and handshake cases before the official suite,
- being a second sanity check on `tools/dsd8asm.py` and
  `tools/dsd8sim.py` themselves, independent of the appendix B.3
  (bubble sort, needs a preloaded data memory) and B.4 (UART echo,
  needs timed stimulus) examples this template does not attempt to
  reproduce.

When the instructor's real T01-T40 suite is distributed, drop its
`.asm` files (and, if supplied separately, its golden `.trace` files)
into this directory and `run_conformance.py` will pick them up
automatically -- no code changes needed.

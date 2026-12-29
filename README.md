# MAC-8

An 8-bit processor with a signed multiply-accumulate unit,
written in Verilog for Tiny Tapeout (IHP).

- 16 instructions, four registers
- 8x8 shift-and-add MAC with a 20-bit accumulator
- Saturating fixed-point readout and ReLU
- Program memory is off-chip

See [the documentation](docs/info.md) for the instruction set.
Design: `src/project.v`. Tests: `test/test.py`.

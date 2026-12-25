# MAC-8: a tiny CPU with a fixed-point multiply-accumulate unit

## How it works
8-bit accumulator A, registers r0-r3, 20-bit signed MAC accumulator (ACC), 8-bit PC.
Program memory is off-chip: the chip puts the PC on `uo_out`, and you return the
instruction on `ui_in` before the next clock edge. `uio` is the output port.

Instruction = `[7:4] opcode, [3:0] argument`. imm is signed, -8..7.

| Hex | Instruction | Effect |
|---|---|---|
| 00 | NOP | nothing |
| 1i | LDI imm | A = imm |
| 2i | LUI imm | A[7:4] = imm |
| 3i | ADDI imm | A += imm |
| 4r | ST r | r = A |
| 5r | LD r | A = r |
| 6r | ADD r | A += r |
| 7r | SUB r | A -= r |
| 8r | MAC r | ACC += A * r (signed, 9 clocks in total) |
| 90 | CLR | ACC = 0 |
| As | RDQ s | A = saturate(ACC >> 0, 4 or 8), s = 0, 1 or 2 |
| B0 | OUT | output = A |
| Ci | JNZ off | if A != 0, PC += off |
| Di | JMP off | PC += off |
| E0 | RELU | if A < 0, A = 0 |
| F0 | HALT | stay here |

Jump offsets count from the next instruction. PC stays put on HALT.
During MAC, `ui_in` is ignored for 8 clocks while PC already shows the next address.
ACC wraps if it overflows 20 bits (at least 31 full-scale products fit).

## How to test
Example, [3,-2,5] · [4,7,6] = 28:
`90 13 40 14 80 1E 40 17 80 15 40 16 80 A0 E0 B0 F0`

Simulate: `iverilog -g2012 -o sim src/project.v test/tb.v && vvp sim`

## External hardware
The demo board's microcontroller (or any MCU/FPGA) acting as program ROM.

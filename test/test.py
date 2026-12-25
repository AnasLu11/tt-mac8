import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge


async def run(dut, program, cycles=150):
    """Reset, then act as the program ROM and return the final output."""
    dut.rst_n.value = 0
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 5)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1
    for _ in range(cycles):
        pc = int(dut.uo_out.value)
        dut.ui_in.value = program[pc] if pc < len(program) else 0xF0
        await FallingEdge(dut.clk)
    return int(dut.uio_out.value)


def program(text):
    return list(bytes.fromhex(text))


@cocotb.test()
async def test_project(dut):
    cocotb.start_soon(Clock(dut.clk, 1, unit="us").start())
    dut.ena.value = 1
    dut.uio_in.value = 0

    cases = [
        ("dot product", "90 13 40 14 80 1E 40 17 80 15 40 16 80 A0 E0 B0 F0", 28),
        ("add and sub", "15 40 13 60 60 70 B0 F0", 8),
        ("countdown loop", "13 3F CE B0 F0", 0),
        ("jump skips", "15 D1 12 B0 F0", 5),
        ("positive saturation", "17 27 40 80 80 A0 B0 F0", 0x7F),
        ("negative saturation", "10 28 40 17 27 80 80 A0 B0 F0", 0x80),
    ]
    for name, code, expected in cases:
        got = await run(dut, program(code))
        assert got == expected, f"{name}: got {got}, expected {expected}"
    assert int(dut.uio_oe.value) == 0xFF

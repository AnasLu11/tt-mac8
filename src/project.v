/*
 * MAC-8: 8-bit accumulator CPU with a multi-cycle signed multiply-accumulate.
 * ui_in  = instruction from external program memory
 * uo_out = program counter (address of the instruction wanted)
 * uio    = 8-bit output port
 */
`default_nettype none

module tt_um_anas_mac8 (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
  localparam NOP=4'h0, LDI=4'h1, LUI=4'h2, ADDI=4'h3, ST=4'h4, LD=4'h5,
             ADD=4'h6, SUB=4'h7, MAC=4'h8, CLR=4'h9, RDQ=4'hA, OUT=4'hB,
             JNZ=4'hC, JMP=4'hD, RELU=4'hE, HALT=4'hF;

  wire [3:0] op  = ui_in[7:4];
  wire [3:0] arg = ui_in[3:0];
  wire [7:0] simm = {{4{arg[3]}}, arg};

  reg [7:0]  pc, a, out;
  reg [7:0]  r [0:3];
  reg [19:0] acc;            // 16-bit product + 4 guard bits
  reg [15:0] mcand;
  reg [7:0]  mplier;
  reg [2:0]  step;
  reg        busy;

  wire [7:0]  rs      = r[arg[1:0]];
  wire [19:0] partial = mplier[0] ? {{4{mcand[15]}}, mcand} : 20'd0;

  // Fixed-point readout: shift by 0, 4 or 8, then saturate to signed 8 bits
  wire signed [19:0] sacc = acc;
  wire signed [19:0] shifted = arg[1] ? (sacc >>> 8) :
                               arg[0] ? (sacc >>> 4) : sacc;
  wire fits = (shifted[19:7] == {13{shifted[19]}});
  wire [7:0] sat = fits ? shifted[7:0] : (shifted[19] ? 8'h80 : 8'h7F);

  integer i;
  always @(posedge clk) begin
    if (!rst_n) begin
      pc <= 0; a <= 0; out <= 0; acc <= 0;
      mcand <= 0; mplier <= 0; step <= 0; busy <= 0;
      for (i = 0; i < 4; i = i + 1) r[i] <= 0;
    end else if (busy) begin
      // Shift-and-add; bit 7 of a signed multiplier has negative weight
      acc    <= (step == 3'd7) ? acc - partial : acc + partial;
      mcand  <= mcand << 1;
      mplier <= mplier >> 1;
      step   <= step + 3'd1;
      if (step == 3'd7) busy <= 0;
    end else begin
      pc <= pc + 8'd1;
      case (op)
        LDI:  a <= simm;
        LUI:  a[7:4] <= arg;
        ADDI: a <= a + simm;
        ST:   r[arg[1:0]] <= a;
        LD:   a <= rs;
        ADD:  a <= a + rs;
        SUB:  a <= a - rs;
        MAC:  begin
          mcand <= {{8{a[7]}}, a};
          mplier <= rs;
          step <= 0;
          busy <= 1;
        end
        CLR:  acc <= 0;
        RDQ:  a <= sat;
        OUT:  out <= a;
        JNZ:  if (a != 0) pc <= pc + 8'd1 + simm;
        JMP:  pc <= pc + 8'd1 + simm;
        RELU: if (a[7]) a <= 0;
        HALT: pc <= pc;
        default: ;  // NOP
      endcase
    end
  end

  assign uo_out  = pc;
  assign uio_out = out;
  assign uio_oe  = 8'hFF;

  wire _unused = &{ena, uio_in, 1'b0};
endmodule

// Simple dual-port block RAM. One 48-bit word holds all three action values,
// so a single read is enough to take the max. Reads return the old word on a
// same-cycle write.
module q_table
  import ql_pkg::*;
(
  input  logic                clk,
  input  logic [STATEW-1:0]   raddr,
  output logic [3*W-1:0]      rdata,
  input  logic [2:0]          we,       // one enable per action
  input  logic [STATEW-1:0]   waddr,
  input  logic [3*W-1:0]      wdata
);
  (* ram_style = "block" *) logic [3*W-1:0] mem [0:(1<<STATEW)-1];

  always_ff @(posedge clk) begin
    rdata <= mem[raddr];
    if (we[0]) mem[waddr][0*W +: W] <= wdata[0*W +: W];
    if (we[1]) mem[waddr][1*W +: W] <= wdata[1*W +: W];
    if (we[2]) mem[waddr][2*W +: W] <= wdata[2*W +: W];
  end
endmodule

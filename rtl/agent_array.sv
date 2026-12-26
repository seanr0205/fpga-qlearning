// N independent learners with different seeds, for measuring throughput.
module agent_array
  import ql_pkg::*;
#(
  parameter int N = 8
)(
  input  logic          clk, rst, learn_en, explore_en,
  output logic [N-1:0]  step_done, gem_land, gem_hit
);
  for (genvar i = 0; i < N; i++) begin : g_agent
    /* verilator lint_off PINCONNECTEMPTY */
    agent_core #(.SEED(32'd2463534242 + 32'd7919 * i)) u (
      .clk, .rst, .step_en(1'b1), .learn_en, .explore_en,
      .game(), .ready(), .step_done(step_done[i]),
      .dbg_s(), .dbg_s2(), .dbg_a(), .dbg_r(), .dbg_q(),
      .ev_gem_land(gem_land[i]), .ev_gem_hit(gem_hit[i]), .ev_rock_land(), .ev_rock_hit());
    /* verilator lint_on PINCONNECTEMPTY */
  end
endmodule

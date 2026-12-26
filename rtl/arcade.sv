// Learner plus display on one clock. turbo=1 trains flat out; turbo=0 plays at a
// speed you can watch.
module arcade
  import ql_pkg::*;
#(
  parameter int FRAMES_PER_STEP = 8
)(
  input  logic       clk, rst, turbo, learn_en, explore_en,
  output logic       hsync, vsync, de, frame, step_done,
  output logic [9:0] hc, vc,
  output logic [7:0] red, green, blue
);
  game_t      game;
  logic       gh, rh, happy, ouch, tick;
  logic [7:0] cnt;

  assign tick = frame && (cnt == 8'(FRAMES_PER_STEP - 1));

  // Remember a slow tick until the agent is ready to use it.
  logic pending;
  always_ff @(posedge clk) begin
    if (rst) begin cnt <= '0; pending <= 1'b0; happy <= 1'b0; ouch <= 1'b0; end
    else begin
      if (frame) cnt <= tick ? '0 : cnt + 1'b1;
      if (tick) pending <= 1'b1;
      else if (step_done) pending <= 1'b0;
      if (step_done) begin happy <= gh; ouch <= rh; end
    end
  end

  /* verilator lint_off PINCONNECTEMPTY */
  agent_core u_agent (
    .clk, .rst, .step_en(turbo | pending), .learn_en, .explore_en, .game, .ready(), .step_done,
    .dbg_s(), .dbg_s2(), .dbg_a(), .dbg_r(), .dbg_q(),
    .ev_gem_land(), .ev_gem_hit(gh), .ev_rock_land(), .ev_rock_hit(rh));
  /* verilator lint_on PINCONNECTEMPTY */

  video u_video (.pclk(clk), .rst, .game, .happy, .ouch, .hsync, .vsync, .de, .frame,
                 .hc, .vc, .red, .green, .blue);
endmodule

// A complete learner: game, state encoder, Q table and update rule.
// Three clocks per step:
//   ACT     pick an action from the row we already hold
//   MOVE    step the game, start reading the next state's row
//   UPDATE  take its max, write Q(s,a), keep the row for the next ACT
module agent_core
  import ql_pkg::*;
#(
  parameter logic [31:0] SEED = 32'd2463534242
)(
  input  logic              clk, rst,
  input  logic              step_en,      // hold low to pause between steps
  input  logic              learn_en,
  input  logic              explore_en,
  output game_t             game,
  output logic              ready,        // high once the table has been initialised
  // one-clock pulse per finished step, with everything the testbench checks
  output logic              step_done,
  output logic [STATEW-1:0] dbg_s, dbg_s2,
  output act_t              dbg_a,
  output logic signed [1:0] dbg_r,
  output q_t                dbg_q,
  output logic              ev_gem_land, ev_gem_hit, ev_rock_land, ev_rock_hit
);
  typedef enum logic [2:0] {CLEAR, READ, LOAD, ACT, MOVE, UPDATE} st_t;
  st_t st;

  logic [STATEW-1:0] clr;
  logic [31:0]       rng;
  logic [3*W-1:0]    row, rdata, wdata, row_fwd;
  logic [STATEW-1:0] s, s2, s_enc, raddr, waddr;
  logic [2:0]        we;
  act_t              a, act_c, greedy_c;
  game_t             g_nxt;
  logic              gl, rl, gh, rh, gl_q, rl_q, gh_q, rh_q;
  logic signed [1:0] r;
  q_t                q_sa, q_max, q_new, n0, n1, n2;

  // xorshift32: a full-period generator that costs only XORs
  function automatic logic [31:0] xorshift(input logic [31:0] v);
    logic [31:0] t;
    t = v ^ (v << 13);
    t = t ^ (t >> 17);
    return t ^ (t << 5);
  endfunction

  policy u_policy (.row(row), .explore_en(explore_en), .rnd(rng[11:0]), .act(act_c), .greedy(greedy_c));

  game_env u_env (.cur(game), .act(a), .rnd_gem(rng[15:12]), .rnd_rock(rng[19:16]), .nxt(g_nxt),
                  .gem_land(gl), .rock_land(rl), .gem_hit(gh), .rock_hit(rh));

  // While moving, encode the state we are about to enter; otherwise the current one.
  state_encoder u_enc (.g(st == MOVE ? g_nxt : game), .s(s_enc));

  assign raddr = s_enc;
  q_table u_table (.clk(clk), .raddr(raddr), .rdata(rdata), .we(we), .waddr(waddr), .wdata(wdata));

  assign {n2, n1, n0} = rdata;
  assign q_sa  = q_t'(row >> (a * W));
  assign q_max = (n1 > n0) ? ((n2 > n1) ? n2 : n1) : ((n2 > n0) ? n2 : n0);
  q_update u_upd (.q_sa(q_sa), .q_next_max(q_max), .reward(r), .q_new(q_new));

  always_comb begin
    we    = 3'b000;
    waddr = s;
    wdata = {3{q_new}};
    if (st == CLEAR) begin
      we = 3'b111; waddr = clr; wdata = {3{Q_INIT}};
    end else if (st == UPDATE && learn_en) begin
      we = 3'b001 << a;
    end
    // If we stayed in the same state the RAM still returned the old row.
    row_fwd = rdata;
    if (learn_en && s2 == s) row_fwd[a*W +: W] = q_new;
  end

  assign ready     = (st != CLEAR);
  assign step_done = (st == UPDATE);
  assign dbg_s  = s;
  assign dbg_s2 = s2;
  assign dbg_a  = a;
  assign dbg_r  = r;
  assign dbg_q  = q_new;
  assign ev_gem_land  = step_done && gl_q;
  assign ev_gem_hit   = step_done && gh_q;
  assign ev_rock_land = step_done && rl_q;
  assign ev_rock_hit  = step_done && rh_q;

  always_ff @(posedge clk) begin
    if (rst) begin
      st <= CLEAR; clr <= '0; rng <= SEED; game <= GAME_RESET;
      row <= '0; s <= '0; s2 <= '0; a <= 2'd1; r <= '0;
      {gl_q, rl_q, gh_q, rh_q} <= '0;
    end else begin
      unique case (st)
        CLEAR: begin
          clr <= clr + 1'b1;
          if (&clr) st <= READ;
        end
        READ: st <= LOAD;
        LOAD: begin
          s <= s_enc; row <= rdata; st <= ACT;
        end
        ACT: if (step_en) begin
          a <= act_c; st <= MOVE;
        end
        MOVE: begin
          game <= g_nxt;
          s2   <= s_enc;
          r    <= $signed({1'b0, gh}) - $signed({1'b0, rh});
          {gl_q, rl_q, gh_q, rh_q} <= {gl, rl, gh, rh};
          rng  <= xorshift(rng);
          st   <= UPDATE;
        end
        UPDATE: begin
          row <= row_fwd; s <= s2; st <= ACT;
        end
        default: st <= CLEAR;
      endcase
    end
  end
endmodule

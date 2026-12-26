// Epsilon-greedy. Explores one step in 8 when enabled; ties go to the lowest action.
module policy
  import ql_pkg::*;
(
  input  logic [3*W-1:0] row,
  input  logic           explore_en,
  input  logic [11:0]    rnd,
  output act_t           act,
  output act_t           greedy
);
  q_t q0, q1, q2;
  assign {q2, q1, q0} = row;

  // floor(rnd8 * 3 / 256): a near-uniform 0..2 without a divider
  logic [9:0] times3;
  assign times3 = {2'b0, rnd[11:4]} + {1'b0, rnd[11:4], 1'b0};

  always_comb begin
    greedy = (q1 > q0) ? ((q2 > q1) ? 2'd2 : 2'd1) : ((q2 > q0) ? 2'd2 : 2'd0);
    act    = (explore_en && rnd[EPS_BITS-1:0] == '0) ? times3[9:8] : greedy;
  end
endmodule

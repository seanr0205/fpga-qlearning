// Q(s,a) += alpha * (r + gamma * max Q(s') - Q(s,a))
// alpha = 1/32 and gamma = 7/8, so there are no multipliers: gamma*m is
// m - m/8 and alpha is a rounded shift right by 5. The result saturates.
module q_update
  import ql_pkg::*;
(
  input  q_t                 q_sa,
  input  q_t                 q_next_max,
  input  logic signed [1:0]  reward,     // -1, 0 or +1
  output q_t                 q_new
);
  localparam int XW = W + 3;             // headroom for the sums
  localparam logic signed [XW-1:0] QMAX = XW'((1 << (W-1)) - 1);
  localparam logic signed [XW-1:0] QMIN = -XW'(1 << (W-1));

  logic signed [XW-1:0] r, m, target, td, sum;
  always_comb begin
    r      = XW'(reward) <<< FRAC;
    m      = XW'(q_next_max);
    target = r + (m - (m >>> 3));
    td     = target - XW'(q_sa);
    sum    = XW'(q_sa) + ((td + XW'(1 << (ALPHA_SHIFT-1))) >>> ALPHA_SHIFT);
    q_new  = (sum > QMAX) ? q_t'(QMAX) : (sum < QMIN) ? q_t'(QMIN) : q_t'(sum);
  end
endmodule

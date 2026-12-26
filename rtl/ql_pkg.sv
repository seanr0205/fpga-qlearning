// Shared types and constants.
package ql_pkg;
  localparam int COLS   = 16;   // board width in cells
  localparam int ROWS   = 12;   // board height in cells, player lives on the bottom row
  localparam int W      = 16;   // Q-value width
  localparam int FRAC   = 12;   // fraction bits in a Q-value
  localparam int STATEW = 11;   // 2048 states

  localparam int ALPHA_SHIFT = 5;    // learning rate 1/32
  localparam int EPS_BITS    = 3;    // explore one step in 8

  localparam logic signed [W-1:0] ONE = W'(1 << FRAC);

  // Every entry starts at +1, the best reward there is. Untried moves then look
  // attractive, which drives exploration for free. See docs/learning_curve.csv.
  localparam logic signed [W-1:0] Q_INIT = ONE;

  typedef logic signed [W-1:0] q_t;
  typedef logic [1:0]          act_t;    // 0 left, 1 stay, 2 right

  typedef struct packed {
    logic [3:0] px;        // player column
    logic [3:0] gx, gy;    // gem
    logic [3:0] rx, ry;    // rock
  } game_t;

  localparam game_t GAME_RESET = '{px: 4'd8, gx: 4'd3, gy: 4'd0, rx: 4'd11, ry: 4'd6};
endpackage

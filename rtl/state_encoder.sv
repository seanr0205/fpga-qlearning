// Squeezes the board into 11 bits:
//   gem offset (3) | rock offset (3) | rock closeness (2) | at a wall (2) | gem past halfway (1)
module state_encoder
  import ql_pkg::*;
(
  input  game_t             g,
  output logic [STATEW-1:0] s
);
  // Signed column distance clamped to -3..3, then shifted to 0..6.
  function automatic logic [2:0] offset(input logic [3:0] obj, input logic [3:0] me);
    logic signed [4:0] d;
    d = $signed({1'b0, obj}) - $signed({1'b0, me});
    if (d < -5'sd3)     d = -5'sd3;
    else if (d > 5'sd3) d = 5'sd3;
    d = d + 5'sd3;
    return d[2:0];
  endfunction

  logic [1:0] near, wall;
  always_comb begin
    near = (g.ry <= 4'd7) ? 2'd0 : (g.ry == 4'd8) ? 2'd1 : (g.ry == 4'd9) ? 2'd2 : 2'd3;
    wall = (g.px == 4'd0) ? 2'd1 : (g.px == 4'(COLS - 1)) ? 2'd2 : 2'd0;
    s    = {offset(g.gx, g.px), offset(g.rx, g.px), near, wall, g.gy >= 4'd6};
  end
endmodule

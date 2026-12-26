// One combinational step of the game: move the player, drop both objects a row,
// score whatever lands, and respawn it in a random column.
module game_env
  import ql_pkg::*;
(
  input  game_t       cur,
  input  act_t        act,
  input  logic [3:0]  rnd_gem, rnd_rock,
  output game_t       nxt,
  output logic        gem_land, rock_land,
  output logic        gem_hit,  rock_hit
);
  localparam logic [3:0] LAST_COL = 4'(COLS - 1);
  localparam logic [3:0] LAST_ROW = 4'(ROWS - 1);

  always_comb begin
    nxt = cur;
    if (act == 2'd0 && cur.px != 4'd0)     nxt.px = cur.px - 4'd1;
    if (act == 2'd2 && cur.px != LAST_COL) nxt.px = cur.px + 4'd1;

    gem_land  = (cur.gy + 4'd1 == LAST_ROW);
    rock_land = (cur.ry + 4'd1 == LAST_ROW);
    gem_hit   = gem_land  && (cur.gx == nxt.px);
    rock_hit  = rock_land && (cur.rx == nxt.px);

    nxt.gy = gem_land  ? 4'd0     : cur.gy + 4'd1;
    nxt.gx = gem_land  ? rnd_gem  : cur.gx;
    nxt.ry = rock_land ? 4'd0     : cur.ry + 4'd1;
    nxt.rx = rock_land ? rnd_rock : cur.rx;
  end
endmodule

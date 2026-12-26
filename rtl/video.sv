// 640x480 timing plus a renderer. Each cell is 40x40 pixels, so the 16x12 board
// fills the screen exactly. Output is parallel RGB with syncs.
module video
  import ql_pkg::*;
(
  input  logic       pclk, rst,          // 25 MHz pixel clock on a real display
  input  game_t      game,
  input  logic       happy, ouch,        // tint the player after a catch or a hit
  output logic       hsync, vsync, de, frame,
  output logic [9:0] hc, vc,
  output logic [7:0] red, green, blue
);
  always_ff @(posedge pclk) begin
    if (rst) begin hc <= '0; vc <= '0; end
    else if (hc == 10'd799) begin
      hc <= '0;
      vc <= (vc == 10'd524) ? '0 : vc + 1'b1;
    end else hc <= hc + 1'b1;
  end
  assign hsync = ~(hc >= 10'd656 && hc < 10'd752);
  assign vsync = ~(vc >= 10'd490 && vc < 10'd492);
  assign de    = (hc < 10'd640) && (vc < 10'd480);
  assign frame = (hc == 10'd0) && (vc == 10'd480);

  // Pixel position measured from the centre of an object's cell.
  function automatic logic signed [10:0] from_centre(input logic [9:0] p, input logic [3:0] cell_i);
    return $signed({1'b0, p}) - $signed({1'b0, 10'(cell_i) * 10'd40 + 10'd20});
  endfunction
  function automatic logic [10:0] mag(input logic signed [10:0] v);
    return v[10] ? 11'(-v) : 11'(v);
  endfunction

  logic [10:0] gdx, gdy, rdx, rdy, pdx, pdy;
  logic        on_gem, on_shine, on_rock, on_player, on_grid;
  always_comb begin
    gdx = mag(from_centre(hc, game.gx)); gdy = mag(from_centre(vc, game.gy));
    rdx = mag(from_centre(hc, game.rx)); rdy = mag(from_centre(vc, game.ry));
    pdx = mag(from_centre(hc, game.px)); pdy = mag(from_centre(vc, 4'(ROWS - 1)));
    on_gem    = (gdx + gdy) < 11'd16;                                   // diamond
    on_shine  = (gdx + gdy) < 11'd7;
    on_rock   = (rdx < 11'd15) && (rdy < 11'd15) && (rdx + rdy < 11'd22); // octagon
    on_player = (pdx < 11'd18) && (pdy < 11'd12) && !(pdx < 11'd12 && pdy < 11'd5 );
    on_grid   = (hc % 10'd40 == 0) || (vc % 10'd40 == 0);

    {red, green, blue} = 24'h10141f;
    if (on_grid)   {red, green, blue} = 24'h1a2030;
    if (on_rock)   {red, green, blue} = 24'h9a6b52;
    if (on_gem)    {red, green, blue} = 24'h28c7b7;
    if (on_shine)  {red, green, blue} = 24'hc9fff6;
    if (on_player) {red, green, blue} = ouch ? 24'hff5a4d : happy ? 24'hffe066 : 24'he8ecf5;
    if (!de)       {red, green, blue} = 24'h0;
  end
endmodule

// Integer reference model. The RTL must match this bit for bit, every step.
#pragma once
#include <cstdint>

template <int FRAC = 12, int INIT = 1 << FRAC>
struct Golden {
  int px, gx, gy, rx, ry;
  uint32_t rng;
  int16_t q[2048][3];
  // results of the last step
  int s, a, r, s2; int16_t q_new;
  bool gem_land, gem_hit, rock_land, rock_hit;

  explicit Golden(uint32_t seed = 2463534242u) { reset(seed); }
  void reset(uint32_t seed) {
    px = 8; gx = 3; gy = 0; rx = 11; ry = 6; rng = seed;
    for (auto &row : q) for (auto &v : row) v = INIT;
  }
  static int clamp3(int v) { return v < -3 ? -3 : v > 3 ? 3 : v; }
  int encode() const {
    int near = ry <= 7 ? 0 : ry >= 10 ? 3 : ry - 7;
    int wall = px == 0 ? 1 : px == 15 ? 2 : 0;
    return (clamp3(gx - px) + 3) << 8 | (clamp3(rx - px) + 3) << 5 | near << 3 | wall << 1 | (gy >= 6);
  }
  static int argmax(const int16_t *v) {
    int b = 0;
    if (v[1] > v[b]) b = 1;
    if (v[2] > v[b]) b = 2;
    return b;
  }
  void step(bool learn, bool explore) {
    s = encode();
    uint32_t u = rng;
    a = argmax(q[s]);
    if (explore && (u & 7) == 0) a = ((u >> 4 & 255) * 3) >> 8;
    if (a == 0 && px > 0) px--;
    if (a == 2 && px < 15) px++;
    gem_land = ++gy == 11;  gem_hit = gem_land && gx == px;
    rock_land = ++ry == 11; rock_hit = rock_land && rx == px;
    if (gem_land)  { gy = 0; gx = u >> 12 & 15; }
    if (rock_land) { ry = 0; rx = u >> 16 & 15; }
    r = int(gem_hit) - int(rock_hit);
    s2 = encode();
    int m = q[s2][argmax(q[s2])];
    int td = r * (1 << FRAC) + (m - (m >> 3)) - q[s][a];
    int v = q[s][a] + ((td + 16) >> 5);
    q_new = int16_t(v > 32767 ? 32767 : v < -32768 ? -32768 : v);
    if (learn) q[s][a] = q_new;
    rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5;
  }
};

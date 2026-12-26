// Learning curves: fixed point at two precisions against a float version, several seeds.
#include "golden.h"
#include <chrono>
#include <cstdio>
#include <cstring>
#include <vector>
#include <cmath>

struct Score { double gem, rock; };

template <class M> Score evaluate(M m, long n = 1000000) {   // by value: training state is untouched
  long gd = 0, gh = 0, rd = 0, rh = 0;
  for (long i = 0; i < n; i++) { m.step(false, false); gd += m.gem_land; gh += m.gem_hit; rd += m.rock_land; rh += m.rock_hit; }
  return {100.0 * gh / gd, 100.0 * rh / rd};
}

struct FloatAgent : Golden<12> {
  std::vector<float> f = std::vector<float>(2048 * 3, 1.f);
  using Golden<12>::Golden;
  int am(int st) const { const float *v = &f[st * 3]; int b = 0; if (v[1] > v[b]) b = 1; if (v[2] > v[b]) b = 2; return b; }
  void step(bool learn, bool explore) {
    int st = encode(), g = am(st);
    int16_t keep[3]; std::memcpy(keep, q[st], sizeof keep);
    q[st][0] = q[st][1] = q[st][2] = 0; q[st][g] = 1;         // steer the shared game code
    Golden<12>::step(false, explore);
    std::memcpy(q[st], keep, sizeof keep);
    if (learn) { float &x = f[st * 3 + a]; x += (r + 0.875f * f[s2 * 3 + am(s2)] - x) / 32.f; }
  }
};

template <class M> void curve(const char *name) {
  const uint32_t seeds[] = {2463534242u, 1u, 77777u, 123456789u, 3141592653u};
  const long marks[] = {100000, 1000000, 3000000, 10000000, 30000000};
  double g[5][5], k[5][5];
  for (int i = 0; i < 5; i++) {
    M m(seeds[i]); long done = 0;
    for (int j = 0; j < 5; j++) {
      for (; done < marks[j]; done++) m.step(true, true);
      Score s = evaluate(m); g[j][i] = s.gem; k[j][i] = s.rock;
    }
  }
  for (int j = 0; j < 5; j++) {
    double a = 0, b = 0, lo = 1e9, hi = -1e9;
    for (int i = 0; i < 5; i++) { a += g[j][i] / 5; b += k[j][i] / 5; lo = std::fmin(lo, g[j][i]); hi = std::fmax(hi, g[j][i]); }
    printf("%s,%ld,%.1f,%.1f,%.1f,%.2f\n", name, marks[j], a, lo, hi, b);
  }
}

int main() {
  puts("version,steps,gems_caught_mean,gems_min,gems_max,rocks_hit_mean");
  { // a player that moves at random
    Golden<12> m; uint32_t z = 99; long gd = 0, gh = 0, rd = 0, rh = 0;
    for (long i = 0; i < 2000000; i++) {
      z ^= z << 13; z ^= z >> 17; z ^= z << 5;
      int a = z % 3, st = m.encode(); m.q[st][0] = m.q[st][1] = m.q[st][2] = 0; m.q[st][a] = 1;
      m.step(false, false); gd += m.gem_land; gh += m.gem_hit; rd += m.rock_land; rh += m.rock_hit;
    }
    printf("random,0,%.1f,,,%.2f\n", 100.0 * gh / gd, 100.0 * rh / rd);
  }
  curve<FloatAgent>("float32");
  curve<Golden<12>>("fixed_12_fraction_bits");
  curve<Golden<8>>("fixed_8_fraction_bits");
  curve<Golden<12, 0>>("fixed_12_start_at_zero");
  Golden<12> m; auto t = std::chrono::steady_clock::now();
  for (long i = 0; i < 100000000; i++) m.step(true, true);
  double sec = std::chrono::duration<double>(std::chrono::steady_clock::now() - t).count();
  fprintf(stderr, "C++ on one CPU core: %.0f million steps/s\n", 100 / sec);
}

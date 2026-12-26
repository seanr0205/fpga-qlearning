// Runs the RTL beside the golden model and compares every learning step.
#include "Vagent_core.h"
#include "verilated.h"
#include "../model/golden.h"
#include <cstdio>
#include <cstdlib>

int main(int argc, char **argv) {
  const long steps = argc > 1 ? atol(argv[1]) : 1000000;
  const long eval  = argc > 2 ? atol(argv[2]) : 200000;
  VerilatedContext ctx; Vagent_core d(&ctx);
  Golden<12> g;
  long clocks = 0;
  auto tick = [&] { d.clk = 0; d.eval(); d.clk = 1; d.eval(); clocks++; };

  d.rst = 1; d.step_en = 1; d.learn_en = 1; d.explore_en = 1; tick(); tick(); d.rst = 0;
  long n = 0, first = 0, last = 0, gl = 0, gh = 0, rl = 0, rh = 0;
  srand(1);
  while (n < steps + eval) {
    bool training = n < steps;
    d.learn_en = d.explore_en = training;
    // Now and then stall the agent, to prove that pausing changes nothing.
    d.step_en = !(n < 20000 && rand() % 4 == 0);
    d.clk = 0; d.eval();
    if (d.step_done) {
      g.step(training, training);
      bool ok = d.dbg_s == g.s && d.dbg_a == g.a && d.dbg_s2 == g.s2 && (int16_t)d.dbg_q == g.q_new &&
                ((int)(d.dbg_r << 30) >> 30) == g.r && d.ev_gem_hit == g.gem_hit && d.ev_rock_hit == g.rock_hit;
      if (!ok) {
        printf("MISMATCH at step %ld: rtl s=%d a=%d s2=%d q=%d | model s=%d a=%d s2=%d q=%d\n", n,
               d.dbg_s, d.dbg_a, d.dbg_s2, (int16_t)d.dbg_q, g.s, g.a, g.s2, g.q_new);
        return 1;
      }
      if (n == 20000) first = clocks;
      if (n == steps + eval - 1) last = clocks;
      if (!training) { gl += g.gem_land; gh += g.gem_hit; rl += g.rock_land; rh += g.rock_hit; }
      n++;
    }
    d.clk = 1; d.eval(); clocks++;
  }
  printf("PASS: %ld steps identical to the golden model\n", n);
  printf("clocks per step: %.3f\n", double(last - first) / (n - 1 - 20000));
  printf("after %ld training steps: gems caught %.1f%%, rocks hit %.2f%%\n", steps, 100.0 * gh / gl, 100.0 * rh / rl);
}

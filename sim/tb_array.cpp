// Counts steps per clock for the parallel version.
#include "Vagent_array.h"
#include "verilated.h"
#include <cstdio>
int main() {
  VerilatedContext ctx; Vagent_array d(&ctx);
  auto tick = [&] { d.clk = 0; d.eval(); d.clk = 1; d.eval(); };
  d.rst = 1; d.learn_en = d.explore_en = 1; tick(); tick(); d.rst = 0;
  for (int i = 0; i < 2060; i++) tick();
  long n = 0; const long clocks = 300000;
  for (long i = 0; i < clocks; i++) { d.clk = 0; d.eval(); n += __builtin_popcount(d.step_done); d.clk = 1; d.eval(); }
  printf("%d agents: %.3f learning steps per clock\n", 8, double(n) / clocks);
}

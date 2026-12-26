// Trains in turbo, switches to watch mode, and saves what the display would show.
#include "Varcade.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>
int main(int argc, char **argv) {
  const long train = argc > 1 ? atol(argv[1]) : 3000000;
  const int frames = argc > 2 ? atoi(argv[2]) : 44;
  const std::string out = argc > 3 ? argv[3] : "build/frames";
  VerilatedContext ctx; Varcade d(&ctx);
  auto tick = [&] { d.clk = 0; d.eval(); d.clk = 1; d.eval(); };
  d.rst = 1; d.turbo = 1; d.learn_en = d.explore_en = 1; tick(); tick(); d.rst = 0;
  for (long n = 0; n < train;) { d.clk = 0; d.eval(); n += d.step_done; d.clk = 1; d.eval(); }
  d.turbo = d.learn_en = d.explore_en = 0;
  std::vector<unsigned char> px(640 * 480 * 3);
  long visible = 0;
  while (!d.frame) tick();
  for (int f = 0; f < frames; f++) {
    do {
      d.clk = 0; d.eval();
      if (d.de) { unsigned char *p = &px[(d.vc * 640 + d.hc) * 3]; p[0] = d.red; p[1] = d.green; p[2] = d.blue; visible++; }
      d.clk = 1; d.eval(); d.clk = 0; d.eval();
    } while (!d.frame);
    char name[256]; snprintf(name, sizeof name, "%s/f%03d.ppm", out.c_str(), f);
    FILE *o = fopen(name, "wb"); if (!o) { perror(name); return 1; }
    fprintf(o, "P6 640 480 255\n"); fwrite(px.data(), 1, px.size(), o); fclose(o);
  }
  bool ok = visible == 640L * 480 * frames;
  printf("%s: %ld visible pixels per frame\n", ok ? "PASS" : "FAIL", visible / frames);
  return !ok;
}

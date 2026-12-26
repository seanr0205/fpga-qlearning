# Q-learning in hardware

A reinforcement-learning agent written in SystemVerilog. It learns a small arcade game from scratch: catch the gems, dodge the rocks. The game, the learner and the display logic are all in the design, with no processor and no multipliers.

![The trained agent catching gems](docs/trained_agent.gif)

*Frames rendered by the RTL in simulation, after 1.5 million training steps.*

## Results

| | Gems caught | Rocks hit |
|---|---|---|
| Random play | 6.2% | 6.3% |
| RTL after 1M steps | 91.2% | 0.03% |
| RTL after 10M steps | 92.7% | 0.00% |

- **Checked step by step.** The RTL matches an integer C++ model on state, action, reward and updated Q-value for 10.2 million steps in a row, including random stalls.
- **3 clocks per learning step.** Eight agents in parallel sustain 2.67 steps per clock.
- **Small.** Yosys estimates about 440 LUTs, 144 flip-flops, 3 block RAMs and 0 DSPs for one agent on a Xilinx 7-series part.

## Status

Simulation only so far. It has not been run on a board, and I have not closed timing in Vivado, so the table above says nothing about clock speed. At 100 MHz one agent would do 33 million steps per second and eight would do 267 million. For comparison, the C++ model runs at about 75 million per second on one CPU core, so a single agent would lose to a CPU and the parallel version is the interesting one.

Next: HDMI output and board bring-up on a Spartan-7 Urbana board, then real timing and power numbers.

## How it works

```
 ACT     pick an action from the row already held (epsilon-greedy)
 MOVE    step the game, start reading the next state's row
 UPDATE  take its max, write Q(s,a), forward the row to the next ACT
```

- **State, 11 bits:** gem offset (3), rock offset (3), rock closeness (2), at a wall (2), gem past halfway (1).
- **Q table:** one 48-bit word per state holds all three action values, so one read gives the max.
- **No multipliers:** the learning rate is 1/32 and the discount is 7/8, so the update is shifts and adds.
- **Same-state hazard:** when a step ends in the state it started in, the block RAM returns the old row. The new value is forwarded instead.

## Two design choices that mattered

Average gems caught over five seeds (`docs/learning_curve.csv`):

| Training steps | Float | 12 fraction bits | 8 fraction bits | 12 bits, table starts at 0 |
|---|---|---|---|---|
| 100k | 74.0% | 78.0% | 24.2% | 29.2% |
| 1M | 91.9% | 91.3% | 21.9% | 75.7% |
| 10M | 92.8% | 92.8% | 21.7% | 92.7% |

1. **Start the table at +1, not 0.** Untried moves look attractive, so the agent explores on its own. In hardware this is one constant in the clear loop.
2. **Keep 12 fraction bits.** With 8, small updates round to zero and learning stalls. The word stays 16 bits either way.

The agent levels off near 93%. The state only records how far away the gem is up to 3 columns, and a gem that spawns more than 11 columns away cannot be reached in time.

## Run it

Needs Verilator 5 and a C++17 compiler.

```
make test                  # lint, lockstep check, throughput, display
make lockstep STEPS=10000000
make curve                 # regenerate the learning curves
make synth                 # resource estimate, needs sv2v and yosys
```

| Path | What it is |
|---|---|
| `rtl/agent_core.sv` | The learner: control, table, update, policy |
| `rtl/game_env.sv`, `rtl/state_encoder.sv` | The game and its 11-bit state |
| `rtl/video.sv`, `rtl/arcade.sv` | 640x480 renderer and a playable top level |
| `model/golden.h` | Integer reference model |
| `sim/` | Verilator testbenches |

Built with Claude as a coding assistant.

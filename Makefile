RTL  := rtl/ql_pkg.sv $(filter-out rtl/ql_pkg.sv,$(wildcard rtl/*.sv))
VFLAGS := -Wall -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM -O3 --x-assign fast --cc --exe --build -CFLAGS "-O2 -std=c++17"
STEPS ?= 1000000

YOSYS ?= yosys
.PHONY: test lockstep array video curve lint synth clean
test: lint lockstep array video

lint:
	verilator --lint-only -Wall -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM --top-module arcade $(RTL)
	verilator --lint-only -Wall -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM --top-module agent_array $(RTL)

lockstep:            ## RTL against the golden model, every step
	mkdir -p build
	verilator $(VFLAGS) --Mdir build/agent --top-module agent_core $(RTL) $(CURDIR)/sim/tb_agent.cpp
	./build/agent/Vagent_core $(STEPS)

array:               ## throughput of 8 agents
	mkdir -p build
	verilator $(VFLAGS) --Mdir build/array --top-module agent_array $(RTL) $(CURDIR)/sim/tb_array.cpp
	./build/array/Vagent_array

video:               ## render a few display frames to build/frames
	mkdir -p build/frames
	verilator $(VFLAGS) -GFRAMES_PER_STEP=1 --Mdir build/video --top-module arcade $(RTL) $(CURDIR)/sim/tb_video.cpp
	./build/video/Varcade 300000 3

curve:               ## learning curves from the C++ model
	mkdir -p build
	g++ -O3 -march=native -std=c++17 model/train.cpp -o build/train
	./build/train | tee docs/learning_curve.csv

synth:               ## resource estimate; pip install yowasp-yosys, then YOSYS=yowasp-yosys
	mkdir -p build
	sv2v rtl/ql_pkg.sv rtl/game_env.sv rtl/state_encoder.sv rtl/q_table.sv rtl/q_update.sv rtl/policy.sv rtl/agent_core.sv > build/agent_core.v
	$(YOSYS) -q -s sim/synth.ys

clean:
	rm -rf build

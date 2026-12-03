# make -C syn <target> N=8     (run from repo root:  make -f syn/Makefile ...  or  cd syn && make ...)
# Needs syn/config.mk:  LIB_SRC (.lib), LIB_DB (.db), CELLS_V (cell Verilog models), optional SIM_DEFS
-include config.mk
N ?= 8
ROOT  := $(abspath ..)
OUT   := $(CURDIR)/build/N$(N)
RTL   := $(ROOT)/rtl/scan_chain.sv
SDC   := $(CURDIR)/constraints/scan_chain.sdc
export N OUT RTL SDC LIB_SRC LIB_DB CELLS_V
.PHONY: db base scan gate atpg clean

db:
	mkdir -p $(dir $(LIB_DB)) && grep -c test_cell $(LIB_SRC) || true
	lc_shell -f tcl/lib2db.tcl
base:
	mkdir -p $(OUT) && cd $(ROOT) && dc_shell -f syn/tcl/baseline.tcl | tee $(OUT)/base.log
scan:
	mkdir -p $(OUT) && cd $(ROOT) && dc_shell -f syn/tcl/scan.tcl | tee $(OUT)/scan.log
gate:
	mkdir -p $(OUT) && sed 's/module scan_chain/module scan_chain_ref/' $(RTL) > $(OUT)/scan_chain_ref.sv
	cd $(OUT) && vcs -full64 -sverilog -timescale=1ns/1ps +define+SCAN_LEN=$(N) $(SIM_DEFS) $(CELLS_V) \
	  scan_netlist.v scan_chain_ref.sv $(ROOT)/tb/gate/tb_gate_scan.sv -top tb_gate_scan -o simv_gate && ./simv_gate | tee gate.log
atpg:
	cd $(ROOT) && tmax -shell -f syn/tcl/atpg.tcl | tee $(OUT)/atpg.log
clean:
	rm -rf build


# Run from repo root: make -C tb/uvm/scan test N=8     (VCS + UVM 1.2)
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c

VCS ?= vcs
N   ?= 8
ROOT  := $(abspath ../../..)
BUILD := $(CURDIR)/build

.PHONY: all test clean
all: test

test:
	mkdir -p $(BUILD)
	cd $(BUILD) && $(VCS) -full64 -sverilog -ntb_opts uvm-1.2 -cm group -timescale=1ns/1ps \
		+define+SCAN_LEN=$(N) +incdir+$(CURDIR) \
		$(ROOT)/rtl/scan_chain.sv $(CURDIR)/scan_if.sv $(CURDIR)/scan_pkg.sv $(CURDIR)/tb_top.sv \
		-top tb_top -o simv
	cd $(BUILD) && ./simv -cm group +UVM_VERBOSITY=UVM_LOW | tee run.log

clean:
	rm -rf $(BUILD)

.DEFAULT_GOAL := all

VCS ?= vcs
N ?= 8
WIDTHS ?= 1 2 8 16 32 64

.PHONY: all simple cascade sva sva-regression \
        uvm-hw regression ci clean

all: simple cascade sva

simple:
	$(MAKE) -C sim simple VCS=$(VCS)

cascade:
	$(MAKE) -C sim cascade VCS=$(VCS)

sva:
	$(MAKE) -C tb/sva test N=$(N) VCS=$(VCS)

sva-regression:
	@set -e; for n in $(WIDTHS); do \
		$(MAKE) sva N=$$n; \
	done

uvm-hw:
	$(MAKE) -C sim uvm-hw VCS=$(VCS)

regression: simple cascade sva-regression uvm-hw

ci:
	mkdir -p build
	iverilog -g2012 -s tb_scan_chain \
		-o build/simple.vvp \
		rtl/scan_chain.sv tb/tb_scan_chain.sv
	vvp build/simple.vvp
	iverilog -g2012 -s tb_scan_chain_cascade \
		-o build/cascade.vvp \
		rtl/scan_chain.sv tb/tb_scan_chain_cascade.sv
	vvp build/cascade.vvp

clean:
	$(MAKE) -C sim clean
	$(MAKE) -C tb/sva clean
	rm -rf build

CASCADE_WIDTHS ?= 1 2 3 8 16
CASCADE_COUNTS ?= 1 2 4 5 8

.PHONY: cascade-param
cascade-param:
	@mkdir -p build
	@set -e; for n in $(CASCADE_WIDTHS); do \
	    for c in $(CASCADE_COUNTS); do \
	        iverilog -g2012 -s tb_scan_chain_cascade_param \
	            -Ptb_scan_chain_cascade_param.N=$$n \
	            -Ptb_scan_chain_cascade_param.NUM_CHAINS=$$c \
	            -o build/cascade_param.vvp \
	            rtl/scan_chain.sv \
	            rtl/scan_chain_cascade.sv \
	            tb/tb_scan_chain_cascade_param.sv; \
	        vvp build/cascade_param.vvp; \
	    done; \
	done
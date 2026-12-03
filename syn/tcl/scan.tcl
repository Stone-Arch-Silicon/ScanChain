# DFT ports are named test_* because the design already has functional scan_en/scan_in/scan_out.
source syn/tcl/setup.tcl
load_design
set_scan_configuration -style multiplexed_flip_flop -chain_count 1
set_dft_signal -view existing_dft -type ScanClock -port clk -timing {45 55}
set_dft_signal -view existing_dft -type Reset -port rst_n -active_state 0
set_dft_signal -view spec -type ScanEnable -port test_se -active_state 1 -create_port test_se
set_scan_path chain0 -scan_data_in test_si -scan_data_out test_so -create_dedicated_scan_ports true
create_test_protocol
compile_ultra -scan
dft_drc -verbose      > $OUT/dft_drc_pre.rpt
preview_dft -show all > $OUT/preview_dft.rpt
insert_dft
compile_ultra -scan -incremental
dft_drc -verbose      > $OUT/dft_drc_post.rpt
report_scan_path -view existing_dft -chain all > $OUT/scan_chains.rpt
report_scan_path -view existing_dft -cell all  > $OUT/scan_cells.rpt
report_area   > $OUT/scan_area.rpt
report_timing > $OUT/scan_timing.rpt
report_qor    > $OUT/scan_qor.rpt
write -format verilog -hierarchy -output $OUT/scan_netlist.v
write_test_protocol -output $OUT/scan.spf
exit

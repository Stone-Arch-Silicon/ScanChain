`timescale 1ns/1ps
`include "uvm_macros.svh"
`include "scan_defs.svh"

module tb_top;
    import uvm_pkg::*;
    import scan_pkg::*;

    logic clk = 1'b0;
    always #5 clk = ~clk;

    scan_if vif (clk);

    scan_chain #(.N(`SCAN_LEN)) dut (
        .clk      (clk),
        .rst_n    (vif.rst_n),
        .scan_en  (vif.scan_en),
        .scan_in  (vif.scan_in),
        .data_in  (vif.data_in),
        .data_out (vif.data_out),
        .scan_out (vif.scan_out)
    );

    initial begin
        uvm_config_db#(virtual scan_if)::set(null, "*", "vif", vif);
        run_test("scan_test");
    end
endmodule

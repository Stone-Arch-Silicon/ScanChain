`include "scan_defs.svh"
// Plain interface: TB drives inputs on negedge clk, monitor samples on posedge clk (no clocking blocks, no races).
interface scan_if (input logic clk);
    logic                   rst_n, scan_en, scan_in;
    logic [`SCAN_LEN-1:0]   data_in, data_out;
    logic                   scan_out;
endinterface

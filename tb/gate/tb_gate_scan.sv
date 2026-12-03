// Gate-level check of the DFT netlist: (1) test_se=0 -> matches RTL cycle-by-cycle, (2) test_se=1 -> chain flush.
`timescale 1ns/1ps
`ifndef SCAN_LEN
`define SCAN_LEN 8
`endif
module tb_gate_scan;
    localparam int N = `SCAN_LEN;
    logic clk = 0, rst_n = 0, scan_en = 0, scan_in = 0, test_se = 0, test_si = 0;
    logic [N-1:0] data_in = '0;
    wire  [N-1:0] g_out, r_out;
    wire g_sc, r_sc, test_so;
    int errs = 0, k;
    logic hist [0:4095];

    scan_chain gate (.clk(clk), .rst_n(rst_n), .scan_en(scan_en), .scan_in(scan_in), .data_in(data_in),
                     .data_out(g_out), .scan_out(g_sc), .test_se(test_se), .test_si(test_si), .test_so(test_so));
    scan_chain_ref #(.N(N)) rtl (.clk(clk), .rst_n(rst_n), .scan_en(scan_en), .scan_in(scan_in), .data_in(data_in),
                     .data_out(r_out), .scan_out(r_sc));
    always #5 clk = ~clk;

    initial begin
        // phase 1: functional mode vs RTL
        repeat (3) @(negedge clk);
        rst_n = 1;
        for (k = 0; k < 2000; k++) begin
            if (k > 2 && ({g_out, g_sc} !== {r_out, r_sc})) begin
                errs++; if (errs < 10) $display("FUNC MISMATCH k=%0d gate=%h/%b rtl=%h/%b", k, g_out, g_sc, r_out, r_sc);
            end
            rst_n = ($urandom_range(0, 49) != 0);
            scan_en = $urandom_range(0, 1); scan_in = $urandom_range(0, 1);
            data_in = N'($urandom);
            @(negedge clk);
        end
        // phase 2: scan-chain flush (test_so must equal test_si delayed by N)
        test_se = 1; rst_n = 1;
        for (k = 0; k < N + 256; k++) begin
            if (k >= N && test_so !== hist[k-N]) begin
                errs++; if (errs < 10) $display("FLUSH MISMATCH k=%0d", k);
            end
            hist[k] = $urandom_range(0, 1); test_si = hist[k];
            @(negedge clk);
        end
        if (errs == 0) $display("PASS: gate-level functional + scan flush, N=%0d", N);
        else           $display("FAIL: %0d errors", errs);
        $finish;
    end
endmodule

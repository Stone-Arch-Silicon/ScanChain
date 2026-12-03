`timescale 1ns/1ps

module tb_scan_chain_cascade_param #(
    parameter int N = 8,
    parameter int NUM_CHAINS = 4
);
    localparam int TOTAL_BITS = N * NUM_CHAINS;

    logic clk = 0;
    logic rst_n = 1;
    logic scan_en = 0;
    logic scan_in = 0;
    logic [TOTAL_BITS-1:0] data_in = '0;
    wire [TOTAL_BITS-1:0] data_out;
    wire scan_out;
    logic [TOTAL_BITS-1:0] expected;
    logic [TOTAL_BITS-1:0] pattern;
    int checks = 0;

    always #5 clk = ~clk;

    scan_chain_cascade #(.N(N), .NUM_CHAINS(NUM_CHAINS)) dut (
        .clk(clk), .rst_n(rst_n), .scan_en(scan_en), .scan_in(scan_in),
        .data_in(data_in), .data_out(data_out), .scan_out(scan_out)
    );

    task automatic check(input string test_name);
        checks++;
        if (data_out !== expected || scan_out !== expected[TOTAL_BITS-1])
            $fatal(1, "%s: expected=%h actual=%h scan_out=%b", test_name,
                   expected, data_out, scan_out);
    endtask

    task automatic clock_step(input string test_name);
        @(posedge clk);
        #1;
        if (!rst_n)
            expected = '0;
        else if (scan_en)
            expected = (expected << 1) | TOTAL_BITS'(scan_in);
        else
            expected = data_in;
        check(test_name);
        @(negedge clk);
    endtask

    initial begin
        expected = '0;

        // Asynchronous reset without waiting for a rising clock edge.
        #2;
        rst_n = 0;
        #1;
        check("async reset");
        @(negedge clk);
        rst_n = 1;

        // Functional mode: each individual parallel bit is loaded.
        scan_en = 0;
        for (int k = 0; k < TOTAL_BITS; k++) data_in[k] = k % 2;
        clock_step("functional load");

        // Scan mode: shift a width-independent deterministic pattern.
        for (int k = 0; k < TOTAL_BITS; k++) pattern[k] = ((k*7 + k/3) % 2);
        scan_en = 1;
        for (int k = TOTAL_BITS-1; k >= 0; k--) begin
            scan_in = pattern[k];
            clock_step("scan in");
        end
        if (data_out !== pattern)
            $fatal(1, "complete serial pattern mismatch");

        // Shift out and verify the current MSB before the next clock.
        for (int k = TOTAL_BITS-1; k >= 0; k--) begin
            if (scan_out !== pattern[k])
                $fatal(1, "serial output mismatch bit=%0d", k);
            scan_in = 0;
            clock_step("scan out");
        end

        // Switching scan_en must not update state until the next clock.
        scan_en = 0;
        data_in = '1;
        #1;
        check("mode switch before clock");
        clock_step("functional restore");

        // Assert reset between edges after activity.
        #1;
        rst_n = 0;
        expected = '0;
        #1;
        check("async reset after activity");

        $display("PASS: N=%0d NUM_CHAINS=%0d TOTAL_BITS=%0d checks=%0d",
                 N, NUM_CHAINS, TOTAL_BITS, checks);
        $finish;
    end
endmodule

`timescale 1ns/1ps

module scan_chain_cascade #(
    parameter int N = 8,
    parameter int NUM_CHAINS = 4
)(
    input  logic                      clk,
    input  logic                      rst_n,
    input  logic                      scan_en,
    input  logic                      scan_in,
    input  logic [N*NUM_CHAINS-1:0]   data_in,
    output wire  [N*NUM_CHAINS-1:0]   data_out,
    output wire                       scan_out
);
    wire [NUM_CHAINS:0] scan_link;

    initial begin
        assert (N >= 1 && NUM_CHAINS >= 1)
            else $fatal(1, "N and NUM_CHAINS must both be >= 1");
    end

    assign scan_link[0] = scan_in;
    assign scan_out = scan_link[NUM_CHAINS];

    for (genvar i = 0; i < NUM_CHAINS; i++) begin : gen_chains
        scan_chain #(.N(N)) chain_inst (
            .clk      (clk),
            .rst_n    (rst_n),
            .scan_en  (scan_en),
            .scan_in  (scan_link[i]),
            .data_in  (data_in[i*N +: N]),
            .data_out (data_out[i*N +: N]),
            .scan_out (scan_link[i+1])
        );
    end
endmodule

`include "uvm_macros.svh"
`include "scan_defs.svh"

package scan_pkg;
    import uvm_pkg::*;
    localparam int N = `SCAN_LEN;

    // ---------------------------------------------------------------- transaction
    class scan_item extends uvm_sequence_item;
        rand bit            rst_n, scan_en, scan_in;
        rand bit [N-1:0]    data_in;
        logic [N-1:0]       data_out;   // observed (4-state so X is visible)
        logic               scan_out;

        constraint c_rst { rst_n   dist {1 := 97, 0 := 3};  }   // occasional mid-run reset
        constraint c_en  { scan_en dist {1 := 70, 0 := 30}; }   // mostly shifting

        `uvm_object_utils(scan_item)
        function new(string name = "scan_item");
            super.new(name);
        endfunction
        function string convert2string();
            return $sformatf("rst_n=%0b en=%0b sin=%0b din=%0h | dout=%0h sout=%0b",
                             rst_n, scan_en, scan_in, data_in, data_out, scan_out);
        endfunction
    endclass

    // ---------------------------------------------------------------- driver (one item = one clock)
    class scan_driver extends uvm_driver #(scan_item);
        `uvm_component_utils(scan_driver)
        virtual scan_if vif;
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual scan_if)::get(this, "", "vif", vif))
                `uvm_fatal("NOVIF", "virtual interface 'vif' not set")
        endfunction
        task run_phase(uvm_phase phase);
            vif.rst_n = 1'b0; vif.scan_en = 1'b0; vif.scan_in = 1'b0; vif.data_in = '0;  // start in reset
            forever begin
                seq_item_port.get_next_item(req);
                @(negedge vif.clk);
                vif.rst_n   = req.rst_n;
                vif.scan_en = req.scan_en;
                vif.scan_in = req.scan_in;
                vif.data_in = req.data_in;
                seq_item_port.item_done();
            end
        endtask
    endclass

    // ---------------------------------------------------------------- monitor
    class scan_monitor extends uvm_monitor;
        `uvm_component_utils(scan_monitor)
        virtual scan_if vif;
        uvm_analysis_port #(scan_item) ap;
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            ap = new("ap", this);
            if (!uvm_config_db#(virtual scan_if)::get(this, "", "vif", vif))
                `uvm_fatal("NOVIF", "virtual interface 'vif' not set")
        endfunction
        task run_phase(uvm_phase phase);
            scan_item t;
            forever begin
                @(posedge vif.clk);              // inputs applied for this edge, outputs from the previous edge
                t = scan_item::type_id::create("mon_item");
                t.rst_n    = vif.rst_n;
                t.scan_en  = vif.scan_en;
                t.scan_in  = vif.scan_in;
                t.data_in  = vif.data_in;
                t.data_out = vif.data_out;
                t.scan_out = vif.scan_out;
                ap.write(t);
            end
        endtask
    endclass

    // ---------------------------------------------------------------- scoreboard (reference model)
    class scan_scoreboard extends uvm_subscriber #(scan_item);
        `uvm_component_utils(scan_scoreboard)
        bit [N-1:0] ref_q;
        bit         seen_rst;
        int         checks, errors;

        covergroup cg with function sample(bit r, bit e, bit s);
            cp_rst: coverpoint r;
            cp_en:  coverpoint e;
            cp_sin: coverpoint s;
            x_all:  cross cp_rst, cp_en, cp_sin;
        endgroup

        function new(string name, uvm_component parent);
            super.new(name, parent);
            cg = new();
        endfunction

        function void write(scan_item t);
            bit do_check = seen_rst;     // skip until the DUT has seen its first reset
            if (!t.rst_n) begin ref_q = '0; seen_rst = 1; end   // async reset already took effect
            if (do_check) begin
                checks++;
                if (t.data_out !== ref_q) begin
                    errors++;
                    `uvm_error("SCB", $sformatf("data_out mismatch: got %0h exp %0h | %s", t.data_out, ref_q, t.convert2string()))
                end
                if (t.scan_out !== ref_q[N-1]) begin
                    errors++;
                    `uvm_error("SCB", $sformatf("scan_out mismatch: got %0b exp %0b | %s", t.scan_out, ref_q[N-1], t.convert2string()))
                end
            end
            // next state (DUT: reset -> 0, scan_en -> shift left, else parallel load)
            if (!t.rst_n)        ref_q = '0;
            else if (t.scan_en)  ref_q = (ref_q << 1) | N'(t.scan_in);
            else                 ref_q = t.data_in;
            cg.sample(t.rst_n, t.scan_en, t.scan_in);
        endfunction

        function void report_phase(uvm_phase phase);
            `uvm_info("SCB", $sformatf("N=%0d checks=%0d errors=%0d functional_cov=%0.1f%%",
                                       N, checks, errors, cg.get_inst_coverage()), UVM_NONE)
            if (checks == 0) `uvm_error("SCB", "no checks were performed")
            else if (errors == 0) `uvm_info("SCB", "PASS", UVM_NONE)
        endfunction
    endclass

    // ---------------------------------------------------------------- agent / env
    class scan_agent extends uvm_agent;
        `uvm_component_utils(scan_agent)
        uvm_sequencer #(scan_item) sqr;
        scan_driver  drv;
        scan_monitor mon;
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            sqr = uvm_sequencer #(scan_item)::type_id::create("sqr", this);
            drv = scan_driver ::type_id::create("drv", this);
            mon = scan_monitor::type_id::create("mon", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            drv.seq_item_port.connect(sqr.seq_item_export);
        endfunction
    endclass

    class scan_env extends uvm_env;
        `uvm_component_utils(scan_env)
        scan_agent      agent;
        scan_scoreboard scb;
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            agent = scan_agent     ::type_id::create("agent", this);
            scb   = scan_scoreboard::type_id::create("scb", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            agent.mon.ap.connect(scb.analysis_export);
        endfunction
    endclass

    // ---------------------------------------------------------------- sequences
    class scan_seq_base extends uvm_sequence #(scan_item);
        `uvm_object_utils(scan_seq_base)
        function new(string name = "scan_seq_base");
            super.new(name);
        endfunction
        task send(bit r, bit en, bit sin, bit [N-1:0] d);
            scan_item it = scan_item::type_id::create("it");
            start_item(it);
            it.rst_n = r; it.scan_en = en; it.scan_in = sin; it.data_in = d;
            finish_item(it);
        endtask
    endclass

    class scan_reset_seq extends scan_seq_base;       // hold reset for 3 cycles
        `uvm_object_utils(scan_reset_seq)
        function new(string name = "scan_reset_seq"); super.new(name); endfunction
        task body();
            repeat (3) send(0, 0, 0, '0);
        endtask
    endclass

    class scan_shift_seq extends scan_seq_base;       // shift a pattern in, one parallel load, shift N more
        `uvm_object_utils(scan_shift_seq)
        function new(string name = "scan_shift_seq"); super.new(name); endfunction
        task body();
            bit [N-1:0] p;
            void'(std::randomize(p));
            for (int i = N-1; i >= 0; i--) send(1, 1, p[i], '0);
            send(1, 0, 0, ~p);
            for (int i = 0; i < N; i++) send(1, 1, $urandom_range(0, 1), '0);
        endtask
    endclass

    class scan_rand_seq extends scan_seq_base;        // constrained-random traffic incl. occasional resets
        `uvm_object_utils(scan_rand_seq)
        int unsigned count = 500;
        function new(string name = "scan_rand_seq"); super.new(name); endfunction
        task body();
            repeat (count) begin
                scan_item it = scan_item::type_id::create("it");
                start_item(it);
                if (!it.randomize()) `uvm_fatal("RAND", "randomize failed")
                finish_item(it);
            end
        endtask
    endclass

    // ---------------------------------------------------------------- test
    class scan_test extends uvm_test;
        `uvm_component_utils(scan_test)
        scan_env env;
        function new(string name = "scan_test", uvm_component parent = null);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            env = scan_env::type_id::create("env", this);
        endfunction
        task run_phase(uvm_phase phase);
            scan_reset_seq rst_s = scan_reset_seq::type_id::create("rst_s");
            scan_shift_seq shf_s = scan_shift_seq::type_id::create("shf_s");
            scan_rand_seq  rnd_s = scan_rand_seq ::type_id::create("rnd_s");
            phase.raise_objection(this);
            phase.phase_done.set_drain_time(this, 50);    // let the monitor see the last item
            rst_s.start(env.agent.sqr);
            shf_s.start(env.agent.sqr);
            rnd_s.start(env.agent.sqr);
            phase.drop_objection(this);
        endtask
    endclass
endpackage

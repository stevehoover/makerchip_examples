\m5_TLV_version 1d: tl-x.org
\m5
   // ==========================================================================
   // UVM testbench verifying a TL-Verilog ALU pipeline, with Visual Debug.
   //
   // DUT:        |alu, a 4-stage pipeline (@0-@3) computing ADD/SUB/MUL/XOR.
   // Testbench:  a standard UVM environment (sequence -> sequencer -> driver
   //             -> DUT -> monitor -> scoreboard) connected through a virtual
   //             interface. The scoreboard checks each result against a
   //             reference model.
   // VIZ:        UVM class objects are not in the waveform, so the scoreboard
   //             mirrors its state into interface signals, which VIZ draws
   //             alongside the interface and pipeline.
   //
   // Set INJECT_BUG (below) to 0 to fix the DUT.
   // Requires Verilator 5.052+ (UVM support), and the Z3 solver for constraints.
   // ==========================================================================
\SV
   // The UVM 2020-3.2 library, preprocessed for use without DPI.
   m4_sv_include_url(['https://raw.githubusercontent.com/verilator/verilator/v5.054/test_regress/t/uvm/uvm_pkg_all_v2020_3_2_nodpi.svh'])

   // ---------------------------------------------------------------------------
   // Interface between the UVM testbench and the DUT
   // ---------------------------------------------------------------------------
   interface alu_if (input logic clk, input logic reset);
      // DUT inputs, driven by the driver.
      logic        in_valid = 1'b0;
      logic [1:0]  in_op;
      logic [7:0]  in_a, in_b, in_id;
      // DUT outputs, sampled by the monitor.
      logic        out_valid;
      logic [15:0] out_result;
      logic [7:0]  out_id;
      // Testbench state, mirrored for Visual Debug.
      logic [7:0]  num_items = 8'd0;  // items in the sequence
      logic [7:0]  sb_checked = 8'd0, sb_errors = 8'd0;
      logic [7:0]  sb_id;
      logic [1:0]  sb_op;
      logic [7:0]  sb_a, sb_b;
      logic [15:0] sb_expected, sb_actual;
      logic        sb_ok;
      logic        tb_done = 1'b0;
   endinterface

   // ---------------------------------------------------------------------------
   // UVM testbench
   // ---------------------------------------------------------------------------
   import uvm_pkg::*;

   typedef enum logic [1:0] {ADD, SUB, MUL, XOR} alu_op_e;

   // A transaction: one ALU operation, and (from the monitor) its result.
   class alu_item extends uvm_sequence_item;
      rand logic [1:0] op;
      rand logic [7:0] a, b;
      logic [7:0]      id;
      logic [15:0]     result;
      // Operands are biased toward corner values (a quarter of the time).
      constraint c_corners {
         a dist {8'd0 := 1, 8'd1 := 1, 8'd255 := 1, [8'd2:8'd254] :/ 9};
         b dist {8'd0 := 1, 8'd1 := 1, 8'd255 := 1, [8'd2:8'd254] :/ 9};
      }
      `uvm_object_utils(alu_item)
      function new(string name = "alu_item");
         super.new(name);
      endfunction
      virtual function string convert2string();
         return $sformatf("#%0d %s %0d, %0d", id, alu_op_e'(op), a, b);
      endfunction
   endclass

   // Random operations.
   class alu_sequence extends uvm_sequence #(alu_item);
      `uvm_object_utils(alu_sequence)
      int unsigned num_items = 60;
      function new(string name = "alu_sequence");
         super.new(name);
      endfunction
      virtual task body();
         for (int i = 0; i < num_items; i++) begin
            alu_item item = alu_item::type_id::create("item");
            start_item(item);
            if (item.randomize() == 0) `uvm_fatal("SEQ", "Randomization failed")
            item.id = i[7:0];
            finish_item(item);
         end
      endtask
   endclass

   typedef uvm_sequencer #(alu_item) alu_sequencer;

   // Drives one item per cycle when the sequence has one ready, with random idle cycles (pipeline bubbles).
   class alu_driver extends uvm_driver #(alu_item);
      `uvm_component_utils(alu_driver)
      virtual alu_if vif;
      function new(string name, uvm_component parent);
         super.new(name, parent);
      endfunction
      virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         if (!uvm_config_db #(virtual alu_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "No virtual interface")
      endfunction
      virtual task run_phase(uvm_phase phase);
         // Wait for reset to assert and deassert.
         do @(posedge vif.clk); while (!vif.reset);
         do @(posedge vif.clk); while (vif.reset);
         forever begin
            if (seq_item_port.has_do_available() && $urandom_range(0, 3) != 0) begin
               seq_item_port.get_next_item(req);
               vif.in_valid <= 1'b1;
               vif.in_op    <= req.op;
               vif.in_a     <= req.a;
               vif.in_b     <= req.b;
               vif.in_id    <= req.id;
               `uvm_info("DRV", {"Driving ", req.convert2string()}, UVM_HIGH)
               seq_item_port.item_done();
            end else begin
               vif.in_valid <= 1'b0;
            end
            @(posedge vif.clk);
         end
      endtask
   endclass

   // Observes the DUT interface: operations going in, and results coming out.
   class alu_monitor extends uvm_monitor;
      `uvm_component_utils(alu_monitor)
      virtual alu_if vif;
      uvm_analysis_port #(alu_item) in_ap, out_ap;
      function new(string name, uvm_component parent);
         super.new(name, parent);
      endfunction
      virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         in_ap = new("in_ap", this);
         out_ap = new("out_ap", this);
         if (!uvm_config_db #(virtual alu_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "No virtual interface")
      endfunction
      virtual task run_phase(uvm_phase phase);
         forever begin
            @(posedge vif.clk);
            if (!vif.reset && vif.in_valid) begin
               alu_item t = alu_item::type_id::create("in");
               t.op = vif.in_op;
               t.a  = vif.in_a;
               t.b  = vif.in_b;
               t.id = vif.in_id;
               in_ap.write(t);
            end
            if (!vif.reset && vif.out_valid) begin
               alu_item t = alu_item::type_id::create("out");
               t.id     = vif.out_id;
               t.result = vif.out_result;
               out_ap.write(t);
            end
         end
      endtask
   endclass

   // Checks each result against a reference model, in order.
   class alu_scoreboard extends uvm_scoreboard;
      `uvm_component_utils(alu_scoreboard)
      uvm_tlm_analysis_fifo #(alu_item) in_fifo, out_fifo;
      virtual alu_if vif;
      int unsigned checked, errors;
      function new(string name, uvm_component parent);
         super.new(name, parent);
      endfunction
      virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         in_fifo = new("in_fifo", this);
         out_fifo = new("out_fifo", this);
         if (!uvm_config_db #(virtual alu_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "No virtual interface")
      endfunction
      // The reference model.
      function logic [15:0] predict(alu_item t);
         case (alu_op_e'(t.op))
            ADD: return {8'b0, t.a} + {8'b0, t.b};
            SUB: return {8'b0, t.a} - {8'b0, t.b};
            MUL: return {8'b0, t.a} * {8'b0, t.b};
            XOR: return {8'b0, t.a ^ t.b};
         endcase
      endfunction
      virtual task run_phase(uvm_phase phase);
         alu_item in_t, out_t;
         logic [15:0] expected;
         bit ok;
         forever begin
            out_fifo.get(out_t);
            in_fifo.get(in_t);
            expected = predict(in_t);
            ok = out_t.id == in_t.id && out_t.result == expected;
            checked++;
            if (ok) begin
               `uvm_info("SB", $sformatf("%s = %0d  OK", in_t.convert2string(), out_t.result), UVM_MEDIUM)
            end else begin
               errors++;
               `uvm_error("SB", $sformatf("%s: expected %0d (#%0d), got %0d (#%0d)",
                                          in_t.convert2string(), expected, in_t.id, out_t.result, out_t.id))
            end
            // Mirror for Visual Debug.
            vif.sb_id       <= in_t.id;
            vif.sb_op       <= in_t.op;
            vif.sb_a        <= in_t.a;
            vif.sb_b        <= in_t.b;
            vif.sb_expected <= expected;
            vif.sb_actual   <= out_t.result;
            vif.sb_ok       <= ok;
            vif.sb_checked  <= checked[7:0];
            vif.sb_errors   <= errors[7:0];
         end
      endtask
      virtual function void report_phase(uvm_phase phase);
         `uvm_info("SB", $sformatf("Checked %0d results, %0d errors", checked, errors), UVM_NONE)
      endfunction
   endclass

   class alu_agent extends uvm_agent;
      `uvm_component_utils(alu_agent)
      alu_sequencer sqr;
      alu_driver    drv;
      alu_monitor   mon;
      function new(string name, uvm_component parent);
         super.new(name, parent);
      endfunction
      virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         sqr = alu_sequencer::type_id::create("sqr", this);
         drv = alu_driver::type_id::create("drv", this);
         mon = alu_monitor::type_id::create("mon", this);
      endfunction
      virtual function void connect_phase(uvm_phase phase);
         drv.seq_item_port.connect(sqr.seq_item_export);
      endfunction
   endclass

   class alu_env extends uvm_env;
      `uvm_component_utils(alu_env)
      alu_agent      agent;
      alu_scoreboard sb;
      function new(string name, uvm_component parent);
         super.new(name, parent);
      endfunction
      virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         agent = alu_agent::type_id::create("agent", this);
         sb = alu_scoreboard::type_id::create("sb", this);
      endfunction
      virtual function void connect_phase(uvm_phase phase);
         agent.mon.in_ap.connect(sb.in_fifo.analysis_export);
         agent.mon.out_ap.connect(sb.out_fifo.analysis_export);
      endfunction
   endclass

   class alu_test extends uvm_test;
      `uvm_component_utils(alu_test)
      alu_env env;
      virtual alu_if vif;
      function new(string name, uvm_component parent);
         super.new(name, parent);
      endfunction
      virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         env = alu_env::type_id::create("env", this);
         if (!uvm_config_db #(virtual alu_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "No virtual interface")
      endfunction
      virtual task run_phase(uvm_phase phase);
         alu_sequence seq = alu_sequence::type_id::create("seq");
         phase.raise_objection(this);
         vif.num_items <= seq.num_items[7:0];
         seq.start(env.agent.sqr);
         // Let the last operations drain through the pipeline.
         repeat (8) @(posedge vif.clk);
         phase.drop_objection(this);
      endtask
      virtual function void report_phase(uvm_phase phase);
         uvm_report_server rs = uvm_report_server::get_server();
         `uvm_info("TEST", rs.get_severity_count(UVM_ERROR) == 0 ? "*** TEST PASSED ***" : "*** TEST FAILED ***", UVM_NONE)
      endfunction
   endclass

   // ---------------------------------------------------------------------------
   // Top level: the DUT, the interface, and the UVM kickoff
   // ---------------------------------------------------------------------------
   m5_makerchip_module
   // Set to 0 to fix the DUT.
   localparam bit INJECT_BUG = 1'b1;

   alu_if aif(.clk(clk), .reset(reset));

   // DUT pins, connected to the interface.
   wire        in_valid = aif.in_valid;
   wire [1:0]  in_op    = aif.in_op;
   wire [7:0]  in_a     = aif.in_a;
   wire [7:0]  in_b     = aif.in_b;
   wire [7:0]  in_id    = aif.in_id;
   logic        out_valid;
   logic [15:0] out_result;
   logic [7:0]  out_id;
   assign aif.out_valid  = out_valid;
   assign aif.out_result = out_result;
   assign aif.out_id     = out_id;

   initial begin
      uvm_config_db #(virtual alu_if)::set(null, "*", "vif", aif);
      // Keep simulating after UVM completes, so Makerchip's passed/failed decides the end.
      uvm_root::get().finish_on_completion = 0;
      run_test("alu_test");
      aif.tb_done = 1'b1;
   end
   assign passed = aif.tb_done && aif.sb_errors == 8'd0;
   assign failed = aif.tb_done && aif.sb_errors != 8'd0;
\TLV
   // ---------------------------------------------------------------------------
   // DUT: a 4-stage ALU pipeline
   // ---------------------------------------------------------------------------
   |alu
      @0
         $valid = *in_valid;
      ?$valid
         @0
            $op[1:0] = *in_op;
            $a[7:0] = *in_a;
            $b[7:0] = *in_b;
            $id[7:0] = *in_id;
         @1
            $sum[15:0]  = {8'b0, $a} + {8'b0, $b};
            $diff[15:0] = {8'b0, $a} - {8'b0, $b};
            $xor[15:0]  = {8'b0, $a ^ $b};
         @2
            $prod_full[15:0] = {8'b0, $a} * {8'b0, $b};
            // The injected bug: the multiplier drops the product's top bit.
            $prod[15:0] = INJECT_BUG ? {1'b0, $prod_full[14:0]} : $prod_full;
         @3
            $result[15:0] =
               ($op == 2'd0) ? $sum :
               ($op == 2'd1) ? $diff :
               ($op == 2'd2) ? $prod :
                               $xor;
            *out_result = $result;
            *out_id = $id;
      @3
         *out_valid = $valid;

   // ---------------------------------------------------------------------------
   // Visual Debug
   // ---------------------------------------------------------------------------
   \viz_js
      box: {left: 0, top: 0, width: 960, height: 490, fill: "#0f1117", strokeWidth: 0},
      render() {
         const OPS = ["ADD", "SUB", "MUL", "XOR"];
         const SYM = ["+", "-", "*", "^"];
         const OP_COLOR = ["#4fc3f7", "#ffb74d", "#ba68c8", "#81c784"];
         const BAD = "#ef5350", GOOD = "#81c784", ACTIVE = "#ffeb3b", DIM = "#6b7385";
         const FONT = "monospace";
         // An interface signal, from "back" cycles earlier (or later, if negative).
         const sig = (name, back = 0) => {
            let s = this.sigVal("aif." + name);
            if (back) {s.step(-back)}
            return s;
         };
         let objs = [];
         const rect = (x, y, w, h, opts = {}) => {
            objs.push(new fabric.Rect({left: x, top: y, width: w, height: h, rx: 6, ry: 6,
               fill: "#1b2130", stroke: "#3a4150", strokeWidth: 1.5, ...opts}));
         };
         const text = (str, x, y, opts = {}) => {
            objs.push(new fabric.Text(str, {left: x, top: y, fontSize: 13, fontFamily: FONT, fill: "#cfd8e6", ...opts}));
         };
         // A UVM component or container box, labeled "name : type", highlighted when active.
         const component = (name, type, x, y, w, h, active = false, opts = {}) => {
            rect(x, y, w, h, {fill: active ? "#263238" : "#1b2130", stroke: active ? ACTIVE : "#3a4150", ...opts});
            text(name, x + 8, y + 6, {fontWeight: "bold", fill: "#e8eef7"});
            // Short boxes put the type on its own line.
            if (w < 200) {text(type, x + 8, y + 24, {fontSize: 11, fill: "#7a8aa0"})}
            else {text(": " + type, x + 10 + name.length * 8, y + 6, {fill: "#7a8aa0"})}
         };
         const line = (x1, y1, x2, y2, active) => {
            objs.push(new fabric.Line([x1, y1, x2, y2], {stroke: active ? ACTIVE : "#4a5263", strokeWidth: active ? 3 : 1.5}));
         };
         const arrow = (x1, y1, x2, y2, active) => {
            line(x1, y1, x2, y2, active);
            let ang = Math.atan2(y2 - y1, x2 - x1) * 180 / Math.PI + 90;
            objs.push(new fabric.Triangle({left: x2, top: y2, width: 10, height: 12, angle: ang,
               originX: "center", originY: "top", fill: active ? ACTIVE : "#4a5263"}));
         };
         const item_str = (op, a, b) => OPS[op] + " " + a + SYM[op] + b;

         // ---- Testbench state this cycle ----
         let cyc = this.getCycle();
         let done = sig("tb_done").asBool(false);
         let reset = this.sigVal("reset").asBool(true);
         let num_items = sig("num_items").asInt(0);
         let driving = sig("in_valid").asBool(false);
         // The monitor captures, at this cycle's clock edge, what the interface held last cycle.
         let cap_in = !reset && sig("in_valid", 1).asBool(false);
         let cap_out = !reset && sig("out_valid", 1).asBool(false);
         let checked = sig("sb_checked").asInt(0), errors = sig("sb_errors").asInt(0);
         let checking = checked != sig("sb_checked", 1).asInt(0);
         // Items sent: the most recent ID driven, plus one.
         let sent = 0;
         for (let k = 0; k <= cyc; k++) {
            if (sig("in_valid", k).asBool(false)) {sent = sig("in_id", k).asInt(0) + 1; break}
         }

         // ---- Title and status ----
         text("UVM testbench  -->  TL-Verilog ALU pipeline", 20, 12, {fontSize: 22, fill: "#e8eef7"});
         let status = reset ? "reset" : done ? "UVM phases complete" : "run_phase";
         text("cycle " + cyc + "   " + status, 20, 42, {fontSize: 14, fill: "#7fd1ff"});
         if (done) {
            let pass = errors == 0;
            rect(700, 10, 240, 44, {fill: pass ? "#1b5e20" : "#b71c1c", stroke: pass ? GOOD : BAD});
            text(pass ? "TEST PASSED" : "TEST FAILED", 820, 20, {fontSize: 22, fontWeight: "bold", originX: "center", fill: "#ffffff"});
         }

         // ---- UVM component hierarchy ----
         component("uvm_test_top", "alu_test", 10, 70, 940, 250, false, {fill: "#12151c"});
         component("env", "alu_env", 25, 96, 910, 216, false, {fill: "#141821"});
         component("agent", "alu_agent", 40, 122, 550, 182, false, {fill: "#161a23"});

         // Sequencer, running the sequence.
         component("sqr", "alu_sequencer", 50, 150, 110, 128);
         text("alu_sequence", 58, 196, {fontSize: 12});
         text("sent " + sent + "/" + num_items, 58, 216, {fontSize: 12});
         rect(58, 238, 94, 12, {rx: 3, ry: 3, fill: "#0f1117"});
         if (num_items) {rect(58, 238, 94 * sent / num_items, 12, {rx: 3, ry: 3, fill: "#4fc3f7", strokeWidth: 0})}
         arrow(160, 262, 210, 262, driving);
         text("seq_item_port", 185, 284, {fontSize: 10, fill: driving ? ACTIVE : DIM, originX: "center"});

         // Driver.
         component("drv", "alu_driver", 210, 150, 130, 128, driving);
         if (driving) {
            let op = sig("in_op").asInt(0);
            text("driving", 218, 192, {fontSize: 12, fill: ACTIVE});
            text("#" + sig("in_id").asInt(0), 218, 210, {fontSize: 16, fontWeight: "bold", fill: OP_COLOR[op]});
            text(item_str(op, sig("in_a").asInt(0), sig("in_b").asInt(0)), 218, 232, {fill: OP_COLOR[op]});
         } else {
            text(reset ? "waiting for" : "idle", 218, 200, {fontSize: 12, fill: DIM});
            if (reset) {text("reset", 218, 216, {fontSize: 12, fill: DIM})}
         }

         // Monitor.
         component("mon", "alu_monitor", 355, 150, 215, 128, cap_in || cap_out);
         text("captured", 363, 176, {fontSize: 11, fill: "#7a8aa0"});
         if (cap_in) {
            let op = sig("in_op", 1).asInt(0);
            text("in:  #" + sig("in_id", 1).asInt(0) + " " + item_str(op, sig("in_a", 1).asInt(0), sig("in_b", 1).asInt(0)),
                 363, 196, {fontSize: 12, fill: OP_COLOR[op]});
         }
         if (cap_out) {
            text("out: #" + sig("out_id", 1).asInt(0) + " = " + sig("out_result", 1).asInt(0), 363, 246, {fontSize: 12, fill: "#e8eef7"});
         }

         // Scoreboard.
         component("sb", "alu_scoreboard", 630, 122, 295, 182, checking);
         arrow(570, 202, 630, 202, cap_in);
         text("in_ap", 575, 184, {fontSize: 10, fill: cap_in ? ACTIVE : DIM});
         arrow(570, 252, 630, 252, cap_out);
         text("out_ap", 575, 234, {fontSize: 10, fill: cap_out ? ACTIVE : DIM});
         text("checked " + checked, 640, 150);
         text("errors " + errors, 780, 150, {fontWeight: errors ? "bold" : "normal", fill: errors ? BAD : GOOD});
         if (checked) {
            let ok = sig("sb_ok").asBool(true);
            let op = sig("sb_op").asInt(0);
            text("last: #" + sig("sb_id").asInt(0) + " " + item_str(op, sig("sb_a").asInt(0), sig("sb_b").asInt(0)), 640, 176, {fontSize: 12, fill: OP_COLOR[op]});
            text("expected " + sig("sb_expected").asInt(0), 640, 196, {fontSize: 12});
            text("actual   " + sig("sb_actual").asInt(0), 640, 214, {fontSize: 12, fill: ok ? "#cfd8e6" : BAD});
            text(ok ? "MATCH" : "MISMATCH", 905, 204, {fontSize: 14, fontWeight: "bold", originX: "right", fill: ok ? GOOD : BAD});
         }
         // Every item, by ID: green or red once checked.
         text("checks by item", 640, 238, {fontSize: 11, fill: "#7a8aa0"});
         let verdict = [];
         for (let k = 0; k <= cyc; k++) {
            if (sig("sb_checked", k).asInt(0) != sig("sb_checked", k + 1).asInt(0)) {
               verdict[sig("sb_id", k).asInt(0)] = sig("sb_ok", k).asBool(true);
            }
         }
         for (let i = 0; i < num_items; i++) {
            let fill = verdict[i] === undefined ? "#2a303c" : verdict[i] ? "#2e7d32" : "#c62828";
            rect(640 + (i % 20) * 13.5, 256 + Math.floor(i / 20) * 14, 11, 11, {rx: 2, ry: 2, fill: fill, strokeWidth: 0});
         }

         // ---- Virtual interface ----
         text("vif : virtual alu_if", 250, 330, {fontSize: 12, fill: "#7a8aa0"});
         arrow(228, 278, 228, 398, driving);
         line(228, 352, 400, 352, cap_in);
         arrow(400, 352, 400, 278, cap_in);
         arrow(531, 398, 531, 278, cap_out);

         // ---- DUT pipeline ----
         rect(40, 370, 560, 105, {fill: "#10161f", stroke: "#5c6bc0"});
         text("DUT", 52, 380, {fontSize: 15, fontWeight: "bold", fill: "#9fa8da"});
         text("|alu", 52, 402, {fill: "#9fa8da"});
         text("TL-Verilog", 52, 424, {fontSize: 11, fill: "#7a8aa0"});
         text("pipeline", 52, 440, {fontSize: 11, fill: "#7a8aa0"});
         for (let s = 0; s < 4; s++) {
            let x = 145 + s * 112;
            text("@" + s, x + 4, 380, {fontSize: 11, fill: "#7a8aa0"});
            if (s < 3) {arrow(x + 100, 430, x + 110, 430, false)}
            // Stage s holds what entered @0 s cycles ago.
            if (!sig("in_valid", s).asBool(false)) {
               rect(x, 398, 100, 68, {fill: "#12161e", stroke: "#2a303c", strokeDashArray: [4, 4]});
               continue;
            }
            let op = sig("in_op", s).asInt(0), id = sig("in_id", s).asInt(0);
            rect(x, 398, 100, 68, {fill: "#1e2533", stroke: OP_COLOR[op], strokeWidth: 2});
            text("#" + id, x + 6, 402, {fontWeight: "bold", fill: OP_COLOR[op]});
            text(item_str(op, sig("in_a", s).asInt(0), sig("in_b", s).asInt(0)), x + 6, 420, {fontSize: 11, fill: OP_COLOR[op]});
            if (s == 2 && op == 2) {
               // The multiplier stage computes the product.
               text("prod " + '|alu>>2$prod'.asInt(0), x + 6, 442, {fontSize: 11, fill: "#e8eef7"});
            }
            if (s == 3) {
               // Red if the scoreboard rejects this result (on the next cycle).
               let bad = sig("sb_checked", -1).asInt(0) != checked && !sig("sb_ok", -1).asBool(true);
               text("= " + sig("out_result").asInt(0), x + 6, 440, {fontWeight: "bold", fill: bad ? BAD : "#e8eef7"});
            }
         }

         // ---- Legend ----
         for (let i = 0; i < 4; i++) {
            rect(630 + i * 75, 380, 14, 14, {rx: 2, ry: 2, fill: OP_COLOR[i], strokeWidth: 0});
            text(OPS[i], 650 + i * 75, 380, {fontSize: 12});
         }
         text("UVM objects are not in the waveform; the", 630, 410, {fontSize: 10, fill: DIM});
         text("scoreboard mirrors its state into alu_if.", 630, 424, {fontSize: 10, fill: DIM});
         return objs;
      }

\SV
   endmodule

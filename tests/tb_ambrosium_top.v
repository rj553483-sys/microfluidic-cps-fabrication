// =============================================================================
// tb_ambrosium_top.v - Self-checking testbench for src/ambrosium_top.v
// Project AMBROSIUM v10.0
//
// Run:
//   iverilog -g2005 -Wall -o tb.vvp src/ambrosium_top.v tests/tb_ambrosium_top.v
//   vvp tb.vvp
// Pass criterion: prints "TB RESULT: PASS" and exits via $finish.
// A global watchdog aborts with FAIL if the simulation ever hangs.
//
// Checks:
//   1. Active-low asynchronous reset (rst_n) clears FSM, FIFO and datapath.
//   2. ST_IDLE outputs and no transition without trigger_in.
//   3. trigger_in pulse: ST_IDLE -> ST_PARSE.
//   4. Guard condition y_prev < 2000: ST_PARSE -> ST_CORRECT, blockade_flag.
//   5. ST_CORRECT returns to ST_PARSE after 1420 cycles.
//   6. 1024-word circular FIFO fills and asserts fifo_full.
//   7. Mid-run reset returns the core to ST_IDLE and clears fifo_full.
//   8. y_prev_out follows the internal baseline y_prev delayed by one clock.
//   9. ST_PARSE timeout -> ST_ACTUATE -> ST_IDLE, with rf_enable in ACTUATE.
//      (See note in section 9: the timeout constant is truncated, and the
//      baseline filter decays, so this path is exercised with a forced
//      baseline after observing that no ADC stimulus reaches it.)
// =============================================================================
`timescale 1ns / 1ps

module tb_ambrosium_top;

    localparam [1:0] ST_IDLE    = 2'b00;
    localparam [1:0] ST_PARSE   = 2'b01;
    localparam [1:0] ST_ACTUATE = 2'b10;
    localparam [1:0] ST_CORRECT = 2'b11;

    // 10 MHz clock -> 100 ns period
    localparam CLK_HALF_NS = 50;

    reg         clk = 1'b0;
    reg         rst_n = 1'b0;
    reg  [13:0] adc_data = 14'd0;
    reg         trigger_in = 1'b0;

    wire [1:0]  fsm_state;
    wire        actuate_sfat;
    wire        rf_enable;
    wire        ed_gate_en;
    wire        blockade_flag;
    wire        fifo_full;
    wire [15:0] y_prev_out;

    integer errors = 0;
    integer checks = 0;
    integer i;
    integer n;
    integer t_correct;
    integer clocks_to_full;
    integer actuate_clocks;
    integer rf_clocks;
    integer parse_clocks;
    integer adc_reached_actuate;
    reg [15:0] y_prev_d;

    ambrosium_top dut (
        .clk(clk),
        .rst_n(rst_n),
        .adc_data(adc_data),
        .trigger_in(trigger_in),
        .fsm_state(fsm_state),
        .actuate_sfat(actuate_sfat),
        .rf_enable(rf_enable),
        .ed_gate_en(ed_gate_en),
        .blockade_flag(blockade_flag),
        .fifo_full(fifo_full),
        .y_prev_out(y_prev_out)
    );

    always #CLK_HALF_NS clk = ~clk;

    // Global watchdog: 20 ms of simulated time is far beyond the whole test.
    initial begin
        #20_000_000;
        $display("TB RESULT: FAIL (watchdog timeout - simulation hung)");
        $finish;
    end

    task check(input cond, input [8*80-1:0] msg);
        begin
            checks = checks + 1;
            if (cond === 1'b1)
                $display("  [PASS] %0s", msg);
            else begin
                errors = errors + 1;
                $display("  [FAIL] %0s (t=%0t, state=%b)", msg, $time, fsm_state);
            end
        end
    endtask

    // Advance to the next falling edge (inputs are changed here, sampled on posedge)
    task tick;
        begin
            @(negedge clk);
        end
    endtask

    task apply_reset;
        begin
            @(negedge clk);
            rst_n = 1'b0;
            trigger_in = 1'b0;
            repeat (3) @(negedge clk);
            rst_n = 1'b1;
            @(negedge clk);
        end
    endtask

    initial begin
        $display("==============================================================");
        $display(" tb_ambrosium_top: self-checking testbench (10 MHz clock)");
        $display("==============================================================");

        // ------------------------------------------------------------------
        $display("\n[1] Active-low asynchronous reset");
        rst_n = 1'b0;
        adc_data = 14'd8000;
        repeat (3) @(negedge clk);
        #1;
        check(fsm_state === ST_IDLE, "reset holds FSM in ST_IDLE");
        check(fifo_full === 1'b0, "reset clears fifo_full");
        check(dut.fifo_count === 11'd0, "reset clears FIFO count");
        check(dut.x_curr === 16'sd0 && dut.y_prev === 16'sd0, "reset clears datapath registers");
        check(actuate_sfat === 1'b0 && rf_enable === 1'b0 && blockade_flag === 1'b0,
              "reset: actuate_sfat, rf_enable, blockade_flag deasserted");
        check(ed_gate_en === 1'b1, "reset/IDLE: ed_gate_en asserted (active desalting)");

        // ------------------------------------------------------------------
        $display("\n[2] Release reset, remain in ST_IDLE without trigger");
        @(negedge clk);
        rst_n = 1'b1;
        repeat (10) @(negedge clk);
        #1;
        check(fsm_state === ST_IDLE, "ST_IDLE held while trigger_in = 0");
        check(ed_gate_en === 1'b1, "ST_IDLE: ed_gate_en = 1");

        // ------------------------------------------------------------------
        $display("\n[3] trigger_in pulse: ST_IDLE -> ST_PARSE");
        @(negedge clk);
        trigger_in = 1'b1;
        @(negedge clk);
        trigger_in = 1'b0;
        #1;
        check(fsm_state === ST_PARSE, "trigger_in pulse moves FSM to ST_PARSE");

        // ------------------------------------------------------------------
        $display("\n[4/5] Baseline decays below guard threshold: ST_PARSE -> ST_CORRECT -> ST_PARSE");
        // Constant ADC: the difference term vanishes and y_prev decays toward 0.
        adc_data = 14'd8000;
        n = 0;
        while (fsm_state !== ST_CORRECT && n < 200) begin
            @(negedge clk); #1;
            n = n + 1;
        end
        check(fsm_state === ST_CORRECT, "ST_PARSE -> ST_CORRECT when y_prev < 2000");
        check($signed(dut.y_prev) < 2000, "guard: internal y_prev is below 2000 on correction entry");
        check(blockade_flag === 1'b1, "ST_CORRECT: blockade_flag = 1");
        check(actuate_sfat === 1'b1, "ST_CORRECT: actuate_sfat = 1");
        check(rf_enable === 1'b0, "ST_CORRECT: rf_enable = 0");

        t_correct = 0;
        while (fsm_state === ST_CORRECT && t_correct < 5000) begin
            @(negedge clk); #1;
            t_correct = t_correct + 1;
        end
        $display("  ST_CORRECT dwell = %0d clocks", t_correct);
        check(fsm_state === ST_PARSE, "ST_CORRECT returns to ST_PARSE");
        check(t_correct == 1421, "ST_CORRECT dwell matches WCET setting (1420 + 1 clocks)");

        // ------------------------------------------------------------------
        $display("\n[6] 1024-word circular FIFO");
        apply_reset;          // ends one clock after release: 1 write already done
        clocks_to_full = 1;
        while (fifo_full !== 1'b1 && clocks_to_full < 2000) begin
            @(posedge clk); #1;
            clocks_to_full = clocks_to_full + 1;
            adc_data = clocks_to_full[13:0];
        end
        $display("  fifo_full asserted on write #%0d after reset release", clocks_to_full);
        check(fifo_full === 1'b1, "fifo_full asserted");
        check(clocks_to_full == 1024, "fifo_full asserted on the 1024th write after reset release");
        repeat (50) @(posedge clk);
        #1;
        check(fifo_full === 1'b1 && dut.fifo_count === 11'd1024,
              "FIFO stays full (circular overwrite) after further writes");

        // ------------------------------------------------------------------
        $display("\n[7] Mid-run asynchronous reset");
        @(negedge clk);
        trigger_in = 1'b1;
        @(negedge clk);
        trigger_in = 1'b0;
        #1;
        check(fsm_state === ST_PARSE, "pre-condition: in ST_PARSE before mid-run reset");
        #20;                       // assert reset away from a clock edge
        rst_n = 1'b0;
        #1;
        check(fsm_state === ST_IDLE, "async reset forces ST_IDLE immediately");
        check(fifo_full === 1'b0, "async reset clears fifo_full");
        repeat (2) @(negedge clk);
        rst_n = 1'b1;
        @(negedge clk);
        check(fsm_state === ST_IDLE, "FSM remains in ST_IDLE after reset release");

        // ------------------------------------------------------------------
        $display("\n[8] y_prev_out tracks internal baseline y_prev delayed by one clock");
        apply_reset;
        n = 0;
        for (i = 0; i < 30; i = i + 1) begin
            @(negedge clk);
            adc_data = (i * 14'd977) & 14'h3FFF;   // varying 14-bit samples
            y_prev_d = dut.y_prev;
            @(posedge clk); #1;
            if (y_prev_out !== y_prev_d) n = n + 1;
        end
        check(n == 0, "y_prev_out equals y_prev from the previous clock for 30 samples");

        // ------------------------------------------------------------------
        $display("\n[9] ST_PARSE timeout -> ST_ACTUATE -> ST_IDLE");
        // 9a. Try to hold the baseline above the guard with ADC stimulus.
        apply_reset;
        adc_reached_actuate = 0;
        @(negedge clk);
        trigger_in = 1'b1;
        for (i = 0; i < 40000; i = i + 1) begin
            @(negedge clk);
            trigger_in = 1'b0;
            // rising ramp with periodic drops (largest sustainable positive steps)
            adc_data = (i % 8 == 0) ? 14'd0 : 14'h3FFF;
            #1;
            if (fsm_state === ST_ACTUATE) adc_reached_actuate = 1;
        end
        if (adc_reached_actuate)
            $display("  ADC stimulus reached ST_ACTUATE");
        else
            $display("  NOTE: ADC stimulus never reached ST_ACTUATE (baseline filter decays below 2000)");

        // 9b. White-box: hold the internal baseline above the guard threshold so
        //     the PARSE timeout path can be exercised deterministically.
        apply_reset;
        adc_data = 14'd4000;
        force dut.y_prev = 16'sd5000;
        @(negedge clk);
        trigger_in = 1'b1;
        @(negedge clk);
        trigger_in = 1'b0;
        #1;
        check(fsm_state === ST_PARSE, "forced baseline: trigger moves FSM to ST_PARSE");
        check(blockade_flag === 1'b0, "ST_PARSE with y_prev >= 2000: blockade_flag = 0");

        parse_clocks = 0;
        while (fsm_state === ST_PARSE && parse_clocks < 120000) begin
            @(negedge clk); #1;
            parse_clocks = parse_clocks + 1;
        end
        $display("  ST_PARSE dwell before timeout = %0d clocks", parse_clocks);
        check(fsm_state === ST_ACTUATE, "ST_PARSE timeout moves FSM to ST_ACTUATE");
        check(actuate_sfat === 1'b1, "ST_ACTUATE: actuate_sfat = 1");
        check(rf_enable === 1'b0, "ST_ACTUATE: rf_enable = 0 at entry");

        actuate_clocks = 0;
        rf_clocks = -1;
        while (fsm_state === ST_ACTUATE && actuate_clocks < 20000) begin
            if (rf_enable === 1'b1 && rf_clocks < 0) rf_clocks = actuate_clocks;
            @(negedge clk); #1;
            actuate_clocks = actuate_clocks + 1;
        end
        $display("  ST_ACTUATE dwell = %0d clocks, rf_enable asserted after %0d clocks",
                 actuate_clocks, rf_clocks);
        check(rf_clocks == 8500, "rf_enable asserted 8500 clocks into ST_ACTUATE");
        check(fsm_state === ST_IDLE, "ST_ACTUATE returns to ST_IDLE");
        check(actuate_clocks == 10001, "ST_ACTUATE dwell is 10000 + 1 clocks");
        check(actuate_sfat === 1'b0 && rf_enable === 1'b0, "back in ST_IDLE: outputs deasserted");
        release dut.y_prev;

        // ------------------------------------------------------------------
        $display("\n==============================================================");
        if (errors == 0)
            $display("TB RESULT: PASS (%0d checks, 0 failures)", checks);
        else
            $display("TB RESULT: FAIL (%0d checks, %0d failures)", checks, errors);
        $display("==============================================================");
        $finish;
    end

endmodule

// Self-checking testbench for ambrosium_top.v (v10.1)
// Verifies BOTH fixed RTL behaviors without any internal signal forcing:
//   1. Non-truncating 20-bit cycle_counter counts the full 100,000 clocks in ST_PARSE.
//   2. ST_ACTUATE is cleanly reachable from valid open-pore ADC inputs (>= 2000),
//      while blockade ADC dips (< 2000) cleanly enter ST_CORRECT and recover.

`timescale 1ns / 1ps

module tb_ambrosium_top;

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

    localparam ST_IDLE    = 2'b00;
    localparam ST_PARSE   = 2'b01;
    localparam ST_ACTUATE = 2'b10;
    localparam ST_CORRECT = 2'b11;

    ambrosium_top dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .adc_data      (adc_data),
        .trigger_in    (trigger_in),
        .fsm_state     (fsm_state),
        .actuate_sfat  (actuate_sfat),
        .rf_enable     (rf_enable),
        .ed_gate_en    (ed_gate_en),
        .blockade_flag (blockade_flag),
        .fifo_full     (fifo_full),
        .y_prev_out    (y_prev_out)
    );

    always #50 clk = ~clk; // 10 MHz clock

    integer checks = 0;
    integer errors = 0;
    integer parse_clocks;
    integer actuate_clocks;
    integer rf_clocks;
    integer correct_clocks;
    integer i;

    task check;
        input        cond;
        input [511:0] msg;
        begin
            checks = checks + 1;
            if (cond === 1'b1)
                $display("  [PASS] %0s", msg);
            else begin
                errors = errors + 1;
                $display("  [FAIL] %0s (t=%0t, state=%b, y_prev=%0d)", msg, $time, fsm_state, $signed(y_prev_out));
            end
        end
    endtask

    initial begin
        $display("==============================================================");
        $display("TB: ambrosium_top v10.1 (non-truncating 20-bit counter + EMA)");
        $display("==============================================================");

        // 1. Reset check
        rst_n = 1'b0;
        adc_data = 14'd4000; // Healthy open-pore baseline (>= 2000)
        trigger_in = 1'b0;
        repeat (5) @(negedge clk);
        check(fsm_state === ST_IDLE, "reset puts FSM in ST_IDLE");
        check(ed_gate_en === 1'b1, "ST_IDLE: ed_gate_en = 1");
        check(fifo_full === 1'b0, "reset clears fifo_full");

        // Release reset and allow EMA baseline to settle on open-pore ADC = 4000
        rst_n = 1'b1;
        repeat (40) @(negedge clk);
        #1;
        check($signed(y_prev_out) >= 16'sd2000, "EMA baseline settles >= 2000 for valid ADC = 4000");

        // 2. Normal path: ST_IDLE -> ST_PARSE -> (100,000 clocks) -> ST_ACTUATE -> ST_IDLE
        //    NO force statements! Strictly driven by valid ADC input.
        trigger_in = 1'b1;
        @(negedge clk);
        trigger_in = 1'b0;
        #1;
        check(fsm_state === ST_PARSE, "trigger moves FSM to ST_PARSE");
        check(blockade_flag === 1'b0, "valid ADC baseline keeps blockade_flag = 0");

        parse_clocks = 0;
        while (fsm_state === ST_PARSE && parse_clocks < 110000) begin
            @(negedge clk); #1;
            parse_clocks = parse_clocks + 1;
        end
        $display("  ST_PARSE dwell before ST_ACTUATE = %0d clocks", parse_clocks);
        check(parse_clocks == 100001, "ST_PARSE counts full 100,000 + 1 clocks (no 16-bit truncation)");
        check(fsm_state === ST_ACTUATE, "ST_ACTUATE cleanly reachable from valid ADC input");
        check(actuate_sfat === 1'b1, "ST_ACTUATE: actuate_sfat = 1");
        check(rf_enable === 1'b0, "ST_ACTUATE: rf_enable = 0 at entry");

        actuate_clocks = 0;
        rf_clocks = -1;
        while (fsm_state === ST_ACTUATE && actuate_clocks < 20000) begin
            if (rf_enable === 1'b1 && rf_clocks < 0) rf_clocks = actuate_clocks;
            @(negedge clk); #1;
            actuate_clocks = actuate_clocks + 1;
        end
        $display("  ST_ACTUATE dwell = %0d clocks, rf_enable asserted at %0d clocks",
                 actuate_clocks, rf_clocks);
        check(rf_clocks == 8500, "rf_enable asserted 8500 clocks into ST_ACTUATE");
        check(actuate_clocks == 10001, "ST_ACTUATE dwell is 10000 + 1 clocks");
        check(fsm_state === ST_IDLE, "ST_ACTUATE returns cleanly to ST_IDLE");
        check(fifo_full === 1'b1, "FIFO reaches full after >1024 samples");

        // 3. Nanopore blockade path: drop ADC to 500 -> ST_PARSE -> ST_CORRECT -> ST_PARSE
        adc_data = 14'd500;
        repeat (30) @(negedge clk);
        #1;
        check($signed(y_prev_out) < 16'sd2000, "EMA drops below 2000 on blockade ADC = 500");

        trigger_in = 1'b1;
        @(negedge clk);
        trigger_in = 1'b0;
        #1;
        check(fsm_state === ST_PARSE, "trigger enters ST_PARSE");
        check(blockade_flag === 1'b1, "blockade_flag asserted in ST_PARSE when y_prev < 2000");

        @(negedge clk); #1;
        check(fsm_state === ST_CORRECT, "blockade transitions FSM to ST_CORRECT");

        // Restore healthy ADC during correction so return to ST_PARSE stays healthy
        adc_data = 14'd4000;
        correct_clocks = 0;
        while (fsm_state === ST_CORRECT && correct_clocks < 3000) begin
            @(negedge clk); #1;
            correct_clocks = correct_clocks + 1;
        end
        check(correct_clocks == 1421, "ST_CORRECT WCET dwell is 1420 + 1 clocks");
        check(fsm_state === ST_PARSE, "ST_CORRECT returns to ST_PARSE after WCET");

        $display("==============================================================");
        if (errors == 0)
            $display("TB RESULT: PASS (%0d checks, 0 failures)", checks);
        else
            $display("TB RESULT: FAIL (%0d checks, %0d failures)", checks, errors);
        $display("==============================================================");
        if (errors != 0) $fatal(1, "Testbench failed");
        $finish;
    end

endmodule

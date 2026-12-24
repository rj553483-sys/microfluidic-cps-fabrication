// Self-checking testbench for ambrosium_top.v (v10.2)
// Verifies ALL RTL behaviors without any internal signal forcing:
//   1. Synchronous 1024 x 14-bit circular BRAM FIFO: reset empty state,
//      underflow protection, partial write/read-back integrity, full 1024-word
//      fill, circular overwrite when full, simultaneous read+write, and full
//      1024-word drain back to fifo_empty == 1.
//   2. Non-truncating 20-bit cycle_counter counts the full 100,000 clocks in ST_PARSE.
//   3. ST_ACTUATE is cleanly reachable from valid open-pore ADC inputs (>= 2000),
//      while blockade ADC dips (< 2000) cleanly enter ST_CORRECT for the exact
//      1,420-cycle (0.142 ms @ 10 MHz) WCET dwell and recover.

`timescale 1ns / 1ps

module tb_ambrosium_top;

    reg         clk = 1'b0;
    reg         rst_n = 1'b0;
    reg  [13:0] adc_data = 14'd0;
    reg         wr_en = 1'b0;
    reg         rd_en = 1'b0;
    reg         trigger_in = 1'b0;
    wire [1:0]  fsm_state;
    wire        actuate_sfat;
    wire        rf_enable;
    wire        ed_gate_en;
    wire        blockade_flag;
    wire [13:0] rd_data;
    wire        fifo_empty;
    wire        fifo_full;
    wire [10:0] fifo_count;
    wire [15:0] y_prev_out;

    localparam [1:0] ST_IDLE    = 2'b00;
    localparam [1:0] ST_PARSE   = 2'b01;
    localparam [1:0] ST_ACTUATE = 2'b10;
    localparam [1:0] ST_CORRECT = 2'b11;

    ambrosium_top dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .adc_data      (adc_data),
        .wr_en         (wr_en),
        .rd_en         (rd_en),
        .trigger_in    (trigger_in),
        .fsm_state     (fsm_state),
        .actuate_sfat  (actuate_sfat),
        .rf_enable     (rf_enable),
        .ed_gate_en    (ed_gate_en),
        .blockade_flag (blockade_flag),
        .rd_data       (rd_data),
        .fifo_empty    (fifo_empty),
        .fifo_full     (fifo_full),
        .fifo_count    (fifo_count),
        .y_prev_out    (y_prev_out)
    );

    always #50 clk = ~clk; // 10 MHz clock (100 ns period)

    integer checks = 0;
    integer errors = 0;
    integer parse_clocks;
    integer actuate_clocks;
    integer rf_clocks;
    integer correct_clocks;
    integer i;
    integer fifo_mismatches;
    reg [13:0] expected_word;

    function [13:0] pattern_word;
        input integer idx;
        begin
            pattern_word = (idx * 13 + 7) & 14'h3FFF;
        end
    endfunction

    task check;
        input         cond;
        input [767:0] msg;
        begin
            checks = checks + 1;
            if (cond === 1'b1)
                $display("  [PASS] %0s", msg);
            else begin
                errors = errors + 1;
                $display("  [FAIL] %0s (t=%0t, state=%b, y_prev=%0d, cnt=%0d)",
                         msg, $time, fsm_state, $signed(y_prev_out), fifo_count);
            end
        end
    endtask

    initial begin
        $display("===================================================================");
        $display("TB: ambrosium_top v10.2 (BRAM FIFO + 20-bit counter + bit-exact EMA)");
        $display("===================================================================");

        // 1. Reset check
        rst_n      = 1'b0;
        adc_data   = 14'd4000;
        wr_en      = 1'b0;
        rd_en      = 1'b0;
        trigger_in = 1'b0;
        repeat (5) @(negedge clk);
        check(fsm_state === ST_IDLE,   "reset puts FSM in ST_IDLE");
        check(ed_gate_en === 1'b1,     "ST_IDLE: ed_gate_en = 1");
        check(fifo_empty === 1'b1,     "reset sets fifo_empty = 1");
        check(fifo_full === 1'b0,      "reset clears fifo_full = 0");
        check(fifo_count === 11'd0,    "reset clears fifo_count = 0");

        // Release reset
        rst_n = 1'b1;

        // 2. FIFO underflow protection when empty
        rd_en = 1'b1;
        wr_en = 1'b0;
        repeat (3) @(negedge clk);
        #1;
        check(fifo_empty === 1'b1 && fifo_count === 11'd0,
              "FIFO underflow protected when reading while empty");
        rd_en = 1'b0;

        // 3. FIFO partial write (16 words) and exact read-back drain
        wr_en = 1'b1;
        rd_en = 1'b0;
        for (i = 0; i < 16; i = i + 1) begin
            adc_data = 14'h1000 + (i * 17);
            @(negedge clk);
        end
        wr_en = 1'b0;
        #1;
        check(fifo_empty === 1'b0,    "FIFO non-empty after 16 writes");
        check(fifo_full === 1'b0,     "FIFO not full after 16 writes");
        check(fifo_count === 11'd16,  "fifo_count == 16 after 16 writes");

        fifo_mismatches = 0;
        rd_en = 1'b1;
        for (i = 0; i < 16; i = i + 1) begin
            @(negedge clk);
            #1;
            expected_word = 14'h1000 + (i * 17);
            if (rd_data !== expected_word) begin
                fifo_mismatches = fifo_mismatches + 1;
                $display("    FIFO mismatch at i=%0d: got %0h expected %0h", i, rd_data, expected_word);
            end
        end
        rd_en = 1'b0;
        #1;
        check(fifo_mismatches == 0,   "16-word FIFO read-back data integrity 100% exact");
        check(fifo_empty === 1'b1,    "fifo_empty returns to 1 after draining 16 words");
        check(fifo_count === 11'd0,   "fifo_count returns to 0 after draining 16 words");

        // 4. Full 1024-word FIFO fill, circular overwrite, simultaneous R/W, and full drain
        wr_en = 1'b1;
        rd_en = 1'b0;
        for (i = 0; i < 1024; i = i + 1) begin
            adc_data = pattern_word(i);
            @(negedge clk);
        end
        #1;
        check(fifo_full === 1'b1,      "fifo_full asserts after 1024 writes");
        check(fifo_empty === 1'b0,     "fifo_empty is 0 when full");
        check(fifo_count === 11'd1024, "fifo_count == 1024 when full");

        // Overwrite 5 oldest words (i = 1024..1028 -> oldest surviving is index 5)
        for (i = 1024; i < 1029; i = i + 1) begin
            adc_data = pattern_word(i);
            @(negedge clk);
        end
        #1;
        check(fifo_full === 1'b1 && fifo_count === 11'd1024,
              "circular overwrite holds fifo_full == 1 and fifo_count == 1024");

        // Simultaneous read + write for 4 cycles (write 1029..1032, read 5..8)
        fifo_mismatches = 0;
        wr_en = 1'b1;
        rd_en = 1'b1;
        for (i = 0; i < 4; i = i + 1) begin
            adc_data = pattern_word(1029 + i);
            @(negedge clk);
            #1;
            expected_word = pattern_word(5 + i);
            if (rd_data !== expected_word) begin
                fifo_mismatches = fifo_mismatches + 1;
                $display("    Simul R/W mismatch at i=%0d: got %0h expected %0h", i, rd_data, expected_word);
            end
        end
        check(fifo_mismatches == 0,
              "simultaneous write+read returns exact oldest words (indices 5..8)");
        check(fifo_full === 1'b1 && fifo_count === 11'd1024,
              "simultaneous write+read preserves fifo_count == 1024");

        // Full 1024-word drain (should read indices 9..1032)
        wr_en = 1'b0;
        rd_en = 1'b1;
        fifo_mismatches = 0;
        for (i = 0; i < 1024; i = i + 1) begin
            @(negedge clk);
            #1;
            expected_word = pattern_word(9 + i);
            if (rd_data !== expected_word) begin
                fifo_mismatches = fifo_mismatches + 1;
                if (fifo_mismatches <= 5)
                    $display("    Drain mismatch at i=%0d: got %0h expected %0h", i, rd_data, expected_word);
            end
        end
        rd_en = 1'b0;
        #1;
        check(fifo_mismatches == 0,   "1024-word full BRAM FIFO drain matches all 1024 words bit-for-bit");
        check(fifo_empty === 1'b1,    "fifo_empty asserts after draining all 1024 words");
        check(fifo_full === 1'b0,     "fifo_full deasserts after draining");
        check(fifo_count === 11'd0,   "fifo_count == 0 after full drain");

        // 5. Normal FSM path: ST_IDLE -> ST_PARSE -> (100,000 clocks) -> ST_ACTUATE -> ST_IDLE
        //    Continuous 10 MHz streaming (wr_en = 1, rd_en = 0), NO force statements.
        adc_data = 14'd4000;
        wr_en    = 1'b1;
        rd_en    = 1'b0;
        repeat (40) @(negedge clk);
        #1;
        check($signed(y_prev_out) >= 16'sd2000, "EMA baseline settles >= 2000 for valid ADC = 4000");

        trigger_in = 1'b1;
        @(negedge clk);
        trigger_in = 1'b0;
        #1;
        check(fsm_state === ST_PARSE,   "trigger moves FSM to ST_PARSE");
        check(blockade_flag === 1'b0,   "valid ADC baseline keeps blockade_flag = 0");

        parse_clocks = 0;
        while (fsm_state === ST_PARSE && parse_clocks < 110000) begin
            @(negedge clk); #1;
            parse_clocks = parse_clocks + 1;
        end
        $display("  ST_PARSE dwell before ST_ACTUATE = %0d clocks", parse_clocks);
        check(parse_clocks == 100001,   "ST_PARSE counts full 100,000 + 1 clocks (no 16-bit truncation)");
        check(fsm_state === ST_ACTUATE, "ST_ACTUATE cleanly reachable from valid ADC input");
        check(actuate_sfat === 1'b1,    "ST_ACTUATE: actuate_sfat = 1");
        check(rf_enable === 1'b0,       "ST_ACTUATE: rf_enable = 0 at entry");

        actuate_clocks = 0;
        rf_clocks = -1;
        while (fsm_state === ST_ACTUATE && actuate_clocks < 20000) begin
            if (rf_enable === 1'b1 && rf_clocks < 0) rf_clocks = actuate_clocks;
            @(negedge clk); #1;
            actuate_clocks = actuate_clocks + 1;
        end
        $display("  ST_ACTUATE dwell = %0d clocks, rf_enable asserted at %0d clocks",
                 actuate_clocks, rf_clocks);
        check(rf_clocks == 8500,        "rf_enable asserted 8500 clocks into ST_ACTUATE");
        check(actuate_clocks == 10001,  "ST_ACTUATE dwell is 10000 + 1 clocks");
        check(fsm_state === ST_IDLE,    "ST_ACTUATE returns cleanly to ST_IDLE");
        check(fifo_full === 1'b1,       "FIFO reaches full after >1024 streamed samples");

        // 6. Nanopore blockade path: drop ADC to 500 -> ST_PARSE -> ST_CORRECT -> ST_PARSE
        adc_data = 14'd500;
        repeat (30) @(negedge clk);
        #1;
        check($signed(y_prev_out) < 16'sd2000, "EMA drops below 2000 on blockade ADC = 500");

        trigger_in = 1'b1;
        @(negedge clk);
        trigger_in = 1'b0;
        #1;
        check(fsm_state === ST_PARSE,   "trigger enters ST_PARSE");
        check(blockade_flag === 1'b1,   "blockade_flag asserted in ST_PARSE when y_prev < 2000");

        @(negedge clk); #1;
        check(fsm_state === ST_CORRECT, "blockade transitions FSM to ST_CORRECT");

        // Restore healthy ADC during correction so return to ST_PARSE stays healthy
        adc_data = 14'd4000;
        correct_clocks = 0;
        while (fsm_state === ST_CORRECT && correct_clocks < 3000) begin
            @(negedge clk); #1;
            correct_clocks = correct_clocks + 1;
        end
        check(correct_clocks == 1421,   "ST_CORRECT WCET dwell is 1420 + 1 clocks (0.142 ms @ 10 MHz)");
        check(fsm_state === ST_PARSE,   "ST_CORRECT returns to ST_PARSE after 0.142 ms WCET");

        $display("===================================================================");
        if (errors == 0)
            $display("TB RESULT: PASS (%0d checks, 0 failures)", checks);
        else
            $display("TB RESULT: FAIL (%0d checks, %0d failures)", checks, errors);
        $display("===================================================================");
        if (errors != 0) $fatal(1, "Testbench failed");
        $finish;
    end

endmodule

// Project AMBROSIUM v10.2: Monolithic Cyber-Physical Microfluidic Core
// Module: ambrosium_top.v
// Target Device: AMD/Xilinx Artix-7 (XC7A100T-2CSG324C)
// Synthesizable Verilog-2005 FSM Core & 10 MHz Circular BRAM FIFO Pipeline
// Author: Jacob (Jake) James Rasmussen (ORCID: 0009-0009-7084-6523)
//
// RTL History:
//   v10.1:
//     1. Widened cycle_counter from 16 bits to 20 bits (reg [19:0]) so 20'd100000
//        does NOT truncate to 34464 (16'd100000 & 16'hFFFF).
//     2. Replaced high-pass difference filter with a low-pass EMA baseline
//        tracker y[n] = (7*y[n-1] + x[n]) >>> 3 so open-pore ADC levels
//        (>= 2000) reach ST_ACTUATE while blockade dips (< 2000) enter ST_CORRECT.
//   v10.2 (Remediation Pass):
//     1. Added real synchronous FIFO read/write interface (wr_en, rd_en, rd_data,
//        fifo_empty, fifo_full, fifo_count) with Simple Dual-Port (1W1R) BRAM
//        inference (RAMB18E1 on Artix-7 XC7A100T) so fifo_mem is genuinely
//        written, synthesized into Block RAM, and read back.
//     2. Removed dead registers x_prev and x_curr left over from the v10.0
//        high-pass filter, and expressed the bit-exact EMA recurrence as
//        y[n] = y[n-1] + ((x[n] - y[n-1]) >>> 3) (algebraically identical to
//        (7*y[n-1] + x[n]) >>> 3 in two's complement, requiring zero DSP48E1
//        multipliers and zero unused wire bits). Passes Verilator
//        --lint-only -Wall with 0 warnings.

`timescale 1ns / 1ps

module ambrosium_top (
    input  wire        clk,           // 10 MHz Parallel Clock
    input  wire        rst_n,         // Active-Low System Reset
    input  wire [13:0] adc_data,      // 14-bit Parallel ADC Stream
    input  wire        wr_en,         // Synchronous FIFO Write Enable (ADC valid)
    input  wire        rd_en,         // Synchronous FIFO Read Enable
    input  wire        trigger_in,    // Microfluidic Trigger Pulse
    output reg  [1:0]  fsm_state,     // Moore FSM State Output
    output reg         actuate_sfat,  // 10,000-Channel SFAT MEMS Control Pulse
    output reg         rf_enable,     // WR-340 2.45 GHz Microwave Gelation Gate
    output reg         ed_gate_en,    // Active Electrodialysis Ion Gate Enable
    output reg         blockade_flag, // Microsecond Nanopore Blockade Signal
    output reg  [13:0] rd_data,       // 14-bit Synchronous FIFO Read Data
    output wire        fifo_empty,    // 1024-Word FIFO Empty Indicator
    output wire        fifo_full,     // 1024-Word FIFO Full / Circular-Overwrite Indicator
    output reg  [10:0] fifo_count,    // 1024-Word FIFO Occupancy (0..1024)
    output reg  [15:0] y_prev_out     // Baseline-Filtered ADC Value (Signed 16-bit)
);

    localparam [1:0] ST_IDLE     = 2'b00;
    localparam [1:0] ST_PARSE    = 2'b01;
    localparam [1:0] ST_ACTUATE  = 2'b10;
    localparam [1:0] ST_CORRECT  = 2'b11;

    // Biophysical Guard Threshold (y_prev < 16'sd2000 indicates nanopore blockade)
    localparam signed [15:0] GUARD_THRESHOLD = 16'sd2000;

    // 20-bit dwell thresholds (max 1,048,575; prevents 16-bit truncation of 100000)
    localparam [19:0] PARSE_TIMEOUT_CYCLES   = 20'd100000; // 10.0 ms @ 10 MHz
    localparam [19:0] RF_ENABLE_DELAY_CYCLES = 20'd8500;   // 0.85 ms delay
    localparam [19:0] ACTUATE_DWELL_CYCLES   = 20'd10000;  // 1.00 ms actuation
    localparam [19:0] CORRECT_WCET_CYCLES    = 20'd1420;   // 0.142 ms WCET @ 10 MHz

    reg signed [15:0] y_prev;

    // Circular FIFO Buffer (1024 words x 14-bit, Simple Dual-Port Block RAM)
    reg [13:0] fifo_mem [0:1023];
    reg [9:0]  write_ptr;
    reg [9:0]  read_ptr;

    assign fifo_empty = (fifo_count == 11'd0);
    assign fifo_full  = (fifo_count == 11'd1024);

    wire do_read = rd_en && !fifo_empty;

    // Bit-exact low-pass EMA: y[n] = y[n-1] + ((x[n] - y[n-1]) >>> 3)
    // Identical to (7*y[n-1] + x[n]) >>> 3 for all 14-bit unsigned adc_data (0..16383)
    // and y_prev in [0, 16383], with zero overflow and zero unused bits.
    wire signed [15:0] adc_signed = $signed({2'b00, adc_data});
    wire signed [15:0] ema_diff   = adc_signed - y_prev;
    wire signed [15:0] ema_next   = y_prev + (ema_diff >>> 3);

    // Synchronous Simple Dual-Port (1W1R) BRAM block (no async reset on memory/rd_data
    // so Xilinx 7-series synthesis infers RAMB18E1 cleanly).
    always @(posedge clk) begin
        if (wr_en) begin
            fifo_mem[write_ptr] <= adc_data;
        end
        if (do_read) begin
            rd_data <= fifo_mem[read_ptr];
        end
    end

    // EMA state and FIFO pointer/occupancy management
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            y_prev     <= 16'sd0;
            write_ptr  <= 10'd0;
            read_ptr   <= 10'd0;
            fifo_count <= 11'd0;
        end else begin
            // Low-pass EMA baseline filter: y[n] = (7/8)*y[n-1] + (1/8)*x[n]
            y_prev <= ema_next;

            case ({wr_en, do_read})
                2'b10: begin
                    // Write only
                    write_ptr <= write_ptr + 10'd1;
                    if (!fifo_full) begin
                        fifo_count <= fifo_count + 11'd1;
                    end else begin
                        // Circular overwrite when full: advance read_ptr to oldest sample
                        read_ptr <= read_ptr + 10'd1;
                    end
                end
                2'b01: begin
                    // Read only
                    read_ptr   <= read_ptr + 10'd1;
                    fifo_count <= fifo_count - 11'd1;
                end
                2'b11: begin
                    // Simultaneous write + read: count unchanged
                    write_ptr <= write_ptr + 10'd1;
                    read_ptr  <= read_ptr + 10'd1;
                end
                default: begin
                    // Idle: hold pointers and count
                end
            endcase
        end
    end

    always @(posedge clk) begin
        y_prev_out <= y_prev;
    end

    reg [1:0]  next_state;
    reg [19:0] cycle_counter; // 20-bit counter: holds 20'd100000 without truncation

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fsm_state     <= ST_IDLE;
            cycle_counter <= 20'd0;
        end else begin
            fsm_state <= next_state;
            if (fsm_state == next_state) begin
                cycle_counter <= cycle_counter + 20'd1;
            end else begin
                cycle_counter <= 20'd0;
            end
        end
    end

    always @(*) begin
        next_state    = fsm_state;
        actuate_sfat  = 1'b0;
        rf_enable     = 1'b0;
        ed_gate_en    = 1'b0;
        blockade_flag = 1'b0;

        case (fsm_state)
            ST_IDLE: begin
                ed_gate_en = 1'b1; // Maintain active desalting
                if (trigger_in) begin
                    next_state = ST_PARSE;
                end
            end

            ST_PARSE: begin
                ed_gate_en = 1'b1;
                if (y_prev < GUARD_THRESHOLD) begin
                    blockade_flag = 1'b1;
                    next_state    = ST_CORRECT;
                end else if (cycle_counter >= PARSE_TIMEOUT_CYCLES) begin
                    next_state = ST_ACTUATE;
                end
            end

            ST_ACTUATE: begin
                actuate_sfat = 1'b1; // Trigger SFAT MEMS array
                ed_gate_en   = 1'b1;
                if (cycle_counter >= RF_ENABLE_DELAY_CYCLES) begin
                    rf_enable = 1'b1; // Trigger WR-340 RF flash gelation
                end
                if (cycle_counter >= ACTUATE_DWELL_CYCLES) begin
                    next_state = ST_IDLE;
                end
            end

            ST_CORRECT: begin
                blockade_flag = 1'b1;
                ed_gate_en    = 1'b1;
                actuate_sfat  = 1'b1;
                if (cycle_counter >= CORRECT_WCET_CYCLES) begin // WCET = 1420 clocks (0.142 ms @ 10 MHz)
                    next_state = ST_PARSE;
                end
            end

            default: next_state = ST_IDLE;
        endcase
    end

endmodule

## =============================================================================
## constraints/artix7_xc7a100t.xdc
## CANONICAL ARTIX-7 XC7A100T CONSTRAINTS - Project AMBROSIUM (microfluidic-cps-fabrication)
##
## CANONICAL TARGET / CLOCK (reconciled 2026-12-24):
##   Device: AMD/Xilinx Artix-7 XC7A100T, matching
##           - src/ambrosium_top.v header: "Target Device: AMD/Xilinx Artix-7 (XC7A100T-2CSG324C)"
##           - data/ambrosium_v10_verification.json: "AMD/Xilinx Artix-7 (XC7A100T)"
##   Clock:  10 MHz functional clock, matching
##           - src/ambrosium_top.v: "input wire clk, // 10 MHz Parallel Clock" and
##             PARSE_TIMEOUT_CYCLES = 20'd100000 // 10.0 ms @ 10 MHz
##           - data/ambrosium_v10_verification.json: "Sampling Bus / Resolution": "10 MHz, 14-bit Parallel ADC"
##   Period 100.000 ns, 50% duty cycle (rising edge 0.000 ns, falling edge 50.000 ns).
##
## This file supersedes the earlier constraints/artix7_xc7a35t.xdc template
## (XC7A35T, 100 MHz / 10.000 ns timing target), which has been removed so that
## only one canonical constraints file exists.
##
## STATUS: TEMPLATE PINOUT ONLY. This file has NOT been used to implement a bitstream,
## and no post-implementation timing report or board capture exists.
## Pin locations below are PLACEHOLDERS ("<PIN_xx>") and must be replaced with the
## pinout of the specific XC7A100T board before synthesis/implementation.
## =============================================================================

## ---- Clock -----------------------------------------------------------------
## 10 MHz canonical functional clock (period 100.000 ns, 50% duty cycle) on port clk
create_clock -period 100.000 -waveform {0 50.000} -name sys_clk [get_ports clk]

## ---- Template pin definitions (Artix-7 XC7A100T, PACKAGE PIN placeholders) ----
## Clock and reset
# set_property PACKAGE_PIN <PIN_CLK>   [get_ports clk]
# set_property IOSTANDARD LVCMOS33     [get_ports clk]
# set_property PACKAGE_PIN <PIN_RSTN>  [get_ports rst_n]
# set_property IOSTANDARD LVCMOS33     [get_ports rst_n]

## 14-bit parallel ADC stream (adc_data[13:0])
# set_property PACKAGE_PIN <PIN_ADC_00> [get_ports {adc_data[0]}]
# set_property PACKAGE_PIN <PIN_ADC_01> [get_ports {adc_data[1]}]
# set_property PACKAGE_PIN <PIN_ADC_02> [get_ports {adc_data[2]}]
# set_property PACKAGE_PIN <PIN_ADC_03> [get_ports {adc_data[3]}]
# set_property PACKAGE_PIN <PIN_ADC_04> [get_ports {adc_data[4]}]
# set_property PACKAGE_PIN <PIN_ADC_05> [get_ports {adc_data[5]}]
# set_property PACKAGE_PIN <PIN_ADC_06> [get_ports {adc_data[6]}]
# set_property PACKAGE_PIN <PIN_ADC_07> [get_ports {adc_data[7]}]
# set_property PACKAGE_PIN <PIN_ADC_08> [get_ports {adc_data[8]}]
# set_property PACKAGE_PIN <PIN_ADC_09> [get_ports {adc_data[9]}]
# set_property PACKAGE_PIN <PIN_ADC_10> [get_ports {adc_data[10]}]
# set_property PACKAGE_PIN <PIN_ADC_11> [get_ports {adc_data[11]}]
# set_property PACKAGE_PIN <PIN_ADC_12> [get_ports {adc_data[12]}]
# set_property PACKAGE_PIN <PIN_ADC_13> [get_ports {adc_data[13]}]
# set_property IOSTANDARD LVCMOS33      [get_ports {adc_data[*]}]

## Trigger input
# set_property PACKAGE_PIN <PIN_TRIG>  [get_ports trigger_in]
# set_property IOSTANDARD LVCMOS33     [get_ports trigger_in]

## Outputs: FSM state, actuator / gate controls, flags, baseline monitor
# set_property PACKAGE_PIN <PIN_FSM_0> [get_ports {fsm_state[0]}]
# set_property PACKAGE_PIN <PIN_FSM_1> [get_ports {fsm_state[1]}]
# set_property PACKAGE_PIN <PIN_SFAT>  [get_ports actuate_sfat]
# set_property PACKAGE_PIN <PIN_RF>    [get_ports rf_enable]
# set_property PACKAGE_PIN <PIN_ED>    [get_ports ed_gate_en]
# set_property PACKAGE_PIN <PIN_BLK>   [get_ports blockade_flag]
# set_property PACKAGE_PIN <PIN_FIFO>  [get_ports fifo_full]
# set_property PACKAGE_PIN <PIN_Y_00>  [get_ports {y_prev_out[0]}]
#   ... y_prev_out[1] .. y_prev_out[15] -> <PIN_Y_01> .. <PIN_Y_15>
# set_property IOSTANDARD LVCMOS33     [get_ports {fsm_state[*] actuate_sfat rf_enable ed_gate_en blockade_flag fifo_full y_prev_out[*]}]

## ---- Configuration ----------------------------------------------------------
# set_property CFGBVS VCCO        [current_design]
# set_property CONFIG_VOLTAGE 3.3 [current_design]

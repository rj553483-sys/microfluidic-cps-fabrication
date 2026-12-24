## =============================================================================
## constraints/artix7_xc7a35t.xdc
## TARGET ARTIX-7 XC7A35T CONSTRAINT **TEMPLATE** - Project AMBROSIUM (microfluidic-cps-fabrication)
##
## STATUS: TEMPLATE ONLY. This file has NOT been used to implement a bitstream,
## and no post-implementation timing report or board capture exists.
## Pin locations below are PLACEHOLDERS ("<PIN_xx>") and must be replaced with the
## pinout of the specific XC7A35T development board before synthesis/implementation.
##
## CLOCK NOTE: src/ambrosium_top.v documents its functional clock as 10 MHz
## (100,000 cycles = 10.0 ms dwell). The 10.000 ns (100 MHz) constraint requested
## for this template is a conservative board-oscillator timing target: a design that
## meets 100 MHz also meets the 10 MHz functional clock. Neither target has been
## checked by an implementation run.
## Device note: data/ambrosium_v10_verification.json lists "AMD/Xilinx Artix-7
## (XC7A100T)"; this template targets the smaller XC7A35T as the intended low-cost
## bring-up board. The RTL itself is device-agnostic Verilog-2005.
## =============================================================================

## ---- Clock -----------------------------------------------------------------
## 100 MHz timing target (period 10.000 ns) on port clk
create_clock -period 10.000 -name sys_clk [get_ports clk]

## ---- Template pin definitions (Artix-7 XC7A35T, PACKAGE PIN placeholders) ----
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

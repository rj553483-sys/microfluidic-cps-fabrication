# constraints/

`artix7_xc7a100t.xdc` is the **canonical Artix-7 XC7A100T constraints file**: it targets the `XC7A100T` device named in the `src/ambrosium_top.v` header (`XC7A100T-2CSG324C`) and in `data/ambrosium_v10_verification.json`, and defines `create_clock -period 100.000 -waveform {0 50.000} -name sys_clk [get_ports clk]` — the **10 MHz** functional clock documented by the RTL (`10 MHz Parallel Clock`; 100,000 cycles = 10.0 ms dwell) and the verification JSON (`10 MHz, 14-bit Parallel ADC`).

It supersedes the earlier `artix7_xc7a35t.xdc` template (XC7A35T, 100 MHz / 10.000 ns timing target), which was removed on 2026-12-24 so that only one canonical constraints file exists.

It has not been used for implementation, and the pin placeholders must be filled in for the chosen XC7A100T board.

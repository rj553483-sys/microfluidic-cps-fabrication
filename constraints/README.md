# constraints/

`artix7_xc7a35t.xdc` is a **target Artix-7 XC7A35T template**: it defines `create_clock -period 10.000 -name sys_clk [get_ports clk]` (100 MHz timing target) and placeholder pin definitions. It has not been used for implementation, and the pin placeholders must be filled in for the chosen board. The RTL header documents a 10 MHz functional clock; see the clock note in the XDC.

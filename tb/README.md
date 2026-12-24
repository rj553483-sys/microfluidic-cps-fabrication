# tb/ — Simulation Testbench

The self-checking testbench is **`tests/tb_ambrosium_top.v`**. It runs **20 assertions** and prints `TB RESULT: PASS (20 checks, 0 failures)` on success. It is kept at `tests/` so existing CI paths stay valid.

Waveform dumps (`*.vcd`) and compiled snapshots (`*.vvp`) are ignored by `.gitignore`.

Evidence status: **RTL simulation only** (Icarus Verilog `iverilog`/`vvp`). No Artix-7 board capture (oscilloscope / logic analyzer) has been recorded. See the Verification Evidence Table in the root `README.md`.

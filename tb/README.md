# tb/ — Simulation Testbench

The self-checking testbench is **`tests/tb_ambrosium_top.v`**. It runs **39 assertions** (covering the 1024 × 14-bit synchronous BRAM FIFO write/fill/circular-overwrite/simultaneous-R/W/drain integrity, 20-bit counter, EMA guard, and 1,420-cycle `0.142 ms` WCET) and prints `TB RESULT: PASS (39 checks, 0 failures)` on success. It is kept at `tests/` so existing CI paths stay valid.

Waveform dumps (`*.vcd`) and compiled snapshots (`*.vvp`) are ignored by `.gitignore`.

Evidence status: **RTL simulation + open-source Yosys logic synthesis + Verilator lint only**. No Vivado place-and-route, static timing analysis, or Artix-7 board capture (oscilloscope / logic analyzer) has been recorded. See the Verification Evidence Table in the root `README.md`.

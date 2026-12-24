# rtl/ — Synthesizable RTL

The synthesizable top module is **`src/ambrosium_top.v`** (v10.2, Verilog-2005, 20-bit `cycle_counter`, bit-exact EMA baseline tracker, and synchronous 1024 × 14-bit Simple Dual-Port `RAMB18E1` circular FIFO).

It is intentionally kept at `src/ambrosium_top.v` so the existing GitHub Actions job, testbench command, and figure generator keep working unchanged:

```bash
verilator --lint-only -Wall src/ambrosium_top.v
iverilog -g2005 -Wall -o tb_ambrosium_top.vvp src/ambrosium_top.v tests/tb_ambrosium_top.v
vvp tb_ambrosium_top.vvp
```

| Logical role | Path |
|---|---|
| RTL top | `src/ambrosium_top.v` |
| Testbench | `tests/tb_ambrosium_top.v` (see `tb/README.md`) |
| Constraints (canonical XC7A100T, 10 MHz) | `constraints/artix7_xc7a100t.xdc` |

Checksums for these files are recorded in `data/manifest.json`.

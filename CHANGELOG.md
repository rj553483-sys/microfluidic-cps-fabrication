# Changelog

## v10.1.0 — 2026-12-23 (RTL Verification & Convective Robin Thermal Fixes)

### Fixed
- **20-bit Cycle Counter (`src/ambrosium_top.v`):** Widened `cycle_counter` from 16 bits to 20 bits (`reg [19:0]`) so `20'd100000` no longer truncates to `34464` in `ST_PARSE`.
- **ADC Baseline Filter & `ST_ACTUATE` Reachability (`src/ambrosium_top.v`):** Replaced high-pass filter with low-pass EMA baseline tracker so valid open-pore ADC inputs ($\ge 2000$) cleanly reach `ST_ACTUATE` while blockade dips ($< 2000$) cleanly enter `ST_CORRECT`.
- **Self-Checking Verilog Testbench (`tests/tb_ambrosium_top.v`):** Removed `force dut.y_prev` workaround and explicitly verified full 100,000-cycle dwell, clean `ST_ACTUATE` entry from valid ADC stimulus, and blockade `ST_CORRECT` recovery under `iverilog` + `vvp`.
- **Thermal Solver Boundary Conditions (`src/cfl_proof.py`):** Replaced isothermal $25\,^\circ\text{C}$ Dirichlet walls with convective Robin boundary conditions ($h = 330\text{ W/m}^2\text{K}$), yielding $T_{\max} \approx 69.3\,^\circ\text{C}$ inside the $65\text{--}72\,^\circ\text{C}$ gelation window.

### Added
- Python unit tests in `tests/test_thermal.py`.

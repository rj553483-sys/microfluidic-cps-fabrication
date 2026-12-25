# Changelog

## v10.2.1 — 2026-12-24 (Batch 2 checklist)

- Separated the Figure 1 ST_ACTUATE and ST_CORRECT callouts, moved the Figure 2 legend off the Dirichlet curve so the isothermal-pinning arrow is visible, and widened the gap between Figure 2 panels. Added an abstract scope sentence limiting claims to verified RTL simulation and 1D PDE co-simulation. Added REPRODUCIBILITY.md, LICENSE-CC-BY-4.0.txt, and a README Scope & Limitations box.


## v10.2.0 — 2026-12-24 (RTL BRAM FIFO Remediation, Zero-Warning Lint & Ground-Truth Audit Fixes)

### Fixed
- **Synthesizable 1024 × 14-bit Circular BRAM FIFO (`src/ambrosium_top.v`):** Added a real synchronous Simple Dual-Port (1W1R) read/write interface (`wr_en`, `rd_en`, `rd_data`, `fifo_empty`, `fifo_full`, `fifo_count`) with a reset-free synchronous memory block so Yosys 0.52 (`synth_xilinx -family xc7`) infers a real Xilinx 7-series **`RAMB18E1`** Block RAM primitive (previously optimized away to `0 BRAM` because `fifo_mem` was never read).
- **Zero-Warning Verilator Lint (`src/ambrosium_top.v`):** Removed dead registers `x_prev` and `x_curr` left over from the v10.0 high-pass filter, and expressed the bit-exact EMA recurrence as `y[n] = y[n-1] + ((x[n] - y[n-1]) >>> 3)` (algebraically identical to `(7*y[n-1] + x[n]) >>> 3` in two's complement, requiring `0 DSP48E1` multipliers and zero unused wire bits). `verilator --lint-only -Wall src/ambrosium_top.v` now exits `0` with **0 warnings**.
- **Updated Open-Source Synthesis Report (`data/yosys_synthesis_report.json`):** Regenerated via `scripts/run_open_source_synthesis.py`: 359 cells = 98 LUTs (LUT2–LUT6), 85 flip-flops (69 FDCE + 16 FDRE), 27 CARRY4, 2 MUXF7, 1 MUXF8, 0 DSP48E1, **1 RAMB18E1**, 1 BUFG, 19 IBUF, 49 OBUF, 76 INV; Verilator exit code 0, 0 warnings.
- **WCET 10× Labeling Correction:** Corrected `WCET = 1.42 ms` to exact **`0.142 ms`** (`1,420 cycles @ 10 MHz`) across `data/ambrosium_v10_verification.json`, `scripts/generate_figures.py`, `figures/figure5_vector.svg`, `scripts/build_docs.py`, and `README.md`.
- **Honest Verification Status Labels (`data/ambrosium_v10_verification.json`, `README.md`):** Replaced all false bare `"Verified"` labels on unexecuted hardware/bench subsystems with `"Simulation + Open-Source Synthesis Only"` / `"Pending Hardware Bench"`.
- **Stale CSV Column Header (`data/translocation_10mhz.csv`):** Renamed `baseline_hp_filtered_pA` to `simulated_ma_baseline_subtracted_pA` and updated provenance documentation in `data/manifest.json`.

### Added
- **Expanded Verilog Testbench (`tests/tb_ambrosium_top.v`):** Expanded from 20 to **39 self-checking assertions** (zero forced signals), exercising FIFO underflow protection, 16-word write/drain integrity, full 1024-word fill, circular overwrite when full, simultaneous write+read, full 1024-word bit-exact read-back drain, 100,000-cycle `ST_PARSE` dwell, and 1,420-cycle (`0.142 ms`) `ST_CORRECT` WCET.
- **CI Lint Gate & Expanded Pytest Suite:** Added `verilator --lint-only -Wall src/ambrosium_top.v` to `.github/workflows/python-test.yml` and expanded `tests/test_synthesis_benchmarks.py` to **10/10 pytest** assertions enforcing `RAMB18E1 >= 1`, 0 Verilator warnings, exact `0.142 ms` WCET, honest status labels, and updated CSV header.
- Updated `data/manifest.json` (100% SHA-256 verified).

## Peer Benchmark & Open-Source Synthesis — 2026-12-24

- Ran real open-source logic synthesis of `src/ambrosium_top.v` with Yosys 0.52 (`synth_xilinx -family xc7 -top ambrosium_top`) and Verilator 5.032 lint (`--lint-only -Wall`); saved `data/yosys_synthesis_report.json` with the unmodified Yosys `stat -json` output, clearly labeled as open-source Yosys synthesis, NOT Vivado place-and-route, timing, or board capture.
  - Result: 227 cells = 54 LUTs (LUT2–LUT6), 65 flip-flops (49 FDCE + 16 FDRE), 13 CARRY4, 1 DSP48E1, 1 BUFG, 17 IBUF, 23 OBUF, 53 INV; 0 BRAM / 0 memories.
  - Finding: the 1024-word x 14-bit circular FIFO `fifo_mem` is written but never read, so Verilator reports `UNUSEDSIGNAL fifo_mem` and Yosys removes it ("Replacing memory \fifo_mem with list of registers", then optimized away). `x_prev` is also written but never read. RTL left unchanged pending an author decision.
- Added `scripts/run_open_source_synthesis.py` to regenerate the synthesis/lint report.
- Added `data/peer_benchmarks.json`: XC7A100T resources verified from Xilinx DS180 Table 2 (101,440 logic cells, 15,850 slices, 63,400 LUTs, 126,800 FFs, 240 DSP48E1, 135 BRAM36) plus 5 verified peer-reviewed papers (DOIs) and 5 open-source repositories.
- Added `tests/test_synthesis_benchmarks.py` (4 tests) checking the report matches the current RTL SHA-256, derived counts match the raw stat output, utilization fits the XC7A100T, and benchmark DOIs are well formed. pytest is now 6/6.
- Updated the README Verification Evidence Table with the open-source synthesis row; Vivado implementation and board capture remain not performed.
- Updated `data/manifest.json`.

## Repository Metadata Polish - 2026-12-24

- Added live GitHub Actions CI badge to `README.md` and a Zenodo DOI badge.
- Restored the full standard MIT License text in `LICENSE` (previously truncated), so GitHub detects the license as MIT. The prose/figures licensing note remains in `README.md`.
- Synchronized `CITATION.cff` (author Jacob James Rasmussen, ORCID 0009-0009-7084-6523).
- Added `.zenodo.json` deposition metadata (used by Zenodo for any future archived release).

## Final Compliance Cleanup — 2026-12-24 (Canonical FPGA Target / Clock)

- Reconciled the FPGA target and clock to the verified base truth: **Artix-7 XC7A100T at 10 MHz**, as stated in the `src/ambrosium_top.v` header (`XC7A100T-2CSG324C`, `10 MHz Parallel Clock`) and in `data/ambrosium_v10_verification.json` (`XC7A100T`; `10 MHz, 14-bit Parallel ADC`).
- Added `constraints/artix7_xc7a100t.xdc` with `create_clock -period 100.000 -waveform {0 50.000} -name sys_clk [get_ports clk]` (100.000 ns period, 50% duty cycle) and placeholder pins; still not implemented and not board-captured.
- Removed the obsolete `constraints/artix7_xc7a35t.xdc` template (XC7A35T, 100 MHz / 10.000 ns) so only one canonical constraints file exists (its content remains in git history at `e8030dd`).
- Updated `README.md`, `constraints/README.md`, `rtl/README.md`, and `data/manifest.json` (path + SHA-256) accordingly.

## Compliance Pass — 2026-12-24 (GitHub Repository Compliance Checklist)

- Added Tier 1 Active Hardware/RTL Candidate Scope & Status banner, Verification Evidence Table (RTL-simulated iverilog/vvp 20/20 + pytest 2/2 vs. board-captured evidence pending), and code vs. prose/figures licensing note.
- Added `rtl/`, `tb/` layout notes (RTL and testbench kept at `src/` and `tests/` so CI paths stay valid) and `constraints/artix7_xc7a35t.xdc` Artix-7 XC7A35T template (`create_clock -period 10.000`, placeholder pins).
- Added `.gitignore`, `pyproject.toml`, `data/manifest.json` (SHA-256) and `scripts/validate_manifest.py`; CI now validates the manifest.


## v10.1.0 — 2026-12-23 (RTL Verification & Convective Robin Thermal Fixes)

### Fixed
- **20-bit Cycle Counter (`src/ambrosium_top.v`):** Widened `cycle_counter` from 16 bits to 20 bits (`reg [19:0]`) so `20'd100000` no longer truncates to `34464` in `ST_PARSE`.
- **ADC Baseline Filter & `ST_ACTUATE` Reachability (`src/ambrosium_top.v`):** Replaced high-pass filter with low-pass EMA baseline tracker so valid open-pore ADC inputs ($\ge 2000$) cleanly reach `ST_ACTUATE` while blockade dips ($< 2000$) cleanly enter `ST_CORRECT`.
- **Self-Checking Verilog Testbench (`tests/tb_ambrosium_top.v`):** Removed `force dut.y_prev` workaround and explicitly verified full 100,000-cycle dwell, clean `ST_ACTUATE` entry from valid ADC stimulus, and blockade `ST_CORRECT` recovery under `iverilog` + `vvp`.
- **Thermal Solver Boundary Conditions (`src/cfl_proof.py`):** Replaced isothermal $25\,^\circ\text{C}$ Dirichlet walls with convective Robin boundary conditions ($h = 330\text{ W/m}^2\text{K}$), yielding $T_{\max} \approx 69.3\,^\circ\text{C}$ inside the $65\text{--}72\,^\circ\text{C}$ gelation window.

### Added
- Python unit tests in `tests/test_thermal.py`.

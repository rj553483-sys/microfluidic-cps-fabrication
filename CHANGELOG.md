# Changelog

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

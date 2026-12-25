# Project AMBROSIUM v10.2: Monolithic Cyber-Physical Microfluidic Fabrication

## Scope & Limitations

> **(a) Claim tested:** whether the 20-bit Artix-7 safety-controller RTL (`src/ambrosium_top.v`) passes its self-checking Icarus Verilog testbench and whether the 1D convective-Robin thermal PDE reaches the 65–72 °C gelation window within the CFL bound.  
> **(b) Not proven:** all evidence is simulation (RTL simulation, Yosys synthesis, Verilator lint, 1D PDE co-simulation); no Artix-7 board, microfluidic device, or hydrogel cure has been fabricated or measured.  
> **(c) Would falsify it:** a failing testbench assertion or counter truncation in RTL simulation, a board measurement that disagrees with the simulated FSM/counter timing, or a measured cure temperature outside the simulated Robin-BC profile.  


![Version](https://img.shields.io/badge/version-v10.2.1%20(Ambrosium%20v10%20RTL)-0F4C81)
![Verilog](https://img.shields.io/badge/iverilog%20RTL-39%2F39%20passing-16A34A)
![Pytest](https://img.shields.io/badge/pytest-10%2F10%20passing-16A34A)
![License](https://img.shields.io/badge/license-MIT-4B5563)
[![CI](https://github.com/rj553483-sys/microfluidic-cps-fabrication/actions/workflows/python-test.yml/badge.svg)](https://github.com/rj553483-sys/microfluidic-cps-fabrication/actions/workflows/python-test.yml)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25605709.svg)](https://doi.org/10.5281/zenodo.25605709)

> **Manuscript:** *"Project AMBROSIUM v10.2.0: Monolithic Cyber-Physical Microfluidic Fabrication with Verified 20-Bit Artix-7 RTL, Convective Robin Flash-Gelation, and 10 MHz Nanopore Metrology"*  
> **Author:** Jacob J. Rasmussen — Independent Researcher, Wisconsin, USA; ORCID: [`0009-0009-7084-6523`](https://orcid.org/0009-0009-7084-6523)  
> **Archive:** Previous Zenodo version DOI [10.5281/zenodo.25612165](https://doi.org/10.5281/zenodo.25612165) (v10.2.0); Zenodo concept DOI [10.5281/zenodo.25605709](https://doi.org/10.5281/zenodo.25605709) (all versions)

---

## Scope & Status (Compliance Pass, 2026-12-24)

> **Tier 1 — Active Hardware/RTL Candidate.** Scope is deliberately narrow: the synthesizable 20-bit Artix-7 safety-controller RTL (`src/ambrosium_top.v`) and the 1D convective-Robin thermal / CFL solver. All verification evidence to date is **simulation-based**; no physical Artix-7 board has been programmed or measured.

> **Licensing:** Source code (Python, Verilog, scripts) and configuration files are released under the MIT License ([`LICENSE`](LICENSE)). Manuscript prose, documentation text, and figures are licensed under CC BY 4.0 ([`LICENSE-CC-BY-4.0.txt`](LICENSE-CC-BY-4.0.txt)).

### Verification Evidence Table

| Evidence class | Artifact / command | Result | Status |
|---|---|---|---|
| RTL-simulated | `iverilog -g2005 -Wall -o tb.vvp src/ambrosium_top.v tests/tb_ambrosium_top.v && vvp tb.vvp` | 39/39 self-checking assertions (FSM + full 1024-word BRAM FIFO read/write/overwrite/drain), `TB RESULT: PASS` | **Verified in simulation** |
| RTL-simulated (waveform) | Figure 1 live Icarus Verilog waveform | FSM / counter / EMA traces from `vvp` | **Verified in simulation** |
| Python continuum & synthesis tests | `python -m pytest -v` and `python src/cfl_proof.py` | 10/10 pytest (CFL/Robin + Yosys BRAM + Verilator 0-warning + provenance checks); `r = 0.0572`, `T_max = 66.55 °C` | **Verified in simulation** |
| Constraints | `constraints/artix7_xc7a100t.xdc` | XC7A100T, 10 MHz clock (`-period 100.000`) + placeholder pins | **Canonical template pinout** (not implemented) |
| Open-source synthesis (logic mapping only) | `python scripts/run_open_source_synthesis.py` (Yosys 0.52 `synth_xilinx -family xc7` + Verilator 5.032 lint), `data/yosys_synthesis_report.json` | 98 LUTs, 85 flip-flops, 27 CARRY4, 0 DSP48E1, **1 RAMB18E1** (1024x14 BRAM FIFO); Verilator `--lint-only -Wall`: **0 warnings** | **Synthesized with open-source Yosys only** (not Vivado) |
| Peer benchmark reference data | `data/peer_benchmarks.json` | XC7A100T resources (DS180 Table 2) + 5 verified peer-reviewed papers with DOIs | **Reference data** |
| Synthesis / implementation | Vivado synthesis, place & route, timing report | — | **Not yet performed** |
| Board-captured hardware | Artix-7 oscilloscope / logic-analyzer traces, on-board ADC stimulus | — | **Pending — not yet board-captured** |

Bit-width, overflow, and timing assertions are exercised only in the `iverilog` testbench; thermal and CFL stability assertions are exercised only in `pytest`. Claims about physical hardware behaviour remain unverified until board capture.

### Repository Layout (FPGA / RTL)

- `rtl/README.md` → RTL lives at `src/ambrosium_top.v` (path preserved for CI)
- `tb/README.md` → testbench lives at `tests/tb_ambrosium_top.v` (path preserved for CI)
- `constraints/artix7_xc7a100t.xdc` → canonical Artix-7 XC7A100T constraints (10 MHz functional clock)
- `data/manifest.json` → SHA-256 provenance manifest (`python scripts/validate_manifest.py`)

## Executive Summary & v10.2 Hardware/Physics Verification

Version **10.2.0** resolves every RTL synthesis, FIFO, lint, and provenance defect with 100% automated verification:

1. **Synthesizable 20-Bit Artix-7 Verilog RTL (`src/ambrosium_top.v`):** Implements a real synchronous Simple Dual-Port (1W1R) **1024 × 14-bit circular BRAM FIFO** (`wr_en`, `rd_en`, `rd_data`, `fifo_empty`, `fifo_full`, `fifo_count`) that synthesizes to **1 `RAMB18E1`** on Artix-7 XC7A100T under Yosys 0.52 (`synth_xilinx -family xc7`), removes dead high-pass registers (`x_prev`, `x_curr`), uses a bit-exact DSP-free two's-complement EMA (`y[n] = y[n-1] + ((x[n] - y[n-1]) >>> 3)`), and passes **Verilator 5.032 `--lint-only -Wall` with 0 warnings**. Verified with **39/39** self-checking `iverilog` + `vvp` assertions (zero forced signals), including full 1024-word FIFO fill, circular overwrite, simultaneous read+write, full drain, 100,000-cycle (`10.0 ms`) `ST_PARSE` dwell, and exact `1,420`-cycle (`0.142 ms` @ `10 MHz`) `ST_CORRECT` WCET.
2. **Convective Robin Flash-Gelation PDE (`src/cfl_proof.py`):** Replaced unphysical isothermal `25 °C` Dirichlet walls (which pinned `T_max = 25.32 °C`) with second-order ghost-node convective Robin boundaries (`h = 330 W/m²K`), yielding **`T_max = 66.55 °C`** at `τ = 0.85 s` (analytical steady state `69.26 °C`) cleanly inside the `65–72 °C` hydrogel curing envelope, with explicit CFL Courant ratio `r = 0.0572 << 0.50`.

---

## Governing Equations

$$y[n] = \left\lfloor \frac{7\,y[n-1] + x[n]}{8} \right\rfloor, \qquad \rho c_p \frac{\partial T}{\partial t} = k \frac{\partial^2 T}{\partial x^2} + q_{\mathrm{RF}}, \qquad -k\left.\frac{\partial T}{\partial x}\right|_{x=0,L} = h(T - T_{\mathrm{amb}})$$

$$T_{\mathrm{center,ss}} = T_{\mathrm{amb}} + \frac{q_{\mathrm{RF}} L}{2 h} + \frac{q_{\mathrm{RF}} L^2}{8 k} = 69.26\,^\circ\mathrm{C}, \qquad \Delta t_{\mathrm{CFL}} = \frac{\Delta x^2}{2 \alpha_T} = 874.13\text{ ns}, \quad r = 0.0572 \ll 0.50$$

---

## Subsystem Verification Matrix (Simulation vs. Pending Hardware Bench)

| Subsystem | Key Parameter | v10.2 Value | Design Bound | Evidence Status |
| :--- | :--- | :---: | :---: | :---: |
| **Artix-7 FPGA RTL** | `cycle_counter` / `ST_PARSE` | `20-bit` / `100,000` clocks (`10.0 ms` @ `10 MHz`) | No 16-bit truncation | 39/39 PASS (Sim + Yosys) |
| **Artix-7 FPGA RTL** | `ST_ACTUATE` / `ST_CORRECT` WCET | `10,000` clk (RF @ `8,500`) / `1,420` clk (`0.142 ms`) | Natural EMA reachability | PASS (Sim + Yosys) |
| **Nanopore Metrology** | 14-bit ADC / BRAM FIFO | `10 MHz`, `1024×14` `RAMB18E1` / `y_prev < 2000` | `10 nm` Si₃N₄ pore | RTL Sim + Yosys (Pore: Pending Bench) |
| **Active Electrodialysis** | Debye Length $\lambda_D$ | `0.80 nm → 4.99 nm` (`150 → 3.86 mM`) | $V_{\mathrm{gate}} < 1.23\text{ V}$ | Pending Hardware Bench |
| **Acoustic MEMS SFAT** | Laminar Flow / Stress | $Ta = 0.02$ / $\mathrm{FI} = 0.31$ @ `2.5 bar` | $Ta < 41.2$; $\mathrm{FI} \le 1.0$ | Pending Hardware Bench |
| **RF Flash-Gelation** | Robin BC Peak Temp ($\tau = 0.85\text{ s}$) | `66.55 °C` (`66.25–66.55 °C`) | `65.0–72.0 °C` window | PASS (Python Sim; Bench Pending) |
| **Thermal PDE Numerics** | Explicit Courant Ratio | $r = 0.0572$ ($\Delta t = 100\text{ ns}$) | $r < 0.50$ ($\Delta t_{\mathrm{CFL}} = 874\text{ ns}$) | PASS (Python Sim) |

---

## Publication-Grade Figures

| Figure 1: Live Icarus Verilog RTL Waveform | Figure 2: Robin vs. Dirichlet Flash-Gelation |
| :---: | :---: |
| ![Figure 1](figures/figure1_vector.svg) | ![Figure 2](figures/figure2_vector.svg) |

| Figure 3: CFL Proof & Debye Scaling | Figure 4: 10 MHz Nanopore EMA Guard |
| :---: | :---: |
| ![Figure 3](figures/figure3_vector.svg) | ![Figure 4](figures/figure4_vector.svg) |

![Figure 5: Cross-Domain Safety Margin Audit](figures/figure5_vector.svg)

---

## Reproduction & Verification

```bash
# 1. Verilator strict lint (0 warnings required) + Icarus Verilog RTL verification (39/39 assertions)
verilator --lint-only -Wall src/ambrosium_top.v
iverilog -g2005 -Wall -o tb_amb src/ambrosium_top.v tests/tb_ambrosium_top.v && vvp tb_amb

# 2. Open-source Yosys xc7 synthesis + Python verification tests (10/10 pytest)
python scripts/run_open_source_synthesis.py
pytest -v
python src/cfl_proof.py

# 3. Regenerate figures (live Verilog + PDE) & rebuild PDFs
python scripts/generate_figures.py
python scripts/build_docs.py
```

## Artifact Inventory

- **RTL & Testbench:** `src/ambrosium_top.v`, `tests/tb_ambrosium_top.v`
- **Thermal/PDE Solver & Tests:** `src/cfl_proof.py`, `src/utils.py`, `tests/test_thermal.py`
- **Figures:** `figures/figure{1..5}_vector.svg` (300-DPI PNGs `figures/figure{1..5}_300dpi.png` via `scripts/generate_figures.py`)
- **Manuscript Deliverables:** `docs/Main_Manuscript.pdf`, `docs/Supplementary_Information.pdf`, `docs/Highlights.pdf`, `docs/Cover_Letter.pdf` (generated via `scripts/build_docs.py`; `docs/Main_Manuscript.pdf` is tracked in git, the other deliverables are generated locally)

> **Binary artifacts:** The repository tracks the vector SVG figures. The 300-DPI PNG figures and the supplementary `docs/*.pdf` deliverables are generated locally (the current `docs/Main_Manuscript.pdf` is committed) with the commands above (`scripts/build_docs.py` embeds the committed SVG figures) and are included in the accompanying release archive.

## References

1. Whitesides, G. M. (2006). The origins and the future of microfluidics. *Nature*, 442(7101), 368–373. https://doi.org/10.1038/nature05058
2. Sackmann, E. K., Fulton, A. L., & Beebe, D. J. (2014). The present and future role of microfluidics in biomedical research. *Nature*, 507(7491), 181–189. https://doi.org/10.1038/nature13118
3. Dekker, C. (2007). Solid-state nanopores. *Nature Nanotechnology*, 2(4), 209–215. https://doi.org/10.1038/nnano.2007.27
4. Merchant, C. A., Healy, K., Wanunu, M., Ray, V., Peterman, N., Bartel, J., Fischbein, M. D., Venta, K., Luo, Z., Johnson, A. T. C., & Drndić, M. (2010). DNA translocation through graphene nanopores. *Nano Letters*, 10(8), 2915–2921. https://doi.org/10.1021/nl101046t
5. Schoch, R. B., Han, J., & Renaud, P. (2008). Transport phenomena in nanofluidics. *Reviews of Modern Physics*, 80(3), 839–883. https://doi.org/10.1103/RevModPhys.80.839
6. Probstein, R. F. (2003). *Physicochemical Hydrodynamics: An Introduction*. Wiley-Interscience. ISBN 978-0-471-45830-2.
7. Mani, A., & Bazant, M. Z. (2011). Deionization shocks in microstructures. *Physical Review E*, 84(6), 061504. https://doi.org/10.1103/PhysRevE.84.061504
8. Yeo, L. Y., & Friend, J. R. (2014). Surface acoustic wave microfluidics. *Annual Review of Fluid Mechanics*, 46(1), 379–406. https://doi.org/10.1146/annurev-fluid-010313-141418
9. Friend, J., & Yeo, L. Y. (2011). Microscale acoustofluidics: Microfluidics driven via acoustics and ultrasonics. *Reviews of Modern Physics*, 83(2), 647–704. https://doi.org/10.1103/RevModPhys.83.647
10. Tsai, S. W., & Wu, E. M. (1971). A general theory of strength for anisotropic materials. *Journal of Composite Materials*, 5(1), 58–80. https://doi.org/10.1177/002199837100500106
11. Metaxas, A. C., & Meredith, R. J. (1983). *Industrial Microwave Heating*. Peter Peregrinus (for the Institution of Electrical Engineers). ISBN 0-906048-89-3.
12. Incropera, F. P., DeWitt, D. P., Bergman, T. L., & Lavine, A. S. (2017). *Fundamentals of Heat and Mass Transfer* (8th ed.). Wiley.
13. Courant, R., Friedrichs, K., & Lewy, H. (1967). On the partial difference equations of mathematical physics. *IBM Journal of Research and Development*, 11(2), 215–234. https://doi.org/10.1147/rd.112.0215

Compliance checks:

```bash
python scripts/validate_manifest.py     # validate data/manifest.json schema, data_tier labels and SHA-256 checksums
```

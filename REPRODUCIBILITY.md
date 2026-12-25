# Reproducibility Map — microfluidic-cps-fabrication (Project AMBROSIUM) v10.2.1

Author: Jacob J. Rasmussen — Independent Researcher, Wisconsin, USA (ORCID 0009-0009-7084-6523)

## Environment

```bash
python -m pip install -r requirements.txt
python -m pytest -q
iverilog -g2005 -Wall -o tb.vvp src/ambrosium_top.v tests/tb_ambrosium_top.v && vvp tb.vvp
python scripts/validate_manifest.py
```

## Artifact map

| Artifact | Generator | Inputs | Command |
|---|---|---|---|
| `figures/figure1_vector.svg` (+ `_300dpi.png`) — Figure 1, RTL FSM / counter / EMA traces | `scripts/generate_figures.py` | live Icarus Verilog trace of `src/ambrosium_top.v` + `tests/tb_ambrosium_top.v` | `python scripts/generate_figures.py` |
| `figures/figure2_vector.svg` (+ `_300dpi.png`) — Figure 2, Robin vs Dirichlet thermal PDE | `scripts/generate_figures.py` | `src/cfl_proof.py` thermal solver | `python scripts/generate_figures.py` |
| `figures/figure3_vector.svg` … `figure5_vector.svg` — Figures 3–5 | `scripts/generate_figures.py` | `src/cfl_proof.py`, `data/ambrosium_v10_verification.json`, `data/translocation_10mhz.csv` | `python scripts/generate_figures.py` |
| Manuscript Section 3 verification table | `scripts/build_docs.py` | `data/ambrosium_v10_verification.json` | `python scripts/build_docs.py` |
| `docs/Main_Manuscript.pdf` and companion PDFs | `scripts/build_docs.py` | `figures/*_vector.svg` | `python scripts/build_docs.py` |
| `data/yosys_synthesis_report.json` | `scripts/run_open_source_synthesis.py` | `src/ambrosium_top.v` | `python scripts/run_open_source_synthesis.py` |

v10.2.1 changes only figure annotation placement (Figures 1–2) and adds an abstract scope sentence; no solver values changed.

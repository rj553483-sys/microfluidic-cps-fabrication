"""Verify open-source synthesis report, Verilator lint cleanliness, XC7A100T DS180
resource capacities, verification JSON honesty, and peer-benchmark provenance.
"""
from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SYNTH = json.loads((ROOT / "data" / "yosys_synthesis_report.json").read_text(encoding="utf-8"))
BENCH = json.loads((ROOT / "data" / "peer_benchmarks.json").read_text(encoding="utf-8"))
VERIF = json.loads((ROOT / "data" / "ambrosium_v10_verification.json").read_text(encoding="utf-8"))
DEV = BENCH["target_device_resources"]


def test_ds180_xc7a100t_capacities_consistent():
    assert DEV["device"].endswith("XC7A100T")
    assert DEV["slices"] * 4 == DEV["luts"] == 63400
    assert DEV["slices"] * 8 == DEV["flip_flops"] == 126800
    assert DEV["dsp48e1"] == 240
    assert DEV["bram_36kb"] == 135


def test_synthesis_report_matches_current_rtl_and_is_labeled():
    rtl_sha = hashlib.sha256((ROOT / "src" / "ambrosium_top.v").read_bytes()).hexdigest()
    assert SYNTH["rtl_sha256"] == rtl_sha
    assert "NOT Vivado" in SYNTH["label"]
    assert SYNTH["yosys_exit_code"] == 0


def test_verilator_lint_zero_warnings():
    assert SYNTH["verilator_exit_code"] == 0
    assert SYNTH["verilator_warnings"] == []


def test_fifo_synthesizes_real_xilinx_bram():
    cells = SYNTH["yosys_stat_json_unmodified"]["modules"]["\\ambrosium_top"]["num_cells_by_type"]
    d = SYNTH["derived_utilization"]
    brams = sum(v for k, v in cells.items() if k.startswith("RAMB"))
    assert brams >= 1, "1024 x 14-bit FIFO must synthesize into Xilinx 7-series Block RAM (RAMB18E1/RAMB36E1)"
    assert d["block_ram_primitives"] == brams
    assert not any("Replacing memory" in w for w in SYNTH["yosys_warnings"])


def test_derived_utilization_matches_unmodified_stat_and_fits_device():
    cells = SYNTH["yosys_stat_json_unmodified"]["modules"]["\\ambrosium_top"]["num_cells_by_type"]
    d = SYNTH["derived_utilization"]
    assert d["lut1_to_lut6_total"] == sum(v for k, v in cells.items() if re.fullmatch(r"LUT[1-6]", k))
    assert d["flip_flops_FD_total"] == sum(v for k, v in cells.items() if k.startswith("FD"))
    assert d["dsp48e1"] == cells.get("DSP48E1", 0)
    assert d["lut1_to_lut6_total"] <= DEV["luts"]
    assert d["flip_flops_FD_total"] <= DEV["flip_flops"]
    assert d["dsp48e1"] <= DEV["dsp48e1"]
    assert d["block_ram_primitives"] <= DEV["bram_36kb"] * 2  # RAMB18E1 capacity = 270


def test_verification_json_wcet_and_honest_status_labels():
    raw_text = json.dumps(VERIF)
    assert "1.42 ms" not in raw_text, "Stale 10x WCET error (1.42 ms) must not appear"
    assert "0.142 ms" in raw_text
    for sub in VERIF["subsystems"]:
        for comp in sub["components"]:
            assert comp["status"] != "Verified", (
                f"Unexecuted hardware/bench row {sub['subsystem']} / {comp['parameter']} must not claim bare 'Verified'"
            )


def test_translocation_csv_header_not_stale_highpass():
    header = (ROOT / "data" / "translocation_10mhz.csv").read_text(encoding="utf-8").splitlines()[0]
    assert "baseline_hp_filtered_pA" not in header
    assert "simulated_ma_baseline_subtracted_pA" in header


def test_peer_benchmarks_have_dois_and_sources():
    papers = BENCH["peer_reviewed_papers"]
    assert len(papers) >= 3
    for p in papers:
        assert re.fullmatch(r"10\.\d{4,9}/\S+", p["doi"]), p["doi"]
    assert len(BENCH["open_source_repositories"]) >= 2
    for r in BENCH["open_source_repositories"]:
        assert r["url"].startswith("https://github.com/")

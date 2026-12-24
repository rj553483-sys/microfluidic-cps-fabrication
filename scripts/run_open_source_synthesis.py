#!/usr/bin/env python3
"""Regenerate data/yosys_synthesis_report.json from real open-source tool runs.

Runs (from the repository root):
    yosys -p 'read_verilog src/ambrosium_top.v; synth_xilinx -family xc7 -top ambrosium_top; tee -o <tmp> stat -json'
    verilator --lint-only -Wall src/ambrosium_top.v

The result is OPEN-SOURCE Yosys logic synthesis (technology mapping to Xilinx 7-series
primitives) plus Verilator lint. It is NOT Vivado synthesis, NOT place-and-route,
NOT static timing analysis, and NOT board capture.

Usage: python scripts/run_open_source_synthesis.py
"""
from __future__ import annotations

import hashlib
import json
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RTL = "src/ambrosium_top.v"
OUT = ROOT / "data" / "yosys_synthesis_report.json"


def version(cmd: list[str]) -> str:
    return subprocess.run(cmd, capture_output=True, text=True).stdout.strip().splitlines()[0]


def main() -> int:
    for tool in ("yosys", "verilator"):
        if shutil.which(tool) is None:
            print(f"{tool} not installed")
            return 1
    with tempfile.TemporaryDirectory() as td:
        stat = Path(td) / "stat.json"
        ys = subprocess.run(
            ["yosys", "-p", f"read_verilog {RTL}; synth_xilinx -family xc7 -top ambrosium_top; tee -o {stat} stat -json"],
            cwd=ROOT, capture_output=True, text=True,
        )
        raw_stat = json.loads(stat.read_text())
        ys_log = ys.stdout + ys.stderr
    lint = subprocess.run(["verilator", "--lint-only", "-Wall", RTL], cwd=ROOT, capture_output=True, text=True)
    lint_log = lint.stdout + lint.stderr

    cells = raw_stat["modules"]["\\ambrosium_top"]["num_cells_by_type"]
    luts = sum(v for k, v in cells.items() if re.fullmatch(r"LUT[1-6]", k))
    ffs = sum(v for k, v in cells.items() if k.startswith("FD"))
    derived = {
        "lut1_to_lut6_total": luts,
        "flip_flops_FD_total": ffs,
        "carry4": cells.get("CARRY4", 0),
        "dsp48e1": cells.get("DSP48E1", 0),
        "block_ram_primitives": sum(v for k, v in cells.items() if k.startswith("RAMB")),
        "inferred_memories_after_synth": raw_stat["modules"]["\\ambrosium_top"]["num_memories"],
        "note": "Derived by summing num_cells_by_type of the unmodified Yosys stat -json output below.",
    }
    warnings = [ln.strip() for ln in ys_log.splitlines() if ln.startswith("Warning:")]
    lint_warnings = []
    for ln in lint_log.splitlines():
        m = re.match(r"%Warning-(\w+): (\S+):(\d+):\d+: (.*)", ln)
        if m:
            lint_warnings.append({"code": m.group(1), "file": m.group(2), "line": int(m.group(3)), "message": m.group(4)})

    report = {
        "label": "OPEN-SOURCE Yosys synthesis (synth_xilinx -family xc7) + Verilator lint. NOT Vivado synthesis/place-and-route, NOT static timing analysis, NOT board capture.",
        "generated_by": "python scripts/run_open_source_synthesis.py",
        "rtl_file": RTL,
        "rtl_sha256": hashlib.sha256((ROOT / RTL).read_bytes()).hexdigest(),
        "tools": {
            "yosys": version(["yosys", "-V"]),
            "verilator": version(["verilator", "--version"]),
            "install_source": "Debian trixie packages (apt)",
        },
        "yosys_command": f"yosys -p 'read_verilog {RTL}; synth_xilinx -family xc7 -top ambrosium_top; stat -json'",
        "yosys_exit_code": ys.returncode,
        "yosys_warnings": warnings,
        "yosys_stat_json_unmodified": raw_stat,
        "derived_utilization": derived,
        "verilator_command": f"verilator --lint-only -Wall {RTL}",
        "verilator_exit_code": lint.returncode,
        "verilator_warnings": lint_warnings,
        "limitations": [
            "Yosys synth_xilinx performs logic synthesis/technology mapping only; it does not place, route, or report timing (no WNS/TNS/Fmax).",
            "Pin constraints in constraints/artix7_xc7a100t.xdc are placeholders and were not applied.",
            "No Artix-7 bitstream was generated and no board measurement exists.",
        ],
    }
    OUT.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}: LUTs={luts} FFs={ffs} DSP={derived['dsp48e1']} BRAM={derived['block_ram_primitives']} lint_warnings={len(lint_warnings)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

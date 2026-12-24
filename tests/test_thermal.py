"""Unit tests for Project AMBROSIUM v10.1 thermal solver & CFL stability proof."""

import pytest
from src.cfl_proof import verify_cfl_stability, run_simulation


def test_cfl_stability():
    dt_cfl, dt_op, r = verify_cfl_stability()
    assert dt_cfl * 1e9 == pytest.approx(874.1258, rel=1e-3)
    assert dt_op == pytest.approx(100.0e-9)
    assert r < 0.50


def test_robin_bc_reaches_gelation_window():
    t_max = run_simulation()
    # Realistic 65-72 C gelation window (not pinned at 25.32 C by isothermal Dirichlet walls)
    assert 65.0 <= t_max <= 72.0
    assert t_max == pytest.approx(66.55, abs=0.5)

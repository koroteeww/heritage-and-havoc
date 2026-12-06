"""Halden 95 Coupe: mid-1990s rear-engined fastback coupe, the last air-cooled generation.

The shape lives in _c95_shared.py, which the 95 Turbo shares; see that module for the proportions.
"""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location("_c95_shared", Path(__file__).with_name("_c95_shared.py"))
shared = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(shared)

ID = "c95_coupe"
NAME = "Halden 95 Coupe"
LENGTH = shared.LENGTH
globals().update(shared.tables())


def customize(text, car, gen):
    return shared.customize(text, car, gen)

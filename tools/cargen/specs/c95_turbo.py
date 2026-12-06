"""Halden 95 Turbo: wide-body turbo version of the 95 Coupe.

Takes the 95 Coupe's tables from _c95_shared.py and changes only what the turbo body changes:
rear hips and arches about 9 cm wider overall, a wider rear track, a fixed flat wing on a raised
engine lid, bigger 18-inch wheels. Width 1.83 m.
"""
import importlib.util
import math
from pathlib import Path

_spec = importlib.util.spec_from_file_location("_c95_shared", Path(__file__).with_name("_c95_shared.py"))
shared = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(shared)

ID = "c95_turbo"
NAME = "Halden 95 Turbo"
LENGTH = shared.LENGTH
globals().update(shared.tables())

# wide rear: fade the extra width in behind the doors, hold it over the rear wheels
REAR_EXTRA = 0.045
PROFILE["half_width"] = shared.widen(PROFILE["half_width"], 2.30, 2.95, REAR_EXTRA)
PROFILE["crown_x"] = shared.widen(PROFILE["crown_x"], 2.50, 3.10, 0.03)
PROFILE["widest_z"] = shared.widen(PROFILE["widest_z"], 2.30, 2.95, 0.02)

WHEELS.update({"rear_track": 1.52, "front_track": 1.42, "radius": 0.33, "rim_radius": 0.23, "width": 0.255})
BODY["arch"].update({"radius": 0.385, "lift": 0.014})

# a fixed wing: flat plane on a raised lid over the engine lid behind the rear window;
# lift is the lid's height above the original lid surface
WING = {"s0": 3.80, "s1": 4.12, "span": 1.36, "lift": 0.06, "plate": 0.035}

# the lid grille sits under the wing
TRIM["grille"].update({"s0": 3.62, "s1": 3.78})

MATERIALS["paint"]["color"] = (0.70, 0.72, 0.74)
MATERIALS["paint"]["metallic"] = 0.6
MATERIALS["rim"]["color"] = (0.85, 0.86, 0.88)


def customize(text, car, gen):
    fmt = gen.fmt
    w = WING
    top = car.f["top"]
    depth = w["s1"] - w["s0"]
    z0, z1 = top(w["s0"]), top(w["s1"])
    pitch = math.degrees(math.atan2(z0 - z1, depth))
    y = car.L / 2 - (w["s0"] + w["s1"]) / 2
    z_lid = (z0 + z1) / 2 + 0.005
    # the plate sits on the raised lid, both following the slope of the engine lid
    z_plate = z_lid + w["lift"] + w["plate"] / 2 - 0.01
    pieces = [
        f"box({fmt(w['span'] - 0.30)}, {fmt(depth - 0.06)}, {fmt(2 * w['lift'])}) | bevel(all, 0.02) "
        f"| rot({fmt(pitch)}, 0, 0) | move(0, {fmt(y)}, {fmt(z_lid)})",
        f"box({fmt(w['span'])}, {fmt(depth)}, {fmt(w['plate'])}) | bevel(all, 0.012) "
        f"| rot({fmt(pitch)}, 0, 0) | move(0, {fmt(y)}, {fmt(z_plate)})",
    ]
    return shared.customize(text, car, gen, body_extra=pieces)

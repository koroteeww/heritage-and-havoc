"""Halden 73 Targa: early-1970s mid-engined targa roadster.

Proportions follow the small mid-engined targa of 1969-76: flat wedge nose with closed pop-up
headlamps (flush lids on the front deck), deep black front bumper, long slab bodysides under a crisp
beltline, a wide roll hoop behind the seats with sails running back to the deck, open top between
windscreen and hoop, flat engine lid and short trunk, squared-off tail with wide rectangular lamps.
Dimensions: length 3.99 m, width 1.65 m, height 1.23 m, wheelbase 2.45 m, track 1.34 / 1.37 m,
15-inch wheels.

All tables are [(s, value), ...] with s in metres from the nose. Heights are above the ground,
widths are half-widths from the centreline.

Two profiles share every table outside the cockpit and hoop:
  - PROFILE has the full greenhouse (windscreen, roof, hoop and sails). The generator samples it for
    the glass, and customize() for the windscreen frame, hoop and sails.
  - TUB stops at the beltline over the cockpit and hoop; customize() swaps it in as the body loft.
The cockpit is closed under a black tonneau with the seat backs showing through it: every box cut
into this loft to open the cockpit (from above, or across the bodysides on the full loft) fails
Forma's strict check.
customize() also draws what the generator does not: the roll hoop, windscreen frame, tonneau, pop-up
lamp lid shut lines, black bumpers and rocker panels, three-part tail lamps.
"""
import math
from types import SimpleNamespace

ID = "c73_targa"
NAME = "Halden 73 Targa"
LENGTH = 3.99

# Stations of the era features (s from the nose).
S_WS_BASE = 1.56      # windscreen foot at the centreline
S_WS_TOP = 2.04       # windscreen header
S_HOOP = 2.50         # front face of the roll hoop
S_HOOP_BACK = 2.74    # rear edge of the hoop's top bar; the rear window drops from here
S_SAIL_END = 3.16     # where the hoop's sails meet the engine lid
TONNEAU = {"x": 0.62, "s0": 1.64, "s1": S_HOOP_BACK + 0.06}

PROFILE = {
    # centreline top: nose, front deck, windscreen, roof (open on the car), hoop, rear window,
    # engine lid, tail
    "top": [(0.0, 0.55), (0.06, 0.60), (0.20, 0.64), (0.60, 0.70), (1.00, 0.76), (1.35, 0.81),
            (S_WS_BASE, 0.845), (1.80, 1.01), (S_WS_TOP, 1.165), (2.20, 1.205), (S_HOOP, 1.225),
            (2.62, 1.23), (S_HOOP_BACK, 1.22), (2.80, 1.10), (2.86, 0.95), (2.92, 0.895), (3.10, 0.895),
            (3.50, 0.885), (3.80, 0.87), (3.92, 0.85), (3.99, 0.76)],
    "bottom": [(0.0, 0.33), (0.10, 0.26), (0.35, 0.20), (0.80, 0.185), (1.20, 0.17), (3.00, 0.17),
               (3.50, 0.19), (3.85, 0.25), (3.99, 0.31)],
    # rise of the lower body corner above the bottom line
    "sill": [(0.0, 0.06), (3.99, 0.06)],
    "half_width": [(0.0, 0.66), (0.15, 0.76), (0.40, 0.805), (0.80, 0.815), (1.50, 0.82), (2.50, 0.825),
                   (3.30, 0.825), (3.75, 0.82), (3.99, 0.80)],
    "widest_z": [(0.0, 0.46), (0.40, 0.54), (2.00, 0.60), (3.50, 0.60), (3.99, 0.56)],
    # beltline (the crisp edge between deck and bodyside) and its half-width as a fraction of the
    # widest half-width
    "belt": [(0.0, 0.53), (0.15, 0.60), (0.60, 0.68), (1.00, 0.74), (1.45, 0.80), (1.80, 0.845),
             (2.20, 0.855), (3.00, 0.865), (3.60, 0.86), (3.90, 0.84), (3.99, 0.78)],
    "shoulder": [(0.0, 0.985), (3.99, 0.985)],
    # crown: deck edge just inboard of the belt; A-pillar and roof edge over the cockpit; the top of
    # the hoop's sail, falling back to the deck; then the rear deck edge
    "crown_x": [(0.0, 0.60), (0.30, 0.70), (1.40, 0.72), (S_WS_BASE, 0.70), (S_WS_TOP, 0.60),
                (S_HOOP, 0.60), (S_HOOP_BACK, 0.61), (3.00, 0.67), (S_SAIL_END, 0.72), (3.99, 0.70)],
    "crown_z": [(0.0, 0.545), (0.15, 0.61), (0.60, 0.69), (1.00, 0.75), (1.45, 0.81),
                (S_WS_BASE, 0.84), (1.80, 0.99), (S_WS_TOP, 1.14), (S_HOOP, 1.185), (S_HOOP_BACK, 1.18),
                (2.95, 1.03), (S_SAIL_END, 0.885), (3.50, 0.875), (3.90, 0.85), (3.99, 0.78)],
    # inner point: deck, roof, flat engine lid between the sails; height relative to the top line
    "inner_x": [(0.0, 0.30), (1.40, 0.40), (S_WS_TOP, 0.35), (S_HOOP_BACK, 0.36), (2.86, 0.44),
                (3.20, 0.44), (3.99, 0.40)],
    "inner_dz": [(0.0, 0.0), (S_HOOP_BACK, -0.008), (2.86, 0.0), (3.99, 0.0)],
}

# The body: the same car with a flat deck at the beltline from the windscreen foot to the sails.
TUB = dict(PROFILE)
TUB.update({
    "top": PROFILE["top"][:7] + [(1.80, 0.862), (2.40, 0.872)] + PROFILE["top"][15:],
    "crown_x": PROFILE["crown_x"][:3] + [(S_WS_BASE, 0.72)] + PROFILE["crown_x"][-2:],
    "crown_z": PROFILE["crown_z"][:6] + [(2.00, 0.866), (2.80, 0.876)] + PROFILE["crown_z"][-4:],
    "inner_x": PROFILE["inner_x"][:2] + [(S_WS_TOP, 0.40)] + PROFILE["inner_x"][-3:],
    "inner_dz": [(0.0, 0.0), (3.99, 0.0)],
})

# Rounding of the nose and tail in plan and side view: blunt nose, squared-off tail.
ENDS = {"nose": 0.14, "tail": 0.07, "min_x": 0.62, "min_z": 0.70}

BODY = {
    "points": 104,      # per section (Forma loft segs, max 128)
    "sections": 140,
    "arch": {"radius": 0.345, "length": 0.55, "inset": 0.12, "lift": 0.012, "segs": 36},
}

WHEELS = {
    "front_s": 0.80, "rear_s": 3.25,
    "front_track": 1.34, "rear_track": 1.37,
    "radius": 0.29, "rim_radius": 0.19, "width": 0.165, "rim_segs": 64, "tyre_profile": 20, "tyre_segs": 48,
}

GLASS = {
    "offset": 0.012, "thickness": 0.006,
    "windscreen": {"u_edge": 0.70, "base_centre": 1.58, "base_edge": 1.63, "top_centre": 2.01,
                   "top_edge": 2.05, "rows": 10, "cols": 18},
    # wind-up side windows, raised, between the windscreen and the hoop
    "side": {"s0": 1.74, "s1": 2.47, "u_lo": 0.585, "u_hi": 0.70, "taper_s": 2.40, "rows": 16, "cols": 6},
    # near-vertical rear window under the hoop's top bar
    "rear": {"s0": 2.745, "s1": 2.88, "u_edge": 0.885, "rows": 8, "cols": 12},
}

LIGHTS = {
    # the round lamps set into the front bumper; the main headlamps are the closed pop-ups
    "head": {"x": 0.50, "z": 0.37, "ring_r": 0.048, "lens_r": 0.038, "depth": 0.10, "proud": 0.058,
             "seat": 0.5, "tilt": 0},
    # wrap-around indicator and parking lamps on the front wing corners
    "indicator": {"x": 0.69, "z": 0.555, "size": (0.14, 0.05, 0.07)},
    "tail": {"x": 0.575, "z": 0.70, "size": (0.20, 0.05, 0.11)},
}

BUMPERS = {
    "front": {"z": 0.395, "height": 0.20, "centre_s": 0.42, "sweep": 86, "gap": 0.018, "bulge": 0.015,
              "rows": 6, "cols": 40, "thickness": 0.04},
    "rear": {"z": 0.45, "height": 0.16, "centre_s": 3.64, "sweep": 86, "gap": 0.018, "bulge": 0.012,
             "rows": 6, "cols": 40, "thickness": 0.04},
}

TRIM = {
    # black rocker panel between the wheel arches
    "sill": {"s0": 1.18, "s1": 2.86, "u0": 0.22, "u1": 0.36, "rows": 20},
    # engine lid vent behind the sails
    "grille": {"s0": 3.13, "s1": 3.26, "u_edge": 0.90, "rows": 6, "cols": 10},
    "handle": {"s": 2.40, "z": 0.80},
    "mirror": {"s": 1.84, "z": 0.79, "side": -1},
}

INTERIOR = {"seat_x": 0.29, "seat_s": 2.08, "floor_z": 0.34, "dash_s": 1.76, "dash_z": 0.70,
            "wheel_x": -0.29}

PAINT = (0.96, 0.78, 0.06)      # signal yellow

MATERIALS = {
    "paint": {"color": PAINT, "metallic": 0.0, "roughness": 0.25},
    "glass": {"color": (0.10, 0.12, 0.14), "metallic": 0.2, "roughness": 0.05, "alpha": 0.45},
    "chrome": {"color": (0.86, 0.86, 0.88), "metallic": 1.0, "roughness": 0.15},
    "lamp": {"color": (0.95, 0.95, 0.90), "emissive": (1.0, 0.96, 0.85), "emissive_strength": 1.5,
             "roughness": 0.1},
    "indicator": {"color": (1.0, 0.55, 0.10), "emissive": (1.0, 0.45, 0.05), "emissive_strength": 0.5},
    "tail": {"color": (0.70, 0.04, 0.03), "emissive": (0.8, 0.02, 0.02), "emissive_strength": 0.6,
             "roughness": 0.2},
    "reverse": {"color": (0.90, 0.90, 0.88), "roughness": 0.15},
    "grille": {"color": (0.08, 0.08, 0.09), "metallic": 0.3, "roughness": 0.6},
    "interior": {"color": (0.12, 0.10, 0.09), "roughness": 0.8},
    "tyre": {"color": (0.05, 0.05, 0.05), "roughness": 0.9},
    "rim": {"color": (0.80, 0.80, 0.82), "metallic": 1.0, "roughness": 0.25},
    "rubber": {"color": (0.05, 0.05, 0.055), "roughness": 0.7},
    "vinyl": {"color": (0.04, 0.04, 0.045), "roughness": 0.55},
    "hoop": {"color": (0.72, 0.73, 0.75), "metallic": 0.9, "roughness": 0.35},
    "shutline": {"color": (0.03, 0.03, 0.03), "roughness": 0.9},
}

_MATS = SimpleNamespace(MATERIALS=MATERIALS)


def _sub(text, old, new):
    """Replace one exact, unique piece of the generated source; fail loudly if it is not there."""
    if text.count(old) != 1:
        raise ValueError(f"customize: expected one match for {old[:70]!r}, found {text.count(old)}")
    return text.replace(old, new)


def _add_to_part(text, part, pieces):
    """Append add(...) pieces to a part's expression, before its group("car")."""
    start = text.index(f"\n{part} = ") + 1
    end = text.index('| group("car")', start)
    return text[:end] + "".join(f"| add({p})\n  " for p in pieces) + text[end:]


def _top_z(car, s, x):
    """Height of the upper body surface above (s, x)."""
    lo, hi = 0.25, 1.6
    for _ in range(30):
        mid = (lo + hi) / 2
        if car.inside(s, abs(x), mid):
            lo = mid
        else:
            hi = mid
    return lo


def _box(gen, size, centre, mat_key=None):
    m = f" | {gen.mat(_MATS, mat_key)}" if mat_key else ""
    return (f"box({gen.fmt(size[0])}, {gen.fmt(size[1])}, {gen.fmt(size[2])}) "
            f"| move({gen.fmt(centre[0])}, {gen.fmt(centre[1])}, {gen.fmt(centre[2])}){m}")


def _tube(gen, pts, r, mat_key):
    return f"tube([{', '.join(gen.pt(p) for p in pts)}], r={gen.fmt(r)}) | {gen.mat(_MATS, mat_key)}"


def _band(car, gen, name, s0, s1, rows, u_lo, u_hi, cols, off, t, sides):
    """Sheet over the body surface for s in [s0, s1] and u in [u_lo, u_hi] on the given sides; with
    both sides each row runs across the top centre."""
    grid = []
    for i in range(rows):
        s = s0 + (s1 - s0) * i / (rows - 1)
        row = []
        for side in sides:
            us = [u_lo + (u_hi - u_lo) * j / (cols - 1) for j in range(cols)]
            pts = [car.surface(s, u, side, off) for u in (us if side < 0 else us[::-1])]
            row += pts[1:] if row else pts
        grid.append(row)
    return gen.sheet(name, grid, t)


def customize(text, car, gen):
    """car samples the greenhouse profile; tub is the body that is actually built."""
    L = car.L
    tub = gen.Car(SimpleNamespace(LENGTH=LENGTH, PROFILE=TUB, ENDS=ENDS, BODY=BODY))

    def y(s):
        return L / 2 - s

    # ---- body: the tub loft
    text = _sub(text, car.body_loft(), tub.body_loft())

    # ---- black rubber bumpers and rocker panels instead of chrome; the rocker panels are taller
    # than the generator's sill strips, so they get more columns to follow the curved lower body
    chrome = gen.mat(_MATS, "chrome")
    for part in ("bumper_front", "bumper_rear"):
        text = _sub(text, f"{part} = _{part} | {chrome}", f"{part} = _{part} | {gen.mat(_MATS, 'rubber')}")
    sill = TRIM["sill"]
    for nm, side, nxt in (("_sill_r", 1, "\n_sill_l = "), ("_sill_l", -1, "\n_grille = ")):
        a = text.index(f"\n{nm} = sheet(") + 1
        b = text.index(nxt, a)
        text = text[:a] + _band(car, gen, nm, sill["s0"], sill["s1"], sill["rows"], sill["u0"], sill["u1"], 6,
                                0.006, 0.006, (side,)) + text[b:]
        text = _sub(text, f"{nm} | {chrome}", f"{nm} | {gen.mat(_MATS, 'rubber')}")

    # ---- lights: closed pop-up lamp lids drawn as shut lines on the front deck
    pieces = []
    for side in (1, -1):
        s0, s1, x0, x1, r = 0.17, 0.53, 0.37, 0.69, 0.07
        loop = []
        corners = ((s0 + r, x0 + r, 180), (s1 - r, x0 + r, 270), (s1 - r, x1 - r, 0), (s0 + r, x1 - r, 90))
        for cs, cx, a0 in corners:
            for k in range(3):
                a = math.radians(a0 + 90 * k / 2)
                loop.append((cs + r * math.cos(a), cx + r * math.sin(a)))
        loop.append(loop[0])
        pts = [(side * x, y(s), _top_z(tub, s, x) + 0.0015) for s, x in loop]
        pieces.append(_tube(gen, pts, 0.0045, "shutline"))
    text = _add_to_part(text, "lights_front", pieces)

    # tail lamps: amber indicator outboard and white reversing lamp inboard of each red lamp
    tl = LIGHTS["tail"]
    pieces = []
    for side in (1, -1):
        for dx, w, key in ((tl["size"][0] / 2 + 0.045, 0.085, "indicator"), (-tl["size"][0] / 2 - 0.035, 0.065, "reverse")):
            x = side * (tl["x"] + dx)
            ys = y(car.surface_s(x, tl["z"], from_tail=True)) - 0.012 + tl["size"][1] / 2
            pieces.append(f"box({gen.fmt(w)}, {gen.fmt(tl['size'][1])}, {gen.fmt(tl['size'][2])}) | bevel(all, 0.012) "
                          f"| move({gen.fmt(x)}, {gen.fmt(ys)}, {gen.fmt(tl['z'])}) | {gen.mat(_MATS, key)}")
    text = _add_to_part(text, "lights_rear", pieces)

    # ---- trim: roll hoop (brushed top bar, black sails) with its outer face on the greenhouse
    # outline and its feet sunk into the body, and the windscreen frame
    bar_t, sail_t = 0.04, 0.03
    lines = [
        _band(car, gen, "_hoop_bar", S_HOOP, S_HOOP_BACK + 0.01, 8, 0.555, 1.0, 14, -bar_t / 2, bar_t, (-1, 1)),
        _band(car, gen, "_sail_l", S_HOOP_BACK, S_SAIL_END - 0.01, 14, 0.555, 0.84, 7, -sail_t / 2, sail_t, (-1,)),
        _band(car, gen, "_sail_r", S_HOOP_BACK, S_SAIL_END - 0.01, 14, 0.555, 0.84, 7, -sail_t / 2, sail_t, (1,)),
    ]
    text = text.replace("\ntrim = ", "\n" + "\n".join(lines) + "\ntrim = ", 1)

    ws = GLASS["windscreen"]

    def ws_point(v, c, off):
        e = abs(c)
        u = 1 - e * (1 - ws["u_edge"])
        s = (ws["base_centre"] + (ws["base_edge"] - ws["base_centre"]) * e) * (1 - v) \
            + (ws["top_centre"] + (ws["top_edge"] - ws["top_centre"]) * e) * v
        return car.surface(s, u, 1 if c >= 0 else -1, off)

    def foot(p):
        return (p[0], p[1], p[2] - 0.03)
    left = [ws_point(i / 8, -1, 0.02) for i in range(9)]
    right = [ws_point(1 - i / 8, 1, 0.02) for i in range(9)]
    header = [ws_point(1, -1 + 2 * j / 12, 0.02) for j in range(1, 12)]
    frame = [foot(left[0])] + left + header + right + [foot(right[-1])]
    text = _add_to_part(text, "trim", [
        f"_hoop_bar | {gen.mat(_MATS, 'hoop')}",
        f"_sail_l | {gen.mat(_MATS, 'vinyl')}",
        f"_sail_r | {gen.mat(_MATS, 'vinyl')}",
        _tube(gen, frame, 0.014, "chrome"),
    ])

    # ---- interior: black tonneau over the cockpit and the deck under the hoop; the seat backs
    # stand up through it
    tn = TONNEAU
    grid = []
    for i in range(12):
        s = tn["s0"] + (tn["s1"] - tn["s0"]) * i / 11
        grid.append([(x, y(s), _top_z(tub, s, x) + 0.006) for x in (tn["x"] * (-1 + 2 * j / 10) for j in range(11))])
    text = text.replace("\ninterior = ", "\n" + gen.sheet("_tonneau", grid, 0.008) + "\ninterior = ", 1)
    text = _add_to_part(text, "interior", [f"_tonneau | {gen.mat(_MATS, 'vinyl')}"])
    return text

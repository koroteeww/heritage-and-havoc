"""Halden 55 Spyder: 1950s small mid-engined racing spyder.

Proportions follow the famous small mid-engined racing spyder of 1953-56: very low and short, no
roof, an open two-seat cockpit behind a low wrap-around windscreen, flowing wings over all four
wheels with the front wings standing higher than the bonnet, round headlamps faired into the
front wing tops, a fairing behind the driver's head, and a rounded tail with a slatted engine lid
and small round tail lamps. Slim nerf bars instead of bumpers.
Dimensions: length 3.60 m, width 1.55 m, body height 0.80 m (windscreen top about 0.98 m),
wheelbase 2.10 m, track 1.29 / 1.25 m, 15-inch wheels.

All tables are [(s, value), ...] with s in metres from the nose. Heights are above the ground,
widths are half-widths from the centreline.

The generator's closed-car parts are replaced in customize(): the cockpit is cut out of the body
after the loft, the windscreen is a standing sheet instead of glass laid on the body, and the tail
lamps, trim and interior are built here.
"""
import math
import types

ID = "c55_spyder"
NAME = "Halden 55 Spyder"
LENGTH = 3.60

PROFILE = {
    # centreline top: nose, bonnet, scuttle, (cockpit, cut away later), rear deck, engine lid, tail
    "top": [(0.0, 0.40), (0.06, 0.47), (0.20, 0.525), (0.50, 0.565), (0.90, 0.60), (1.25, 0.64),
            (1.40, 0.67), (1.60, 0.69), (2.30, 0.71), (2.55, 0.73), (2.85, 0.73), (3.10, 0.69),
            (3.35, 0.61), (3.52, 0.51), (3.60, 0.43)],
    "bottom": [(0.0, 0.26), (0.15, 0.20), (0.45, 0.17), (1.00, 0.15), (2.90, 0.15), (3.30, 0.18),
               (3.60, 0.28)],
    # rise of the lower body corner above the bottom line
    "sill": [(0.0, 0.06), (3.60, 0.06)],
    "half_width": [(0.0, 0.42), (0.12, 0.60), (0.35, 0.72), (0.65, 0.77), (0.90, 0.775), (1.30, 0.755),
                   (2.00, 0.755), (2.60, 0.77), (2.95, 0.775), (3.25, 0.74), (3.50, 0.64), (3.60, 0.52)],
    "widest_z": [(0.0, 0.36), (0.50, 0.44), (2.00, 0.46), (3.20, 0.46), (3.60, 0.40)],
    # beltline (shoulder) height and its half-width as a fraction of the widest half-width
    "belt": [(0.0, 0.45), (0.30, 0.56), (0.70, 0.62), (1.40, 0.63), (2.20, 0.65), (2.80, 0.68),
             (3.30, 0.62), (3.60, 0.50)],
    "shoulder": [(0.0, 0.95), (3.60, 0.95)],
    # crown: front wing crest, door top, rear wing crest
    "crown_x": [(0.0, 0.36), (0.25, 0.50), (0.70, 0.57), (1.20, 0.60), (1.45, 0.64), (2.40, 0.64),
                (2.80, 0.60), (3.30, 0.54), (3.60, 0.40)],
    "crown_z": [(0.0, 0.48), (0.10, 0.60), (0.25, 0.665), (0.50, 0.705), (0.75, 0.715), (1.05, 0.70),
                (1.40, 0.695), (1.90, 0.71), (2.35, 0.75), (2.75, 0.79), (3.05, 0.775), (3.35, 0.69),
                (3.60, 0.50)],
    # inner point: bonnet and engine lid edge between the wings; height relative to the top line
    "inner_x": [(0.0, 0.24), (0.50, 0.35), (1.30, 0.40), (1.50, 0.40), (2.40, 0.40), (2.70, 0.34),
                (3.30, 0.30), (3.60, 0.22)],
    "inner_dz": [(0.0, 0.01), (0.50, 0.02), (1.30, 0.01), (2.50, 0.0), (3.60, 0.0)],
}

# Rounding of the nose and tail in plan and side view.
ENDS = {"nose": 0.22, "tail": 0.22, "min_x": 0.60, "min_z": 0.65}

BODY = {
    "points": 104,      # per section (Forma loft segs, max 128)
    "sections": 140,
    "arch": {"radius": 0.34, "length": 0.46, "inset": 0.13, "lift": 0.01, "segs": 40},
}

WHEELS = {
    "front_s": 0.72, "rear_s": 2.82,
    "front_track": 1.29, "rear_track": 1.25,
    "radius": 0.29, "rim_radius": 0.19, "width": 0.135, "rim_segs": 64, "tyre_profile": 20, "tyre_segs": 48,
}

# The generator samples these on the body; customize() replaces them with the standing windscreen.
GLASS = {
    "offset": 0.012, "thickness": 0.006,
    "windscreen": {"u_edge": 0.8, "base_centre": 1.30, "base_edge": 1.32, "top_centre": 1.36,
                   "top_edge": 1.38, "rows": 2, "cols": 3},
    "side": {"s0": 1.6, "s1": 1.7, "u_lo": 0.55, "u_hi": 0.6, "taper_s": 1.65, "rows": 2, "cols": 2},
    "rear": {"s0": 2.9, "s1": 3.0, "u_edge": 0.9, "rows": 2, "cols": 3},
}

# Standing low wrap-around windscreen: a plan-view half ellipse from the scuttle round to the doors.
WINDSCREEN = {"base_s": 1.36, "half_width": 0.60, "wrap": 0.25, "sweep_deg": 72, "height": 0.27,
              "end_height": 0.07, "rake_deg": 38, "rows": 8, "cols": 29, "sink": 0.012}

# Cockpit: a boolean cut through the dense body does not pass strict mode, so the body stays
# closed and a dark tonneau sheet covers the cockpit from the windscreen to the head fairing.
TONNEAU = {"s0": 1.47, "s1": 2.42, "u_edge": 0.74, "rows": 18, "cols": 16}

# Head fairing behind the driver (car's left, x < 0), joined to the body.
FAIRING = {"x": -0.265, "s": 2.74, "z": 0.715, "radius": (0.15, 0.34, 0.15)}

LIGHTS = {
    "head": {"x": 0.50, "z": 0.575, "ring_r": 0.085, "lens_r": 0.072, "depth": 0.20, "proud": 0.008,
             "seat": 0.55, "tilt": 40},
    "indicator": {"x": 0.50, "z": 0.43, "size": (0.05, 0.03, 0.05)},
    # two small round lamps per side, inner and outer
    "tail": {"x": 0.52, "x_inner": 0.42, "z": 0.555, "r": 0.034, "size": (0.07, 0.04, 0.07)},
}

BUMPERS = {
    "front": {"z": 0.34, "height": 0.028, "centre_s": 0.45, "sweep": 34, "gap": 0.035, "bulge": 0.0,
              "rows": 3, "cols": 20, "thickness": 0.02},
    "rear": {"z": 0.40, "height": 0.028, "centre_s": 3.15, "sweep": 34, "gap": 0.035, "bulge": 0.0,
             "rows": 3, "cols": 20, "thickness": 0.02},
}

TRIM = {
    "sill": {"s0": 1.3, "s1": 2.4, "u0": 0.30, "u1": 0.31, "rows": 4},
    # dark engine-lid vent under the slats
    "grille": {"s0": 2.98, "s1": 3.34, "u_edge": 0.93, "rows": 12, "cols": 12},
    "slats": 10,
    "handle": {"s": 2.0, "z": 0.60},
    "mirror": {"s": 1.56, "z": 0.73, "side": -1},
    "filler_s": 1.18,
}

INTERIOR = {"seat_x": 0.27, "seat_s": 2.02, "floor_z": 0.31, "dash_s": 1.50, "dash_z": 0.60, "wheel_x": -0.27}

PAINT = (0.76, 0.77, 0.78)      # racing silver

MATERIALS = {
    "paint": {"color": PAINT, "metallic": 0.7, "roughness": 0.3},
    "glass": {"color": (0.80, 0.86, 0.90), "metallic": 0.1, "roughness": 0.05, "alpha": 0.35},
    "chrome": {"color": (0.86, 0.86, 0.88), "metallic": 1.0, "roughness": 0.15},
    "lamp": {"color": (0.95, 0.95, 0.90), "emissive": (1.0, 0.96, 0.85), "emissive_strength": 1.5,
             "roughness": 0.1},
    "indicator": {"color": (1.0, 0.55, 0.10), "emissive": (1.0, 0.45, 0.05), "emissive_strength": 0.5},
    "tail": {"color": (0.70, 0.04, 0.03), "emissive": (0.8, 0.02, 0.02), "emissive_strength": 0.6,
             "roughness": 0.2},
    "grille": {"color": (0.10, 0.10, 0.11), "metallic": 0.4, "roughness": 0.6},
    "interior": {"color": (0.13, 0.11, 0.10), "roughness": 0.8},
    "tonneau": {"color": (0.06, 0.06, 0.07), "roughness": 0.7},
    "leather": {"color": (0.45, 0.20, 0.12), "roughness": 0.6},
    "wood": {"color": (0.42, 0.24, 0.11), "roughness": 0.4},
    "tyre": {"color": (0.05, 0.05, 0.05), "roughness": 0.9},
    "rim": {"color": (0.80, 0.80, 0.82), "metallic": 1.0, "roughness": 0.25},
}


# ---- era features ---------------------------------------------------------------------------

_SPEC = types.SimpleNamespace(MATERIALS=MATERIALS)   # what gen.mat() needs from a spec

def _statements(text):
    """Split Forma source into statements: a line at column 0 plus its indented continuation lines."""
    out = []
    for line in text.splitlines():
        if out and line[:1] in (" ", "\t"):
            out[-1] += "\n" + line
        else:
            out.append(line)
    return out


def _name(stmt):
    head = stmt.split(" = ", 1)
    return head[0] if len(head) == 2 and head[0].isidentifier() else None


def _top_z(car, s, x):
    """Height of the body's upper surface at station s and lateral offset x."""
    lo, hi = car.f["bottom"](s), 1.3
    if not car.inside(s, abs(x), lo + 0.05):
        return None
    for _ in range(30):
        mid = (lo + hi) / 2
        if car.inside(s, abs(x), mid):
            lo = mid
        else:
            hi = mid
    return lo


def _fairing(gen):
    f = FAIRING
    rx, ry, rz = f["radius"]
    return (f"_fairing = sphere(1, segs=16) | scale({gen.fmt(rx)}, {gen.fmt(ry)}, {gen.fmt(rz)}) "
            f"| move({gen.fmt(f['x'])}, {gen.fmt(LENGTH / 2 - f['s'])}, {gen.fmt(f['z'])})")


def _windscreen(car, gen):
    w = WINDSCREEN
    a, b = w["half_width"], w["wrap"]
    th_m = math.radians(w["sweep_deg"])
    rake = math.tan(math.radians(w["rake_deg"]))
    grid = []
    base = []
    for j in range(w["cols"]):
        th = -th_m + 2 * th_m * j / (w["cols"] - 1)
        x, s = a * math.sin(th), w["base_s"] + b * (1 - math.cos(th))
        z = _top_z(car, s, x)
        e = abs(th) / th_m
        h = w["end_height"] + (w["height"] - w["end_height"]) * math.sqrt(max(0.0, 1 - e ** 4))
        base.append((x, s, z - w["sink"], h))
    for i in range(w["rows"]):
        v = i / (w["rows"] - 1)
        row = []
        for x, s, z, h in base:
            # lean the screen back; the sides lean outward a little with the wrap
            row.append((x * (1 + 0.04 * v), car.L / 2 - (s + h * v * rake), z + h * v))
        grid.append(row)
    return gen.sheet("_ws", grid, GLASS["thickness"])


def _tail_lamps(car, gen):
    tl = LIGHTS["tail"]
    parts = []
    for side in (1, -1):
        for x0 in (tl["x"], tl["x_inner"]):
            x = side * x0
            y = car.L / 2 - car.surface_s(x, tl["z"], from_tail=True) + 0.014
            parts.append(f"(cyl({gen.fmt(tl['r'])}, 0.05, segs=24, axis=y) | move({gen.fmt(x)}, {gen.fmt(y - 0.02)}, "
                         f"{gen.fmt(tl['z'])}) | {gen.mat(_SPEC, 'tail')})")
    return "lights_rear = " + parts[0] + "".join(f"\n  | add{p}" for p in parts[1:]) + '\n  | group("car")'


def _trim(car, gen):
    spec = _SPEC
    T = TRIM
    ax = lambda s: car.L / 2 - s
    out = []
    pieces = ["_grille | " + gen.mat(spec, "grille")]
    tn = TONNEAU
    grid = []
    for i in range(tn["rows"]):
        s = gen.lerp(tn["s0"], tn["s1"], i / (tn["rows"] - 1))
        row = []
        for j in range(tn["cols"]):
            c = -1 + 2 * j / (tn["cols"] - 1)
            row.append(car.surface(s, 1 - abs(c) * (1 - tn["u_edge"]), 1 if c >= 0 else -1, 0.006))
        grid.append(row)
    out.append(gen.sheet("_tonneau", grid, 0.006))
    pieces.append(f"_tonneau | {gen.mat(spec, 'tonneau')}")
    # longitudinal slats over the engine-lid vent
    gr = T["grille"]
    n = T["slats"]
    for k in range(n):
        c = -1 + (2 * k + 1) / n                  # never on the centreline
        side = 1 if c > 0 else -1
        u = 1 - abs(c) * (1 - gr["u_edge"]) * 0.92
        du = 0.12 * (1 - gr["u_edge"]) / n
        grid = []
        for i in range(10):
            s = gen.lerp(gr["s0"] + 0.02, gr["s1"] - 0.02, i / 9)
            row = [car.surface(s, u - du, side, 0.014), car.surface(s, u + du, side, 0.014)]
            grid.append(row if side > 0 else row[::-1])
        out.append(gen.sheet(f"_slat{k}", grid, 0.006))
        pieces.append(f"_slat{k} | {gen.mat(spec, 'chrome')}")
    # fuel filler cap on the bonnet, just ahead of the windscreen
    fs = T["filler_s"]
    pieces.append(f"cyl(0.05, 0.03, segs=24) | bevel(top_rim, 0.008) "
                  f"| move(0, {gen.fmt(ax(fs))}, {gen.fmt(car.f['top'](fs) + 0.005)}) | {gen.mat(spec, 'chrome')}")
    # small round mirror on a stalk at the driver's end of the windscreen
    mr = T["mirror"]
    x = mr["side"] * (car.surface_x(mr["s"], mr["z"] - 0.03) - 0.02)
    pieces.append(f"cyl(0.008, 0.08, segs=8) | move({gen.fmt(x)}, {gen.fmt(ax(mr['s']))}, {gen.fmt(mr['z'] + 0.03)}) "
                  f"| {gen.mat(spec, 'chrome')}")
    pieces.append(f"cyl(0.045, 0.025, segs=20, axis=y) | move({gen.fmt(x)}, {gen.fmt(ax(mr['s']))}, {gen.fmt(mr['z'] + 0.10)}) "
                  f"| {gen.mat(spec, 'chrome')}")
    out.append("trim = " + pieces[0] + "".join(f"\n  | add({p})" for p in pieces[1:]) + '\n  | group("car")')
    return out


def _interior(car, gen):
    spec = _SPEC
    I = INTERIOR
    ax = lambda s: car.L / 2 - s
    f = gen.fmt
    fl = I["floor_z"]
    p = []
    for sx in (-I["seat_x"], I["seat_x"]):
        p.append(f"box(0.42, 0.44, 0.09) | bevel(all, 0.03) | move({f(sx)}, {f(ax(I['seat_s']))}, {f(fl + 0.065)}) "
                 f"| {gen.mat(spec, 'leather')}")
        p.append(f"box(0.42, 0.09, 0.40) | bevel(all, 0.035) | rot(-14, 0, 0) "
                 f"| move({f(sx)}, {f(ax(I['seat_s'] + 0.26))}, {f(fl + 0.25)}) | {gen.mat(spec, 'leather')}")
    # dash panel under the scuttle, steering column and the large thin-rimmed wheel
    p.append(f"box(1.00, 0.10, 0.16) | bevel(all, 0.02) | move(0, {f(ax(I['dash_s']))}, {f(I['dash_z'])}) "
             f"| {gen.mat(spec, 'interior')}")
    wx, ws, wz = I["wheel_x"], I["dash_s"] + 0.24, I["dash_z"] + 0.06
    p.append(f"cyl(0.02, 0.30, segs=10, axis=y) | rot(-24, 0, 0) | move({f(wx)}, {f(ax(ws - 0.13))}, {f(wz - 0.06)}) "
             f"| {gen.mat(spec, 'interior')}")
    p.append(f"torus(0.20, 0.012) | rot(66, 0, 0) | move({f(wx)}, {f(ax(ws))}, {f(wz)}) | {gen.mat(spec, 'wood')}")
    p.append(f"box(0.016, 0.36, 0.012) | rot(66, 0, 0) | move({f(wx)}, {f(ax(ws))}, {f(wz)}) | {gen.mat(spec, 'chrome')}")
    # padded headrest on the front of the head fairing
    p.append(f"box(0.24, 0.05, 0.14) | bevel(all, 0.02) | move({f(FAIRING['x'])}, {f(ax(TONNEAU['s1'] + 0.01))}, "
             f"{f(FAIRING['z'] + 0.04)}) | {gen.mat(spec, 'leather')}")
    return "interior = " + p[0] + "".join(f"\n  | add({q})" for q in p[1:]) + '\n  | group("car")'


def customize(text, car, gen):
    drop = {"_ws", "_sw_r", "_sw_l", "_rw", "_sill_r", "_sill_l"}
    out = []
    for st in _statements(text):
        name = _name(st)
        if name in drop:
            continue
        if name == "body":
            out.append(_fairing(gen))
            st = st.replace("\n  | smooth(angle=40)", "\n  | add(_fairing)\n  | smooth(angle=40)")
        elif name == "glass":
            out.append(_windscreen(car, gen))
            st = f'glass = _ws | {gen.mat(_SPEC, "glass")} | smooth(angle=50) | group("car")'
        elif name == "lights_rear":
            st = _tail_lamps(car, gen)
        elif name == "trim":
            out.extend(_trim(car, gen))
            continue
        elif name == "interior":
            st = _interior(car, gen)
        out.append(st)
    return "\n".join(out) + "\n"

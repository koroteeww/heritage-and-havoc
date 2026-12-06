"""Shared tables for the Halden 95 Coupe and the 95 Turbo (mid-1990s rear-engined fastback coupe).

Proportions follow the last air-cooled generation of the small rear-engined fastback: the familiar
greenhouse over a smoother, lower body, a sloped front with raked lamps set lower in the wings, wide
smooth rear hips that flow out of the doors, body-colour bumpers with a dark intake band and
valance, and a slim full-width red light band across the tail.
Dimensions: length 4.25 m, width 1.735 m, height 1.30 m, wheelbase 2.27 m, track 1.41 / 1.44 m,
17-inch wheels.

The 95 Coupe uses these tables as they are; the 95 Turbo copies them and widens the rear, adds a
fixed wing and fits bigger wheels. Call tables() for fresh copies and customize() from both specs.
All tables are [(s, value), ...] with s in metres from the nose. Heights are above the ground,
widths are half-widths from the centreline.
"""
import copy
import math

LENGTH = 4.25

PROFILE = {
    # centreline top: rounded bumper, sloped bonnet, windscreen, roof, fastback, engine lid, tail
    "top": [(0.0, 0.46), (0.05, 0.52), (0.16, 0.565), (0.40, 0.62), (0.80, 0.69), (1.17, 0.77),
            (1.46, 0.835), (1.53, 0.87), (1.78, 1.09), (2.02, 1.265), (2.19, 1.30), (2.40, 1.305),
            (2.61, 1.285), (2.81, 1.24), (3.07, 1.155), (3.36, 1.05), (3.66, 0.95), (3.92, 0.865),
            (4.06, 0.815), (4.15, 0.775), (4.21, 0.72), (4.25, 0.62)],
    "bottom": [(0.0, 0.25), (0.10, 0.20), (0.40, 0.175), (0.86, 0.165), (1.27, 0.155), (2.81, 0.155),
               (3.41, 0.175), (3.90, 0.21), (4.14, 0.25), (4.25, 0.30)],
    # rise of the lower body corner above the bottom line
    "sill": [(0.0, 0.06), (4.25, 0.06)],
    # narrower doors between the front wings and the wide smooth rear hips
    "half_width": [(0.0, 0.70), (0.18, 0.795), (0.50, 0.838), (0.90, 0.848), (1.30, 0.832), (1.90, 0.812),
                   (2.45, 0.822), (2.85, 0.856), (3.20, 0.8675), (3.60, 0.862), (3.98, 0.835), (4.25, 0.77)],
    # the hips carry the widest point up over the rear wheels
    "widest_z": [(0.0, 0.42), (0.50, 0.50), (0.90, 0.53), (2.00, 0.52), (2.90, 0.57), (3.30, 0.60),
                 (3.80, 0.58), (4.25, 0.50)],
    # beltline (shoulder) height and its half-width as a fraction of the widest half-width
    "belt": [(0.0, 0.50), (0.32, 0.63), (0.86, 0.725), (1.48, 0.845), (2.09, 0.875), (2.71, 0.895),
             (3.17, 0.89), (3.61, 0.84), (4.00, 0.77), (4.25, 0.66)],
    "shoulder": [(0.0, 0.965), (2.40, 0.965), (3.20, 0.95), (4.25, 0.96)],
    # crown: low front wing crest over the raked lamps, roof edge, then the broad rear hip
    "crown_x": [(0.0, 0.57), (0.21, 0.62), (0.96, 0.64), (1.42, 0.67), (1.53, 0.686), (2.09, 0.598),
                (2.61, 0.598), (2.97, 0.67), (3.22, 0.75), (3.70, 0.75), (4.25, 0.65)],
    "crown_z": [(0.0, 0.54), (0.14, 0.69), (0.36, 0.76), (0.70, 0.795), (1.06, 0.818), (1.48, 0.858),
                (2.09, 1.24), (2.61, 1.24), (2.91, 1.12), (3.22, 0.93), (3.61, 0.88), (4.00, 0.81),
                (4.25, 0.69)],
    # inner point: bonnet edge between the wings, roof, engine lid; height relative to the top line
    "inner_x": [(0.0, 0.32), (0.54, 0.36), (1.42, 0.40), (2.09, 0.312), (2.71, 0.312), (3.32, 0.39),
                (4.25, 0.36)],
    "inner_dz": [(0.0, 0.0), (0.32, 0.012), (1.37, 0.01), (1.53, 0.0), (2.09, -0.015), (2.71, -0.015),
                 (3.32, -0.03), (4.25, -0.02)],
}

# Rounding of the nose and tail in plan and side view: a smooth rounded front, a fuller tail.
ENDS = {"nose": 0.17, "tail": 0.11, "min_x": 0.70, "min_z": 0.70}

BODY = {
    "points": 104,      # per section (Forma loft segs, max 128)
    "sections": 138,
    "arch": {"radius": 0.37, "length": 0.58, "inset": 0.10, "lift": 0.012, "segs": 40},
}

WHEELS = {
    "front_s": 0.88, "rear_s": 3.15,
    "front_track": 1.41, "rear_track": 1.44,
    "radius": 0.315, "rim_radius": 0.215, "width": 0.225, "rim_segs": 48, "tyre_profile": 20, "tyre_segs": 48,
    "spokes": 5,
}

GLASS = {
    "offset": 0.012, "thickness": 0.006,
    "windscreen": {"u_edge": 0.735, "base_centre": 1.50, "base_edge": 1.55, "top_centre": 2.02,
                   "top_edge": 2.10, "rows": 10, "cols": 18},
    "side": {"s0": 1.60, "s1": 3.10, "u_lo": 0.583, "u_hi": 0.705, "taper_s": 2.73, "rows": 24, "cols": 6},
    "rear": {"s0": 2.75, "s1": 3.36, "u_edge": 0.84, "rows": 10, "cols": 14},
}

LIGHTS = {
    # raked lamps set low in the sloping wings
    "head": {"x": 0.59, "z": 0.615, "ring_r": 0.10, "lens_r": 0.088, "depth": 0.15, "proud": 0.004, "seat": 0.75,
             "tilt": 24},
    # combined indicator units in the front bumper corners
    "indicator": {"x": 0.58, "z": 0.37, "size": (0.20, 0.04, 0.05)},
    # slim full-width light band across the tail (customize() builds it from z0/z1)
    "tail": {"x": 0.60, "z": 0.72, "size": (0.20, 0.05, 0.06), "z0": 0.695, "z1": 0.765, "centre_s": 3.95,
             "lamp_x": 0.36},
}

# Dark intake band in the front bumper and a dark valance under the rear bumper; the body-colour
# bumpers themselves are part of the body loft.
BUMPERS = {
    "front": {"z": 0.29, "height": 0.07, "centre_s": 0.55, "sweep": 56, "gap": 0.006, "bulge": 0.006,
              "rows": 5, "cols": 36, "thickness": 0.02},
    "rear": {"z": 0.36, "height": 0.06, "centre_s": 3.80, "sweep": 70, "gap": 0.006, "bulge": 0.006,
             "rows": 5, "cols": 36, "thickness": 0.02},
}

TRIM = {
    "sill": {"s0": 1.30, "s1": 2.74, "u0": 0.27, "u1": 0.30, "rows": 20},
    "grille": {"s0": 3.72, "s1": 3.98, "u_edge": 0.93, "rows": 8, "cols": 10},
    "handle": {"s": 2.52, "z": 0.82},
    "mirror": {"s": 1.70, "z": 0.89, "side": -1},
}

INTERIOR = {"seat_x": 0.32, "seat_s": 2.35, "floor_z": 0.28, "dash_s": 1.70, "dash_z": 0.79, "wheel_x": -0.36}

MATERIALS = {
    "paint": {"color": (0.95, 0.80, 0.10), "metallic": 0.0, "roughness": 0.22},
    "glass": {"color": (0.05, 0.06, 0.08), "metallic": 0.2, "roughness": 0.05},
    # the generator's trim material; on this car strips, handles and mirror are satin black
    "chrome": {"color": (0.05, 0.05, 0.055), "metallic": 0.1, "roughness": 0.5},
    "lamp_ring": {"color": (0.70, 0.72, 0.75), "metallic": 1.0, "roughness": 0.12},
    "lamp": {"color": (0.80, 0.82, 0.85), "emissive": (1.0, 0.97, 0.90), "emissive_strength": 1.0,
             "metallic": 0.4, "roughness": 0.06},
    "indicator": {"color": (0.95, 0.70, 0.30), "emissive": (1.0, 0.55, 0.10), "emissive_strength": 0.4},
    "tail": {"color": (0.72, 0.04, 0.03), "emissive": (0.85, 0.02, 0.02), "emissive_strength": 0.7,
             "roughness": 0.15},
    "tail_band": {"color": (0.32, 0.03, 0.03), "metallic": 0.1, "roughness": 0.12},
    "grille": {"color": (0.06, 0.06, 0.065), "metallic": 0.3, "roughness": 0.6},
    "bumper": {"color": (0.05, 0.05, 0.055), "roughness": 0.55},
    "interior": {"color": (0.12, 0.10, 0.09), "roughness": 0.8},
    "tyre": {"color": (0.05, 0.05, 0.05), "roughness": 0.9},
    "rim": {"color": (0.80, 0.81, 0.83), "metallic": 1.0, "roughness": 0.22},
    "rim_dark": {"color": (0.12, 0.12, 0.13), "metallic": 0.5, "roughness": 0.5},
}

NAMES = ("PROFILE", "ENDS", "BODY", "WHEELS", "GLASS", "LIGHTS", "BUMPERS", "TRIM", "INTERIOR", "MATERIALS")


def tables():
    """Fresh deep copies of every shared table, by name, so a spec can change its own copy."""
    return {n: copy.deepcopy(globals()[n]) for n in NAMES}


def widen(points, s0, s1, extra):
    """Add `extra` to a table's values, faded in from s0 to s1 (smoothstep) and held after s1."""
    out = []
    for s, v in points:
        t = min(1.0, max(0.0, (s - s0) / (s1 - s0)))
        out.append((s, round(v + extra * t * t * (3 - 2 * t), 4)))
    return out


# ---- era features ---------------------------------------------------------------------------------

def _statements(text):
    """Split Forma source into top-level statements (a statement plus its indented continuation lines)."""
    out = []
    for line in text.rstrip("\n").split("\n"):
        if out and line.startswith(" "):
            out[-1] += "\n" + line
        else:
            out.append(line)
    return out


def _replace(stmts, name, new):
    for i, st in enumerate(stmts):
        if st.startswith(f"{name} = "):
            stmts[i] = new
            return
    raise KeyError(name)


def _plan_band(car, centre_s, z0, z1, sweep, gap, rows, cols):
    """Grid that follows the body outline in plan view between heights z0 and z1."""
    grid = []
    sign = -1 if centre_s < car.L / 2 else 1
    for i in range(rows):
        z = z0 + (z1 - z0) * i / (rows - 1)
        row = []
        for j in range(cols):
            phi = math.radians(-sweep + 2 * sweep * j / (cols - 1))
            s, x = car.plan_boundary(z, centre_s, phi)
            row.append(car.world(s + sign * math.cos(phi) * gap, x + math.sin(phi) * gap, z))
        grid.append(row)
    return grid


def customize(text, car, gen, body_extra=()):
    """Era features for both cars. body_extra: Forma expressions added to the painted body shell."""
    spec = car.spec
    mat, fmt = gen.mat, gen.fmt
    stmts = _statements(text)
    extra = []

    # bright lamp rings while the rest of the trim is black
    for i, st in enumerate(stmts):
        if st.startswith("lights_front = "):
            stmts[i] = st.replace(mat(spec, "chrome"), mat(spec, "lamp_ring"))

    # rear: slim red band across the whole tail with brighter lamp sections at the corners
    tl = spec.LIGHTS["tail"]
    extra.append(gen.sheet("_tail_band", _plan_band(car, tl["centre_s"], tl["z0"], tl["z1"], 84, 0.006, 4, 52),
                           0.008))
    lamp_grid = _plan_band(car, tl["centre_s"], tl["z0"] + 0.004, tl["z1"] - 0.004, 84, 0.012, 4, 52)
    pieces = [f"_tail_band | {mat(spec, 'tail_band')}"]
    for side, nm in ((1, "_tail_r"), (-1, "_tail_l")):
        cols = [j for j in range(len(lamp_grid[0])) if side * lamp_grid[0][j][0] > tl["lamp_x"]]
        extra.append(gen.sheet(nm, [[row[j] for j in cols] for row in lamp_grid], 0.010))
        pieces.append(f"{nm} | {mat(spec, 'tail')}")
    _replace(stmts, "lights_rear", "lights_rear = " + pieces[0] + "".join(f"\n  | add({p})" for p in pieces[1:])
             + '\n  | group("car")')

    # bumpers: dark intake band and rear valance instead of rub strips
    for name in ("bumper_front", "bumper_rear"):
        _replace(stmts, name, f"{name} = _{name} | {mat(spec, 'bumper')} | smooth(angle=60) | group(\"car\")")

    # extra painted pieces on the body shell (the Turbo's wing)
    if body_extra:
        for i, st in enumerate(stmts):
            if st.startswith("body = "):
                adds = "".join(f"\n  | add({e} | {mat(spec, 'paint')})" for e in body_extra)
                stmts[i] = st.replace("\n  | smooth(angle=40)", adds + "\n  | smooth(angle=40)", 1)

    # wheels: keep the generated tyre, replace the plain rim with a five-spoke one
    W = spec.WHEELS
    rr, hw = W["rim_radius"], W["width"] / 2
    wheel = next(st for st in stmts if st.startswith("_wheel = "))
    tyre = wheel.split("\n  | add(")[0]
    parts = [tyre.removeprefix("_wheel = "),
             f"cyl({fmt(rr - 0.002)}, {fmt(W['width'] - 0.05)}, segs={W['rim_segs']}, axis=x) "
             f"| move({fmt(-0.012)}, 0, 0) | {mat(spec, 'rim_dark')}",
             f"pipe({fmt(rr)}, {fmt(rr - 0.022)}, 0.024, segs={W['rim_segs']}) | rot(0, 90, 0) "
             f"| move({fmt(hw - 0.024)}, 0, 0) | {mat(spec, 'rim')}",
             f"cyl(0.07, 0.034, segs=20, axis=x) | move({fmt(hw - 0.03)}, 0, 0) | {mat(spec, 'rim')}"]
    span = rr - 0.02 - 0.066
    for k in range(W["spokes"]):
        parts.append(f"box(0.03, 0.075, {fmt(span)}) | bevel(all, 0.01) "
                     f"| move({fmt(hw - 0.03)}, 0, {fmt(0.066 + span / 2)}) "
                     f"| rot({fmt(360 / W['spokes'] * k)}, 0, 0) | {mat(spec, 'rim')}")
    _replace(stmts, "_wheel", "_wheel = " + parts[0] + "".join(f"\n  | add({p})" for p in parts[1:]))

    # helper sheets go right after the body loft so every later part can use them
    i = next(i for i, st in enumerate(stmts) if st.startswith("_shell = "))
    stmts[i + 1:i + 1] = extra
    return "\n".join(stmts) + "\n"

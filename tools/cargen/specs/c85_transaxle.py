"""Halden 85 Transaxle: 1980s front-engined transaxle sports coupe.

Proportions follow the classic front-engined transaxle coupe of 1982-91: long low bonnet with flush
closed pop-up headlamp lids on the wing tops, an integrated nose with a wide intake, strongly flared
box-shaped wheel arches, a steep windscreen, and a big curved glass hatch that forms the fastback
over a short rear deck with a black spoiler lip and a full-width rear light band.
Dimensions: length 4.20 m, width 1.735 m, height 1.275 m, wheelbase 2.40 m, track 1.48 / 1.45 m,
16-inch wheels.

All tables are [(s, value), ...] with s in metres from the nose. Heights are above the ground,
widths are half-widths from the centreline.
"""
import math
import re

ID = "c85_transaxle"
NAME = "Halden 85 Transaxle"
LENGTH = 4.20

PROFILE = {
    # centreline top: nose, bonnet, windscreen, roof, glass hatch, rear deck, tail
    "top": [(0.0, 0.56), (0.06, 0.63), (0.20, 0.665), (0.60, 0.715), (1.00, 0.765), (1.45, 0.83),
            (1.72, 0.875), (1.80, 0.90), (2.05, 1.06), (2.30, 1.205), (2.48, 1.262), (2.62, 1.275),
            (2.78, 1.268), (2.95, 1.235), (3.25, 1.15), (3.55, 1.06), (3.80, 0.99), (3.92, 0.97),
            (4.06, 0.955), (4.15, 0.935), (4.20, 0.88)],
    "bottom": [(0.0, 0.30), (0.08, 0.21), (0.30, 0.17), (0.90, 0.15), (3.10, 0.15), (3.70, 0.19),
               (4.05, 0.28), (4.20, 0.34)],
    # rise of the lower body corner above the bottom line
    "sill": [(0.0, 0.06), (4.20, 0.06)],
    # box flares: full width over both axles, pulled in along the doors
    "half_width": [(0.0, 0.78), (0.25, 0.835), (0.50, 0.862), (0.84, 0.8675), (1.20, 0.862), (1.34, 0.80),
                   (2.74, 0.80), (2.88, 0.862), (3.24, 0.8675), (3.60, 0.862), (3.95, 0.84), (4.20, 0.80)],
    # the flares carry the widest point up to a flat ledge over each wheel
    "widest_z": [(0.0, 0.42), (0.40, 0.55), (0.84, 0.60), (1.20, 0.58), (1.36, 0.50), (2.72, 0.50),
                 (2.88, 0.60), (3.24, 0.62), (3.70, 0.60), (4.20, 0.52)],
    # beltline (shoulder) height and its half-width as a fraction of the widest half-width
    "belt": [(0.0, 0.56), (0.30, 0.64), (0.84, 0.70), (1.50, 0.79), (1.85, 0.86), (2.40, 0.90),
             (3.00, 0.915), (3.40, 0.905), (3.90, 0.86), (4.20, 0.80)],
    # pulled in over the flares so the belt runs straight while the arches step out below it
    "shoulder": [(0.0, 0.975), (0.40, 0.93), (1.20, 0.93), (1.34, 0.975), (2.74, 0.975), (2.88, 0.915),
                 (3.70, 0.915), (4.20, 0.95)],
    # crown: front wing crest, then A-pillar and roof edge, then the hatch edge and rear deck
    "crown_x": [(0.0, 0.56), (0.25, 0.68), (0.90, 0.71), (1.50, 0.70), (1.80, 0.69), (2.30, 0.585),
                (2.70, 0.575), (3.10, 0.62), (3.60, 0.67), (4.00, 0.70), (4.20, 0.64)],
    "crown_z": [(0.0, 0.60), (0.15, 0.665), (0.84, 0.735), (1.50, 0.82), (1.80, 0.88), (2.30, 1.19),
                (2.55, 1.24), (2.80, 1.23), (3.20, 1.11), (3.60, 1.00), (3.95, 0.945), (4.20, 0.87)],
    # inner point: bonnet edge between the wings, roof, hatch; height relative to the top line
    "inner_x": [(0.0, 0.30), (0.50, 0.36), (1.50, 0.40), (2.10, 0.32), (2.70, 0.32), (3.30, 0.38),
                (4.20, 0.36)],
    "inner_dz": [(0.0, 0.0), (0.30, 0.012), (1.40, 0.01), (1.80, 0.0), (2.20, -0.012), (2.70, -0.012),
                 (3.30, -0.02), (4.20, -0.015)],
}

# Rounding of the nose and tail in plan and side view.
ENDS = {"nose": 0.16, "tail": 0.10, "min_x": 0.70, "min_z": 0.70}

BODY = {
    "points": 100,      # per section (Forma loft segs, max 128)
    "sections": 140,
    "arch": {"radius": 0.375, "length": 0.55, "inset": 0.10, "lift": 0.012, "segs": 48},
}

WHEELS = {
    "front_s": 0.84, "rear_s": 3.24,
    "front_track": 1.48, "rear_track": 1.45,
    "radius": 0.31, "rim_radius": 0.205, "width": 0.205, "rim_segs": 64, "tyre_profile": 20, "tyre_segs": 48,
}

GLASS = {
    "offset": 0.012, "thickness": 0.006,
    "windscreen": {"u_edge": 0.735, "base_centre": 1.83, "base_edge": 1.88, "top_centre": 2.36,
                   "top_edge": 2.42, "rows": 10, "cols": 18},
    "side": {"s0": 1.92, "s1": 3.35, "u_lo": 0.585, "u_hi": 0.705, "taper_s": 2.95, "rows": 24, "cols": 6},
    "rear": {"s0": 2.84, "s1": 3.86, "u_edge": 0.745, "rows": 12, "cols": 16},
}

# Round headlamps are not used: the pop-up lamps are closed, so customize() replaces the
# generated front lights with bumper lamps. The generator still reads these keys.
LIGHTS = {
    "head": {"x": 0.55, "z": 0.60, "ring_r": 0.05, "lens_r": 0.04, "depth": 0.10, "proud": 0.0, "seat": 0.5, "tilt": 0},
    "indicator": {"x": 0.60, "z": 0.45, "size": (0.14, 0.04, 0.05)},
    "tail": {"x": 0.62, "z": 0.74, "size": (0.30, 0.05, 0.10)},
}

# Black rubber rub strips; the body-colour nose and tail are part of the body loft.
BUMPERS = {
    "front": {"z": 0.475, "height": 0.05, "centre_s": 0.70, "sweep": 70, "gap": 0.012, "bulge": 0.010,
              "rows": 5, "cols": 40, "thickness": 0.03},
    "rear": {"z": 0.50, "height": 0.06, "centre_s": 3.55, "sweep": 70, "gap": 0.010, "bulge": 0.008,
             "rows": 5, "cols": 40, "thickness": 0.025},
}

TRIM = {
    "sill": {"s0": 1.32, "s1": 2.78, "u0": 0.436, "u1": 0.452, "rows": 20},
    "grille": {"s0": 3.90, "s1": 4.02, "u_edge": 0.90, "rows": 4, "cols": 10},   # replaced in customize()
    "handle": {"s": 2.62, "z": 0.86},
    "mirror": {"s": 2.00, "z": 0.90, "side": -1},
}

INTERIOR = {"seat_x": 0.33, "seat_s": 2.55, "floor_z": 0.26, "dash_s": 1.98, "dash_z": 0.82, "wheel_x": -0.36}

PAINT = (0.78, 0.04, 0.04)      # guards red

MATERIALS = {
    "paint": {"color": PAINT, "metallic": 0.0, "roughness": 0.22},
    "glass": {"color": (0.05, 0.06, 0.08), "metallic": 0.2, "roughness": 0.05},
    # the generator calls trim "chrome"; customize() renames it, this era's trim is black
    "chrome": {"color": (0.05, 0.05, 0.055), "metallic": 0.0, "roughness": 0.55},
    "lamp": {"color": (0.92, 0.92, 0.90), "emissive": (1.0, 0.96, 0.85), "emissive_strength": 0.6,
             "roughness": 0.1},
    "indicator": {"color": (1.0, 0.55, 0.10), "emissive": (1.0, 0.45, 0.05), "emissive_strength": 0.5},
    "tail": {"color": (0.70, 0.04, 0.03), "emissive": (0.8, 0.02, 0.02), "emissive_strength": 0.6,
             "roughness": 0.2},
    "tail_band": {"color": (0.28, 0.03, 0.03), "metallic": 0.1, "roughness": 0.15},
    "grille": {"color": (0.06, 0.06, 0.065), "metallic": 0.2, "roughness": 0.6},
    "interior": {"color": (0.10, 0.09, 0.085), "roughness": 0.8},
    "tyre": {"color": (0.05, 0.05, 0.05), "roughness": 0.9},
    "rim": {"color": (0.78, 0.79, 0.80), "metallic": 1.0, "roughness": 0.3},
    "rim_hole": {"color": (0.10, 0.10, 0.11), "metallic": 0.3, "roughness": 0.6},
}


def _block(text, name, new):
    """Replace the generated `name = ... | group("car")` statement with new text."""
    start = text.index(f"\n{name} = ") + 1
    end = text.index('| group("car")', start) + len('| group("car")')
    return text[:start] + new + text[end:]


def _plan_band(car, gen, centre_s, z0, z1, sweep, gap, rows, cols):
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


def _surface_patch(car, s0, s1, u0, u1, side, off, rows, cols):
    grid = []
    for i in range(rows):
        s = s0 + (s1 - s0) * i / (rows - 1)
        row = [car.surface(s, u0 + (u1 - u0) * j / (cols - 1), side, off) for j in range(cols)]
        grid.append(row if side > 0 else row[::-1])
    return grid


def customize(text, car, gen):
    spec = car.spec
    axle_y = lambda s: car.L / 2 - s      # noqa: E731
    out = []

    # ---- front lights: closed pop-up lamps leave only the bumper lamps ----
    parts = []
    for side in (1, -1):
        for x, z, size, key in ((0.66, 0.41, (0.17, 0.05, 0.05), "indicator"),
                                (0.47, 0.41, (0.17, 0.05, 0.05), "lamp"),
                                (0.50, 0.28, (0.16, 0.05, 0.06), "lamp")):
            y = axle_y(car.surface_s(x, z)) + 0.010 - size[1] / 2
            parts.append(f"(box({gen.fmt(size[0])}, {gen.fmt(size[1])}, {gen.fmt(size[2])}) | bevel(all, 0.008) "
                         f"| move({gen.fmt(side * x)}, {gen.fmt(y)}, {gen.fmt(z)}) | {gen.mat(spec, key)})")
    text = _block(text, "lights_front",
                  "lights_front = " + parts[0] + "".join(f"\n  | add{p}" for p in parts[1:]) + '\n  | group("car")')

    # ---- rear lights: full-width band between the tail lamps ----
    band = _plan_band(car, gen, 3.70, 0.71, 0.82, 80, 0.006, 4, 48)
    out.append(gen.sheet("_tail_band", band, 0.008))
    lamp_grid = _plan_band(car, gen, 3.70, 0.71, 0.82, 80, 0.014, 4, 48)
    lamps = []
    for side, nm in ((1, "_tail_r"), (-1, "_tail_l")):
        cols = [j for j in range(len(lamp_grid[0])) if side * lamp_grid[0][j][0] > 0.34]
        out.append(gen.sheet(nm, [[row[j] for j in cols] for row in lamp_grid], 0.010))
        lamps.append(nm)
    text = _block(text, "lights_rear",
                  f"lights_rear = _tail_band | {gen.mat(spec, 'tail_band')}\n"
                  + "".join(f"  | add({nm} | {gen.mat(spec, 'tail')})\n" for nm in lamps)
                  + '  | group("car")')

    # ---- trim: front intake, spoiler lip, pop-up lamp lid seams ----
    intake = _plan_band(car, gen, 0.60, 0.25, 0.37, 38, 0.006, 4, 24)
    out.append(gen.sheet("_intake", intake, 0.008))
    text = re.sub(r"_grille = sheet\(\[.*?\], t=[\d.]+\)\n", "", text, flags=re.S)
    text = text.replace("_grille | ", "_intake | ")
    grid = []
    for s, off in ((3.86, 0.008), (3.94, 0.030)):
        row = []
        for j in range(17):
            c = -1 + 2 * j / 16
            row.append(car.surface(s, 1 - abs(c) * (1 - 0.68), 1 if c >= 0 else -1, off))
        grid.append(row)
    out.append(gen.sheet("_lip", grid, 0.010))
    seams = []
    for side in (1, -1):
        for k, (s0, s1, u0, u1) in enumerate(((0.10, 0.60, 0.722, 0.730), (0.10, 0.60, 0.802, 0.810),
                                              (0.10, 0.115, 0.722, 0.810), (0.585, 0.60, 0.722, 0.810))):
            nm = f"_lid{'r' if side > 0 else 'l'}{k}"
            out.append(gen.sheet(nm, _surface_patch(car, s0, s1, u0, u1, side, 0.003, 8 if k < 2 else 2, 2 if k < 2 else 6), 0.003))
            seams.append(nm)
    extra = "".join(f"\n  | add(_lip | {gen.mat(spec, 'chrome')})") + "".join(
        f"\n  | add({nm} | {gen.mat(spec, 'grille')})" for nm in seams)
    text = text.replace('\n  | group("car")\ninterior = ', extra + '\n  | group("car")\ninterior = ', 1)

    # phone-dial rims: a ring of dark round recesses on the rim face
    rim = f"| rot(0, 90, 0) | {gen.mat(spec, 'rim')})"
    hw = spec.WHEELS["width"] / 2 - 0.012
    text = text.replace(rim, rim + f"\n  | add(cyl(0.034, 0.010, segs=16, axis=x) | radial(9, r=0.128, axis=x) "
                                    f"| move({gen.fmt(hw - 0.016)}, 0, 0) | {gen.mat(spec, 'rim_hole')})", 1)

    # the generator's trim material is named chrome; on this car it is black
    text = text.replace('mat("chrome"', 'mat("trim_black"')
    # new sheets go before the parts that use them
    i = text.index("\nlights_front = ") + 1
    return text[:i] + "\n".join(out) + "\n" + text[i:]


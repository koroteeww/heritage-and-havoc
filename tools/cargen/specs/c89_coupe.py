"""Halden 89 Coupe: late-1980s generation of the rear-engined fastback coupe.

Proportions follow the late-80s update of the classic small rear-engined fastback: the same
greenhouse and sloping roof as the 64 Coupe, but with integrated body-colour bumpers that wrap the
nose and tail, flatter flanks with plastic sill skirts, upright round headlights in the raised
front wings, a full-width red reflector band between the tail lamps, and a slatted engine lid.
Dimensions: length 4.25 m, width 1.65 m, height 1.31 m, wheelbase 2.27 m, track 1.38 / 1.37 m,
16-inch wheels.

All tables are [(s, value), ...] with s in metres from the nose. Heights are above the ground,
widths are half-widths from the centreline.
"""
import math

ID = "c89_coupe"
NAME = "Halden 89 Coupe"
LENGTH = 4.25

PROFILE = {
    # centreline top: bumper face, bonnet, windscreen, roof, fastback, engine lid, bumper face
    "top": [(0.0, 0.50), (0.04, 0.545), (0.12, 0.585), (0.32, 0.630), (0.75, 0.705), (1.17, 0.785),
            (1.46, 0.845), (1.53, 0.880), (1.78, 1.100), (2.02, 1.275), (2.19, 1.310), (2.40, 1.315),
            (2.61, 1.295), (2.81, 1.250), (3.07, 1.165), (3.36, 1.055), (3.66, 0.950), (3.92, 0.860),
            (4.06, 0.805), (4.14, 0.765), (4.21, 0.72), (4.25, 0.64)],
    "bottom": [(0.0, 0.26), (0.08, 0.215), (0.38, 0.19), (0.86, 0.18), (1.27, 0.17), (2.81, 0.17),
               (3.41, 0.19), (3.90, 0.22), (4.14, 0.25), (4.25, 0.29)],
    # rise of the lower body corner above the bottom line
    "sill": [(0.0, 0.06), (4.25, 0.06)],
    # integrated bumpers keep the nose and tail full width
    "half_width": [(0.0, 0.70), (0.16, 0.785), (0.50, 0.818), (0.90, 0.826), (1.37, 0.818), (2.09, 0.812),
                   (2.71, 0.818), (3.12, 0.830), (3.56, 0.828), (3.95, 0.805), (4.25, 0.755)],
    # flatter flanks: the widest point stays low and level along the doors
    "widest_z": [(0.0, 0.42), (0.54, 0.50), (2.09, 0.53), (3.70, 0.54), (4.25, 0.50)],
    # beltline (shoulder) height and its half-width as a fraction of the widest half-width
    "belt": [(0.0, 0.52), (0.32, 0.65), (0.86, 0.735), (1.48, 0.855), (2.09, 0.885), (2.71, 0.905),
             (3.17, 0.895), (3.61, 0.84), (4.00, 0.76), (4.25, 0.67)],
    "shoulder": [(0.0, 0.965), (4.25, 0.965)],
    # crown: front wing crest, then A-pillar and roof edge (drip rail), then rear hip
    "crown_x": [(0.0, 0.57), (0.21, 0.61), (0.96, 0.624), (1.42, 0.666), (1.53, 0.686), (2.09, 0.598),
                (2.61, 0.598), (2.97, 0.645), (3.22, 0.70), (3.70, 0.70), (4.25, 0.64)],
    "crown_z": [(0.0, 0.56), (0.12, 0.74), (0.32, 0.795), (0.64, 0.815), (1.06, 0.832), (1.48, 0.868),
                (2.09, 1.25), (2.61, 1.25), (2.91, 1.135), (3.22, 0.93), (3.61, 0.875), (4.00, 0.80),
                (4.25, 0.68)],
    # inner point: bonnet edge between the wings, roof, engine lid; height relative to the top line
    "inner_x": [(0.0, 0.30), (0.54, 0.343), (1.42, 0.395), (2.09, 0.312), (2.71, 0.312), (3.32, 0.374),
                (4.25, 0.34)],
    "inner_dz": [(0.0, 0.0), (0.32, 0.018), (1.37, 0.015), (1.53, 0.0), (2.09, -0.015), (2.71, -0.015),
                 (3.32, -0.035), (4.25, -0.02)],
}

# Rounding of the nose and tail in plan and side view: blunter than the 64, the bumpers are flat-faced.
ENDS = {"nose": 0.13, "tail": 0.10, "min_x": 0.74, "min_z": 0.74}

BODY = {
    "points": 104,      # per section (Forma loft segs, max 128)
    "sections": 140,
    "arch": {"radius": 0.365, "length": 0.55, "inset": 0.10, "lift": 0.012, "segs": 40},
}

WHEELS = {
    "front_s": 0.88, "rear_s": 3.15,
    "front_track": 1.38, "rear_track": 1.37,
    "radius": 0.31, "rim_radius": 0.205, "width": 0.205, "rim_segs": 64, "tyre_profile": 20, "tyre_segs": 48,
}

GLASS = {
    "offset": 0.012, "thickness": 0.006,
    "windscreen": {"u_edge": 0.735, "base_centre": 1.50, "base_edge": 1.55, "top_centre": 2.02,
                   "top_edge": 2.10, "rows": 10, "cols": 18},
    "side": {"s0": 1.60, "s1": 3.10, "u_lo": 0.583, "u_hi": 0.705, "taper_s": 2.73, "rows": 24, "cols": 6},
    "rear": {"s0": 2.75, "s1": 3.36, "u_edge": 0.84, "rows": 10, "cols": 14},
}

LIGHTS = {
    "head": {"x": 0.60, "z": 0.665, "ring_r": 0.095, "lens_r": 0.080, "depth": 0.30, "proud": 0.010, "seat": 0.7, "tilt": 8},
    # orange indicators set into the front bumper below the rub strip
    "indicator": {"x": 0.55, "z": 0.33, "size": (0.16, 0.04, 0.05)},
    # tail lamps and the red reflector band between them come from customize()
    "tail": {"x": 0.60, "z": 0.70, "size": (0.20, 0.05, 0.08), "z0": 0.665, "z1": 0.755, "centre_s": 3.95},
}

# Black rubber rub strips across the body-colour bumpers; the bumpers are part of the body loft.
BUMPERS = {
    "front": {"z": 0.42, "height": 0.06, "centre_s": 0.50, "sweep": 74, "gap": 0.010, "bulge": 0.008,
              "rows": 5, "cols": 40, "thickness": 0.025},
    "rear": {"z": 0.47, "height": 0.06, "centre_s": 3.80, "sweep": 74, "gap": 0.010, "bulge": 0.008,
             "rows": 5, "cols": 40, "thickness": 0.025},
}

TRIM = {
    # plastic sill skirts between the arches
    "sill": {"s0": 1.27, "s1": 2.76, "u0": 0.27, "u1": 0.33, "rows": 20},
    "grille": {"s0": 3.70, "s1": 3.98, "u_edge": 0.93, "rows": 8, "cols": 10},
    "handle": {"s": 2.52, "z": 0.83},
    "mirror": {"s": 1.70, "z": 0.90, "side": -1},
}

INTERIOR = {"seat_x": 0.31, "seat_s": 2.35, "floor_z": 0.29, "dash_s": 1.70, "dash_z": 0.80, "wheel_x": -0.36}

PAINT = (0.70, 0.05, 0.06)      # guards red

MATERIALS = {
    "paint": {"color": PAINT, "metallic": 0.0, "roughness": 0.22},
    "glass": {"color": (0.05, 0.06, 0.08), "metallic": 0.2, "roughness": 0.05},
    # the generator's trim material; on this car strips, sills, handles and mirror are satin black
    "chrome": {"color": (0.05, 0.05, 0.055), "metallic": 0.1, "roughness": 0.5},
    "lamp_ring": {"color": (0.84, 0.84, 0.86), "metallic": 1.0, "roughness": 0.15},
    "lamp": {"color": (0.95, 0.95, 0.90), "emissive": (1.0, 0.96, 0.85), "emissive_strength": 1.2,
             "roughness": 0.1},
    "indicator": {"color": (1.0, 0.55, 0.10), "emissive": (1.0, 0.45, 0.05), "emissive_strength": 0.5},
    "tail": {"color": (0.70, 0.04, 0.03), "emissive": (0.8, 0.02, 0.02), "emissive_strength": 0.6,
             "roughness": 0.2},
    "tail_band": {"color": (0.30, 0.03, 0.03), "metallic": 0.1, "roughness": 0.15},
    "grille": {"color": (0.06, 0.06, 0.065), "metallic": 0.3, "roughness": 0.6},
    "interior": {"color": (0.12, 0.10, 0.09), "roughness": 0.8},
    "tyre": {"color": (0.05, 0.05, 0.05), "roughness": 0.9},
    "rim": {"color": (0.80, 0.80, 0.82), "metallic": 1.0, "roughness": 0.25},
}


def _block(text, name, new):
    """Replace the generated `name = ... | group("car")` statement with new text."""
    start = text.index(f"\n{name} = ") + 1
    end = text.index('| group("car")', start) + len('| group("car")')
    return text[:start] + new + text[end:]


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


def customize(text, car, gen):
    spec = car.spec
    out = []

    # headlamp rings stay bright metal while the rest of the trim is black
    start = text.index("\nlights_front = ") + 1
    end = text.index('| group("car")', start)
    block = text[start:end]
    text = text[:start] + block.replace(gen.mat(spec, "chrome"), gen.mat(spec, "lamp_ring")) + text[end:]

    # rear: tail lamps at the corners with a red reflector band across the tail between them
    tl = spec.LIGHTS["tail"]
    band = _plan_band(car, tl["centre_s"], tl["z0"], tl["z1"], 82, 0.006, 4, 48)
    out.append(gen.sheet("_tail_band", band, 0.008))
    lamp_grid = _plan_band(car, tl["centre_s"], tl["z0"] - 0.005, tl["z1"] + 0.005, 82, 0.013, 4, 48)
    lamps = []
    for side, nm in ((1, "_tail_r"), (-1, "_tail_l")):
        cols = [j for j in range(len(lamp_grid[0])) if side * lamp_grid[0][j][0] > 0.40]
        out.append(gen.sheet(nm, [[row[j] for j in cols] for row in lamp_grid], 0.010))
        lamps.append(nm)
    text = _block(text, "lights_rear",
                  f"lights_rear = _tail_band | {gen.mat(spec, 'tail_band')}\n"
                  + "".join(f"  | add({nm} | {gen.mat(spec, 'tail')})\n" for nm in lamps)
                  + '  | group("car")')

    # new sheets go before the parts that use them
    i = text.index("\nlights_front = ") + 1
    return text[:i] + "\n".join(out) + "\n" + text[i:]


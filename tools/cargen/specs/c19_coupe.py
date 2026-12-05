"""Halden 19 Coupe: current-generation rear-engined fastback coupe (2019 on).

Proportions follow the modern descendant of the classic small rear-engined fastback: the same
silhouette, wider and lower, with broad rear hips, upright oval headlamps in raised front wings, a
low bonnet, a roof that slopes into the engine lid, a slim full-width tail light bar under a stowed
spoiler, and big wheels. Body-coloured bumpers carry black intakes and a black diffuser.
Dimensions: length 4.52 m, width 1.85 m, height 1.30 m, wheelbase 2.45 m, track 1.59 / 1.56 m,
20/21-inch wheels (one wheel size, radius 0.35 m, is used front and rear).

All tables are [(s, value), ...] with s in metres from the nose. Heights are above the ground,
widths are half-widths from the centreline.
"""
import math

ID = "c19_coupe"
NAME = "Halden 19 Coupe"
LENGTH = 4.52

PROFILE = {
    # centreline top: nose, low bonnet, windscreen, roof, fastback, engine lid, tail
    "top": [(0.0, 0.50), (0.06, 0.58), (0.20, 0.625), (0.60, 0.675), (1.00, 0.735), (1.40, 0.795),
            (1.52, 0.82), (1.80, 1.03), (2.05, 1.205), (2.25, 1.275), (2.45, 1.30), (2.70, 1.29),
            (2.95, 1.255), (3.20, 1.195), (3.45, 1.12), (3.70, 1.05), (3.95, 0.995), (4.20, 0.96),
            (4.38, 0.94), (4.46, 0.90), (4.50, 0.80), (4.52, 0.70)],
    "bottom": [(0.0, 0.26), (0.12, 0.19), (0.40, 0.14), (0.90, 0.13), (1.30, 0.12), (3.30, 0.12),
               (3.80, 0.16), (4.25, 0.22), (4.52, 0.32)],
    # rise of the lower body corner above the bottom line
    "sill": [(0.0, 0.06), (4.52, 0.06)],
    "half_width": [(0.0, 0.66), (0.22, 0.82), (0.55, 0.885), (0.95, 0.895), (1.40, 0.885), (1.95, 0.865),
                   (2.55, 0.875), (3.00, 0.91), (3.40, 0.925), (3.85, 0.915), (4.25, 0.875), (4.52, 0.80)],
    "widest_z": [(0.0, 0.42), (0.50, 0.50), (2.00, 0.52), (3.40, 0.62), (4.52, 0.56)],
    # beltline (shoulder) height and its half-width as a fraction of the widest half-width
    "belt": [(0.0, 0.52), (0.25, 0.66), (0.90, 0.735), (1.50, 0.84), (2.00, 0.885), (2.60, 0.905),
             (3.10, 0.90), (3.60, 0.875), (4.10, 0.85), (4.40, 0.80), (4.52, 0.70)],
    "shoulder": [(0.0, 0.965), (4.52, 0.965)],
    # crown: front wing crest, then A-pillar and roof edge, then the wide rear hip
    "crown_x": [(0.0, 0.56), (0.20, 0.68), (0.90, 0.71), (1.45, 0.72), (1.55, 0.72), (2.15, 0.58),
                (2.75, 0.57), (3.10, 0.65), (3.45, 0.78), (3.95, 0.78), (4.52, 0.66)],
    "crown_z": [(0.0, 0.58), (0.12, 0.73), (0.35, 0.775), (0.90, 0.795), (1.45, 0.86), (2.15, 1.245),
                (2.70, 1.245), (3.05, 1.08), (3.35, 0.96), (3.80, 0.925), (4.30, 0.905), (4.52, 0.72)],
    # inner point: bonnet edge between the wings, roof, engine lid; height relative to the top line
    "inner_x": [(0.0, 0.32), (0.40, 0.44), (1.45, 0.46), (2.15, 0.33), (2.75, 0.33), (3.40, 0.42),
                (4.52, 0.36)],
    "inner_dz": [(0.0, 0.0), (0.30, 0.015), (1.40, 0.01), (1.55, 0.0), (2.15, -0.015), (2.75, -0.015),
                 (3.40, -0.03), (4.52, -0.02)],
}

# Rounding of the nose and tail in plan and side view.
ENDS = {"nose": 0.20, "tail": 0.12, "min_x": 0.62, "min_z": 0.62}

BODY = {
    "points": 104,      # per section (Forma loft segs, max 128)
    "sections": 136,
    "arch": {"radius": 0.385, "length": 0.62, "inset": 0.093, "lift": 0.013, "segs": 40},
}

WHEELS = {
    "front_s": 1.00, "rear_s": 3.45,
    "front_track": 1.59, "rear_track": 1.56,
    "radius": 0.35, "rim_radius": 0.255, "width": 0.265, "rim_segs": 48, "tyre_profile": 20, "tyre_segs": 48,
}

GLASS = {
    "offset": 0.012, "thickness": 0.006,
    "windscreen": {"u_edge": 0.735, "base_centre": 1.56, "base_edge": 1.62, "top_centre": 2.16,
                   "top_edge": 2.22, "rows": 10, "cols": 18},
    "side": {"s0": 1.68, "s1": 3.22, "u_lo": 0.583, "u_hi": 0.705, "taper_s": 2.80, "rows": 24, "cols": 6},
    "rear": {"s0": 2.90, "s1": 3.80, "u_edge": 0.84, "rows": 10, "cols": 14},
}

LIGHTS = {
    # upright oval lamp in the wing crest; lens radius is the width, "oval" stretches it upward
    "head": {"x": 0.63, "z": 0.665, "ring_r": 0.115, "lens_r": 0.101, "oval": 1.28, "depth": 0.16,
             "proud": 0.016, "seat": 0.85, "tilt": 44},
    # slim light strips above the outer front intakes
    "indicator": {"x": 0.60, "z": 0.45, "size": (0.20, 0.03, 0.022)},
    # full-width tail light bar with a black band beneath it, wrapping round the tail corners
    # (x and size only feed the generator's default tail lamps, which customize() replaces)
    "tail": {"z": 0.835, "height": 0.024, "band": 0.055, "centre_s": 3.95, "sweep": 82, "cols": 48,
             "x": 0.6, "size": (0.2, 0.05, 0.03)},
}

BUMPERS = {
    # black lower intake band and rear diffuser; the bumpers themselves are part of the painted body
    "front": {"z": 0.31, "height": 0.11, "centre_s": 0.70, "sweep": 70, "gap": 0.004, "bulge": 0.006,
              "rows": 5, "cols": 36, "thickness": 0.02},
    "rear": {"z": 0.28, "height": 0.12, "centre_s": 3.95, "sweep": 66, "gap": 0.004, "bulge": 0.006,
             "rows": 5, "cols": 36, "thickness": 0.02},
}

TRIM = {
    "sill": {"s0": 1.45, "s1": 3.00, "u0": 0.30, "u1": 0.325, "rows": 20},
    # engine-lid grille behind the rear window, then the stowed spoiler panel
    "grille": {"s0": 3.86, "s1": 4.13, "u_edge": 0.93, "rows": 8, "cols": 12, "slats": 14},
    "spoiler": {"s0": 4.16, "s1": 4.38, "u_edge": 0.90, "rows": 6, "cols": 14},
    "handle": {"s": 2.68, "z": 0.83},
    "mirror": {"s": 1.78, "z": 0.90, "side": -1},
}

INTERIOR = {"seat_x": 0.36, "seat_s": 2.45, "floor_z": 0.22, "dash_s": 1.78, "dash_z": 0.76, "wheel_x": -0.38}

PAINT = (0.12, 0.30, 0.72)      # gentian blue metallic

MATERIALS = {
    "paint": {"color": PAINT, "metallic": 0.6, "roughness": 0.22},
    "glass": {"color": (0.05, 0.06, 0.08), "metallic": 0.2, "roughness": 0.05},
    # the generator's trim material; on this car sills, handles and mirrors are satin black
    "chrome": {"color": (0.06, 0.06, 0.07), "metallic": 0.3, "roughness": 0.45},
    "lamp": {"color": (0.55, 0.58, 0.62), "metallic": 0.7, "roughness": 0.08},
    "lamp_ring": {"color": (0.62, 0.64, 0.67), "metallic": 1.0, "roughness": 0.2},
    "drl": {"color": (0.95, 0.97, 1.0), "emissive": (0.95, 0.97, 1.0), "emissive_strength": 2.5},
    "lamp_housing": {"color": (0.04, 0.04, 0.05), "metallic": 0.4, "roughness": 0.3},
    "indicator": {"color": (0.95, 0.95, 0.92), "emissive": (1.0, 0.95, 0.85), "emissive_strength": 0.8},
    "tail": {"color": (0.75, 0.03, 0.03), "emissive": (0.9, 0.02, 0.02), "emissive_strength": 1.2,
             "roughness": 0.2},
    "grille": {"color": (0.05, 0.05, 0.06), "metallic": 0.3, "roughness": 0.6},
    "bumper": {"color": (0.04, 0.04, 0.045), "roughness": 0.55},
    "exhaust": {"color": (0.70, 0.70, 0.72), "metallic": 1.0, "roughness": 0.25},
    "interior": {"color": (0.10, 0.09, 0.09), "roughness": 0.8},
    "tyre": {"color": (0.05, 0.05, 0.05), "roughness": 0.9},
    "rim": {"color": (0.78, 0.79, 0.81), "metallic": 1.0, "roughness": 0.25},
    "rim_dark": {"color": (0.10, 0.10, 0.11), "metallic": 0.5, "roughness": 0.5},
}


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


def _chain(name, pieces, tail='\n  | group("car")'):
    return f"{name} = " + pieces[0] + "".join(f"\n  | add({p})" for p in pieces[1:]) + tail


def _surface_sheet(car, gen, name, cfg, off, t):
    """Sheet over the top of the tail between stations s0 and s1, like the engine-lid grille."""
    grid = []
    for i in range(cfg["rows"]):
        s = gen.lerp(cfg["s0"], cfg["s1"], i / (cfg["rows"] - 1))
        row = []
        for j in range(cfg["cols"]):
            c = -1 + 2 * j / (cfg["cols"] - 1)
            row.append(car.surface(s, 1 - abs(c) * (1 - cfg["u_edge"]), 1 if c >= 0 else -1, off))
        grid.append(row)
    return gen.sheet(name, grid, t)


def _tail_band(car, gen, name, z, height, cfg, off, t):
    """Sheet that follows the tail outline in plan at heights z +- height/2."""
    grid = []
    for i in range(3):
        zz = z - height / 2 + height * i / 2
        row = []
        for j in range(cfg["cols"]):
            phi = math.radians(-cfg["sweep"] + 2 * cfg["sweep"] * j / (cfg["cols"] - 1))
            s, x = car.plan_boundary(zz, cfg["centre_s"], phi)
            row.append(car.world(s + math.cos(phi) * off, x + math.sin(phi) * off, zz))
        grid.append(row)
    return gen.sheet(name, grid, t)


def customize(text, car, gen):
    spec = car.spec
    fmt, mat = gen.fmt, gen.mat
    L = car.L

    def axle_y(s):
        return L / 2 - s

    stmts = _statements(text)
    extra = []          # helper sheets, inserted before the parts that use them

    # stowed spoiler: a thin painted panel over the tail deck, part of the body shell
    extra.append(_surface_sheet(car, gen, "_spoiler", TRIM["spoiler"], 0.010, 0.012))
    for i, st in enumerate(stmts):
        if st.startswith("body = "):
            stmts[i] = st.replace("\n  | smooth(angle=40)", "\n  | add(_spoiler)\n  | smooth(angle=40)", 1)

    # front: upright oval lamps with a four-point light pattern, slim strips above the intakes
    hl = LIGHTS["head"]
    pieces = []
    d = hl["depth"]
    for side in (1, -1):
        x = side * hl["x"]
        # front face between the mean and the most forward body point over the lamp's oval
        disc = [(x + hl["ring_r"] * math.cos(a), hl["z"] + hl["oval"] * hl["ring_r"] * math.sin(a))
                for a in (2 * math.pi * k / 12 for k in range(12))] + [(x, hl["z"])]
        ys = [axle_y(car.surface_s(px, pz)) for px, pz in disc]
        y = gen.lerp(sum(ys) / len(ys), max(ys), hl["seat"]) + hl["proud"] - d / 2
        place = (f"scale(1, 1, {fmt(hl['oval'])}) | rot({fmt(hl['tilt'])}, 0, 0) "
                 f"| move({fmt(x)}, {fmt(y)}, {fmt(hl['z'])})")
        pieces.append(f"pipe({fmt(hl['ring_r'])}, {fmt(hl['lens_r'] + 0.002)}, {fmt(d)}) | rot(-90, 0, 0) "
                      f"| {place} | {mat(spec, 'lamp_ring')}")
        pieces.append(f"cyl({fmt(hl['lens_r'])}, {fmt(d - 0.012)}, segs=32, axis=y) | move(0, -0.006, 0) "
                      f"| {place} | {mat(spec, 'lamp')}")
        for dx, dz in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
            pieces.append(f"box(0.040, 0.008, 0.020) | bevel(all, 0.003) "
                          f"| move({fmt(dx * 0.036)}, {fmt(d / 2 - 0.004)}, {fmt(dz * 0.036)}) "
                          f"| {place} | {mat(spec, 'drl')}")
    ind = LIGHTS["indicator"]
    for side in (1, -1):
        x = side * ind["x"]
        y = axle_y(car.surface_s(x, ind["z"])) + 0.006 - ind["size"][1] / 2
        pieces.append(f"box({', '.join(fmt(v) for v in ind['size'])}) | bevel(all, 0.006) "
                      f"| rot(0, 0, {fmt(side * -14)}) | move({fmt(x)}, {fmt(y)}, {fmt(ind['z'])}) "
                      f"| {mat(spec, 'indicator')}")
    _replace(stmts, "lights_front", _chain("lights_front", pieces))

    # rear: one slim light bar across the whole tail, a black band under it
    tl = LIGHTS["tail"]
    extra.append(_tail_band(car, gen, "_light_bar", tl["z"], tl["height"], tl, 0.006, 0.010))
    extra.append(_tail_band(car, gen, "_tail_band", tl["z"] - tl["height"] / 2 - tl["band"] / 2 - 0.004,
                            tl["band"], tl, 0.004, 0.008))
    _replace(stmts, "lights_rear", _chain("lights_rear", [f"_light_bar | {mat(spec, 'tail')}",
                                                         f"_tail_band | {mat(spec, 'lamp_housing')}"]))

    # bumpers: black intake band and diffuser; twin oval exhausts in the diffuser
    _replace(stmts, "bumper_front", f"bumper_front = _bumper_front | {mat(spec, 'bumper')} | smooth(angle=60) "
                                    f'| group("car")')
    b = BUMPERS["rear"]
    pieces = [f"_bumper_rear | {mat(spec, 'bumper')} | smooth(angle=60)"]
    for side in (1, -1):
        x = side * 0.36
        y = axle_y(car.surface_s(x, b["z"], from_tail=True)) - 0.02
        pieces.append(f"pipe(0.055, 0.042, 0.10, segs=24) | rot(-90, 0, 0) | scale(1.25, 1, 1) "
                      f"| move({fmt(x)}, {fmt(y)}, {fmt(b['z'])}) | {mat(spec, 'exhaust')}")
    _replace(stmts, "bumper_rear", _chain("bumper_rear", pieces))

    # trim: sills, engine-lid grille with slats, flush door handles, two modern mirrors
    T = TRIM
    pieces = [f"_sill_r | {mat(spec, 'chrome')}", f"_sill_l | {mat(spec, 'chrome')}",
              f"_grille | {mat(spec, 'grille')}"]
    gr = T["grille"]
    for k in range(gr["slats"]):
        c = -1 + 2 * (k + 0.5) / gr["slats"]
        u, side = 1 - abs(c) * (1 - gr["u_edge"]), 1 if c >= 0 else -1
        p0, p1 = car.surface(gr["s0"] + 0.02, u, side, 0.012), car.surface(gr["s1"] - 0.02, u, side, 0.012)
        pitch = math.degrees(math.atan2(p0[2] - p1[2], p0[1] - p1[1]))
        mid = [(a + b) / 2 for a, b in zip(p0, p1)]
        pieces.append(f"box(0.010, {fmt(math.dist(p0, p1))}, 0.014) | rot({fmt(pitch)}, 0, 0) "
                      f"| move({fmt(mid[0])}, {fmt(mid[1])}, {fmt(mid[2])}) | {mat(spec, 'chrome')}")
    dh = T["handle"]
    for side in (1, -1):
        x = side * (car.surface_x(dh["s"], dh["z"]) + 0.003)
        pieces.append(f"box(0.008, 0.17, 0.020) | bevel(all, 0.003) "
                      f"| move({fmt(x)}, {fmt(axle_y(dh['s']))}, {fmt(dh['z'])}) | {mat(spec, 'chrome')}")
    mr = T["mirror"]
    for side in (1, -1):
        xs = car.surface_x(mr["s"], mr["z"])
        pieces.append(f"box(0.09, 0.05, 0.025) | bevel(all, 0.008) "
                      f"| move({fmt(side * (xs + 0.035))}, {fmt(axle_y(mr['s']))}, {fmt(mr['z'])}) "
                      f"| {mat(spec, 'chrome')}")
        pieces.append(f"box(0.11, 0.17, 0.09) | bevel(all, 0.03) "
                      f"| move({fmt(side * (xs + 0.115))}, {fmt(axle_y(mr['s'] + 0.03))}, {fmt(mr['z'] + 0.04)}) "
                      f"| {mat(spec, 'chrome')}")
    _replace(stmts, "trim", _chain("trim", pieces))

    # wheels: keep the generated tyre, replace the plain rim with a ten-spoke one
    W = WHEELS
    rr, hw = W["rim_radius"], W["width"] / 2
    wheel = next(st for st in stmts if st.startswith("_wheel = "))
    tyre = wheel.split("\n  | add(")[0]
    parts = [tyre.removeprefix("_wheel = "),
             f"cyl({fmt(rr - 0.002)}, {fmt(W['width'] - 0.06)}, segs={W['rim_segs']}, axis=x) "
             f"| move({fmt(-0.015)}, 0, 0) | {mat(spec, 'rim_dark')}",
             f"pipe({fmt(rr)}, {fmt(rr - 0.02)}, 0.02, segs={W['rim_segs']}) | rot(0, 90, 0) "
             f"| move({fmt(hw - 0.025)}, 0, 0) | {mat(spec, 'rim')}",
             f"cyl(0.072, 0.03, segs=20, axis=x) | move({fmt(hw - 0.03)}, 0, 0) | {mat(spec, 'rim')}"]
    span = rr - 0.021 - 0.076
    for k in range(10):
        parts.append(f"box(0.025, 0.024, {fmt(span)}) | move({fmt(hw - 0.0275)}, 0, {fmt(0.076 + span / 2)}) "
                     f"| rot({fmt(36 * k)}, 0, 0) | {mat(spec, 'rim')}")
    _replace(stmts, "_wheel", "_wheel = " + parts[0] + "".join(f"\n  | add({p})" for p in parts[1:]))

    # helper sheets go right after the body loft so every later part can use them
    i = next(i for i, st in enumerate(stmts) if st.startswith("_shell = "))
    stmts[i + 1:i + 1] = extra
    return "\n".join(stmts) + "\n"

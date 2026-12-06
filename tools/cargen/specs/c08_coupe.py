"""Halden 08 Coupe: late-2000s rear-engined fastback coupe (2008-2011).

Proportions follow the late-2000s generation of the classic small rear-engined fastback: the same
long, low water-cooled body as its predecessor, now wider with clearly muscular rear hips, upright
oval headlamps set into the wing fronts (indicators moved down into the bumper, with slim light
strips in the outer intakes), broader tail lamps wrapping the rear corners, four tailpipes in a
black valance, and 19-inch twin-spoke wheels on wider tyres.
Dimensions: length 4.435 m, width 1.808 m, height 1.30 m, wheelbase 2.35 m, track 1.486 / 1.534 m,
19-inch wheels (radius 0.335 m front and rear).

All tables are [(s, value), ...] with s in metres from the nose. Heights are above the ground,
widths are half-widths from the centreline.
"""
import math

ID = "c08_coupe"
NAME = "Halden 08 Coupe"
LENGTH = 4.435

PROFILE = {
    # centreline top: nose, bonnet, windscreen, roof, fastback, engine lid with spoiler, tail
    "top": [(0.0, 0.50), (0.06, 0.58), (0.19, 0.625), (0.57, 0.675), (0.95, 0.735), (1.33, 0.795),
            (1.45, 0.82), (1.72, 1.03), (1.96, 1.205), (2.15, 1.275), (2.34, 1.30), (2.58, 1.29),
            (2.82, 1.255), (3.06, 1.195), (3.30, 1.12), (3.57, 1.05), (3.83, 0.995), (4.10, 0.96),
            (4.29, 0.94), (4.37, 0.90), (4.41, 0.80), (4.435, 0.70)],
    "bottom": [(0.0, 0.26), (0.11, 0.19), (0.38, 0.14), (0.85, 0.13), (1.24, 0.12), (3.16, 0.12),
               (3.67, 0.16), (4.15, 0.22), (4.435, 0.32)],
    # rise of the lower body corner above the bottom line
    "sill": [(0.0, 0.06), (4.435, 0.06)],
    "half_width": [(0.0, 0.645), (0.21, 0.80), (0.52, 0.865), (0.90, 0.874), (1.33, 0.865), (1.86, 0.845),
                   (2.44, 0.857), (2.87, 0.893), (3.25, 0.904), (3.72, 0.896), (4.15, 0.857), (4.435, 0.782)],
    "widest_z": [(0.0, 0.42), (0.47, 0.50), (1.91, 0.52), (3.25, 0.62), (4.435, 0.56)],
    # beltline (shoulder) height and its half-width as a fraction of the widest half-width
    "belt": [(0.0, 0.52), (0.24, 0.66), (0.85, 0.735), (1.43, 0.84), (1.91, 0.885), (2.48, 0.905),
             (2.96, 0.90), (3.46, 0.875), (3.99, 0.85), (4.31, 0.80), (4.435, 0.70)],
    "shoulder": [(0.0, 0.965), (4.435, 0.965)],
    # crown: front wing crest, then A-pillar and roof edge, then the broad rear hip
    "crown_x": [(0.0, 0.547), (0.19, 0.664), (0.85, 0.694), (1.38, 0.703), (1.48, 0.703), (2.05, 0.567),
                (2.63, 0.557), (2.96, 0.64), (3.30, 0.768), (3.83, 0.768), (4.435, 0.645)],
    "crown_z": [(0.0, 0.58), (0.11, 0.73), (0.33, 0.775), (0.85, 0.795), (1.38, 0.86), (2.05, 1.245),
                (2.58, 1.245), (2.92, 1.08), (3.20, 0.96), (3.67, 0.925), (4.20, 0.905), (4.435, 0.72)],
    # inner point: bonnet edge between the wings, roof, engine lid; height relative to the top line
    "inner_x": [(0.0, 0.313), (0.38, 0.43), (1.38, 0.449), (2.05, 0.322), (2.63, 0.322), (3.25, 0.41),
                (4.435, 0.352)],
    "inner_dz": [(0.0, 0.0), (0.28, 0.015), (1.33, 0.01), (1.48, 0.0), (2.05, -0.015), (2.63, -0.015),
                 (3.25, -0.03), (4.435, -0.02)],
}

# Rounding of the nose and tail in plan and side view.
ENDS = {"nose": 0.20, "tail": 0.12, "min_x": 0.62, "min_z": 0.62}

BODY = {
    "points": 104,      # per section (Forma loft segs, max 128)
    "sections": 136,
    "arch": {"radius": 0.368, "length": 0.60, "inset": 0.085, "lift": 0.016, "segs": 40},
}

WHEELS = {
    "front_s": 0.95, "rear_s": 3.30,
    "front_track": 1.486, "rear_track": 1.534,
    "radius": 0.335, "rim_radius": 0.245, "width": 0.265, "rim_segs": 48, "tyre_profile": 20, "tyre_segs": 48,
}

GLASS = {
    "offset": 0.012, "thickness": 0.006,
    "windscreen": {"u_edge": 0.735, "base_centre": 1.49, "base_edge": 1.55, "top_centre": 2.06,
                   "top_edge": 2.12, "rows": 10, "cols": 18},
    "side": {"s0": 1.60, "s1": 3.08, "u_lo": 0.583, "u_hi": 0.705, "taper_s": 2.65, "rows": 24, "cols": 6},
    "rear": {"s0": 2.78, "s1": 3.66, "u_edge": 0.84, "rows": 10, "cols": 14},
}

LIGHTS = {
    # upright oval lamp seated flush in the wing front
    "head": {"x": 0.60, "z": 0.665, "ring_r": 0.105, "lens_r": 0.093, "oval": 1.32, "depth": 0.05,
             "proud": 0.032, "seat": 0.85, "tilt": -8},
    # slim light strips in the outer bumper intakes
    "indicator": {"x": 0.60, "z": 0.40, "size": (0.19, 0.03, 0.024)},
    # broad tail lamps wrapping round each rear corner (x and size feed only the generator's default
    # tail lamps, which customize() replaces)
    "tail": {"z": 0.815, "height": 0.095, "centre_s": 3.85, "phi": (26, 86), "cols": 20,
             "x": 0.6, "size": (0.2, 0.05, 0.03)},
}

BUMPERS = {
    # black lower intake band and rear valance; the bumpers themselves are part of the painted body
    "front": {"z": 0.31, "height": 0.11, "centre_s": 0.70, "sweep": 70, "gap": 0.004, "bulge": 0.006,
              "rows": 5, "cols": 36, "thickness": 0.02},
    "rear": {"z": 0.29, "height": 0.12, "centre_s": 3.85, "sweep": 66, "gap": 0.004, "bulge": 0.006,
             "rows": 5, "cols": 36, "thickness": 0.02},
}

TRIM = {
    "sill": {"s0": 1.40, "s1": 2.90, "u0": 0.30, "u1": 0.325, "rows": 20},
    # engine-lid grille behind the rear window, then the retracted spoiler panel
    "grille": {"s0": 3.72, "s1": 4.00, "u_edge": 0.93, "rows": 8, "cols": 12, "slats": 14},
    "spoiler": {"s0": 4.01, "s1": 4.24, "u_edge": 0.90, "rows": 6, "cols": 14},
    "handle": {"s": 2.56, "z": 0.84},
    "mirror": {"s": 1.70, "z": 0.91, "side": -1},
}

INTERIOR = {"seat_x": 0.36, "seat_s": 2.35, "floor_z": 0.22, "dash_s": 1.70, "dash_z": 0.77, "wheel_x": -0.38}

PAINT = (0.40, 0.42, 0.45)      # dark grey metallic

MATERIALS = {
    "paint": {"color": PAINT, "metallic": 0.6, "roughness": 0.22},
    "glass": {"color": (0.05, 0.06, 0.08), "metallic": 0.2, "roughness": 0.05},
    # the generator's trim material; on this car sills, handles and mirrors are satin black
    "chrome": {"color": (0.07, 0.07, 0.08), "metallic": 0.3, "roughness": 0.45},
    "lamp": {"color": (0.80, 0.82, 0.85), "emissive": (1.0, 0.97, 0.9), "emissive_strength": 0.6,
             "metallic": 0.5, "roughness": 0.08},
    "lamp_ring": {"color": (0.55, 0.57, 0.60), "metallic": 1.0, "roughness": 0.2},
    "indicator": {"color": (0.95, 0.95, 0.92), "emissive": (1.0, 0.96, 0.88), "emissive_strength": 0.9},
    "tail": {"color": (0.72, 0.04, 0.04), "emissive": (0.85, 0.02, 0.02), "emissive_strength": 1.0,
             "roughness": 0.2},
    "grille": {"color": (0.05, 0.05, 0.06), "metallic": 0.3, "roughness": 0.6},
    "bumper": {"color": (0.05, 0.05, 0.055), "roughness": 0.55},
    "exhaust": {"color": (0.70, 0.70, 0.72), "metallic": 1.0, "roughness": 0.25},
    "interior": {"color": (0.12, 0.11, 0.10), "roughness": 0.8},
    "tyre": {"color": (0.05, 0.05, 0.05), "roughness": 0.9},
    "rim": {"color": (0.78, 0.79, 0.81), "metallic": 1.0, "roughness": 0.25},
    "rim_dark": {"color": (0.30, 0.31, 0.33), "metallic": 0.6, "roughness": 0.4},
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


def _corner_band(car, gen, name, z, height, centre_s, phi0, phi1, cols, off, t):
    """Sheet that follows the tail outline in plan between plan angles phi0 and phi1 (degrees, 0 is
    straight back, + toward the right side), at heights z +- height/2."""
    grid = []
    for i in range(3):
        zz = z - height / 2 + height * i / 2
        row = []
        for j in range(cols):
            phi = math.radians(phi0 + (phi1 - phi0) * j / (cols - 1))
            s, x = car.plan_boundary(zz, centre_s, phi)
            row.append(car.world(s + math.cos(phi) * off, x + math.sin(phi) * off, zz))
        grid.append(row)
    return gen.sheet(name, grid, t)


def _spoked_wheel(stmts, gen, mat, spokes, twin):
    """Keep the generated tyre and replace the plain rim with a spoked one (twin: paired spokes)."""
    fmt = gen.fmt
    W = WHEELS
    rr, hw = W["rim_radius"], W["width"] / 2
    wheel = next(st for st in stmts if st.startswith("_wheel = "))
    tyre = wheel.split("\n  | add(")[0]
    parts = [tyre.removeprefix("_wheel = "),
             f"cyl({fmt(rr - 0.002)}, {fmt(W['width'] - 0.06)}, segs={W['rim_segs']}, axis=x) "
             f"| move({fmt(-0.015)}, 0, 0) | {mat('rim_dark')}",
             f"pipe({fmt(rr)}, {fmt(rr - 0.02)}, 0.02, segs={W['rim_segs']}) | rot(0, 90, 0) "
             f"| move({fmt(hw - 0.025)}, 0, 0) | {mat('rim')}",
             f"cyl(0.068, 0.03, segs=20, axis=x) | move({fmt(hw - 0.03)}, 0, 0) | {mat('rim')}"]
    span = rr - 0.021 - 0.072
    for k in range(spokes):
        for d in ((-7, 7) if twin else (0,)):
            parts.append(f"box(0.025, {fmt(0.022 if twin else 0.042)}, {fmt(span)}) "
                         f"| move({fmt(hw - 0.0275)}, 0, {fmt(0.072 + span / 2)}) "
                         f"| rot({fmt(360 / spokes * k + d)}, 0, 0) | {mat('rim')}")
    _replace(stmts, "_wheel", "_wheel = " + parts[0] + "".join(f"\n  | add({p})" for p in parts[1:]))


def customize(text, car, gen):
    spec = car.spec
    fmt = gen.fmt
    L = car.L

    def mat(key):
        return gen.mat(spec, key)

    def axle_y(s):
        return L / 2 - s

    stmts = _statements(text)
    extra = []          # helper sheets, inserted before the parts that use them

    # retracted spoiler: a thin painted panel over the tail deck, part of the body shell
    extra.append(_surface_sheet(car, gen, "_spoiler", TRIM["spoiler"], 0.010, 0.012))
    for i, st in enumerate(stmts):
        if st.startswith("body = "):
            stmts[i] = st.replace("\n  | smooth(angle=40)", "\n  | add(_spoiler)\n  | smooth(angle=40)", 1)

    # front: upright oval lamps seated in the wing fronts, slim light strips in the outer intakes
    hl = LIGHTS["head"]
    pieces = []
    d = hl["depth"]

    def lens_seat(x, z, depth, face):
        """Centre and tilt (degrees) of a thin lens disc lying flush on the wing at (x, z): the
        lens axis follows the local surface normal in side view, and the disc is sunk along it so
        its face sits `face` metres proud of the surface."""
        y0 = axle_y(car.surface_s(x, z))
        ya, yb = axle_y(car.surface_s(x, z + 0.015)), axle_y(car.surface_s(x, z - 0.015))
        ty, tz = ya - yb, 0.03
        ny, nz = tz, -ty
        if ny < 0:
            ny, nz = -ny, -nz
        ln = math.hypot(ny, nz)
        ny, nz = ny / ln, nz / ln
        sink = depth / 2 - face
        return y0 - sink * ny, z - sink * nz, math.degrees(math.atan2(nz, ny)) + hl["tilt"]

    for side in (1, -1):
        x = side * hl["x"]
        # the lens follows the wing surface, stood up a little ("tilt") so it reads as upright
        y, z, tilt = lens_seat(x, hl["z"], d, hl["proud"])
        place = (f"scale(1, 1, {fmt(hl['oval'])}) | rot({fmt(tilt)}, 0, 0) "
                 f"| move({fmt(x)}, {fmt(y)}, {fmt(z)})")
        pieces.append(f"pipe({fmt(hl['ring_r'])}, {fmt(hl['lens_r'] + 0.002)}, {fmt(d)}) | rot(-90, 0, 0) "
                      f"| {place} | {mat('lamp_ring')}")
        pieces.append(f"cyl({fmt(hl['lens_r'])}, {fmt(d - 0.006)}, segs=32, axis=y) | move(0, -0.003, 0) "
                      f"| {place} | {mat('lamp')}")
    ind = LIGHTS["indicator"]
    for side in (1, -1):
        x = side * ind["x"]
        y = axle_y(car.surface_s(x, ind["z"])) + 0.006 - ind["size"][1] / 2
        pieces.append(f"box({', '.join(fmt(v) for v in ind['size'])}) | bevel(all, 0.006) "
                      f"| rot(0, 0, {fmt(side * -14)}) | move({fmt(x)}, {fmt(y)}, {fmt(ind['z'])}) "
                      f"| {mat('indicator')}")
    _replace(stmts, "lights_front", _chain("lights_front", pieces))

    # rear: one broad lamp wrapping round each tail corner
    tl = LIGHTS["tail"]
    p0, p1 = tl["phi"]
    extra.append(_corner_band(car, gen, "_tail_r", tl["z"], tl["height"], tl["centre_s"], p0, p1, tl["cols"],
                              0.006, 0.010))
    extra.append(_corner_band(car, gen, "_tail_l", tl["z"], tl["height"], tl["centre_s"], -p1, -p0, tl["cols"],
                              0.006, 0.010))
    _replace(stmts, "lights_rear", _chain("lights_rear", [f"_tail_r | {mat('tail')}", f"_tail_l | {mat('tail')}"]))

    # bumpers: black intake band at the front; black valance with four round tailpipes at the back
    _replace(stmts, "bumper_front", f"bumper_front = _bumper_front | {mat('bumper')} | smooth(angle=60) "
                                    f'| group("car")')
    b = BUMPERS["rear"]
    pieces = [f"_bumper_rear | {mat('bumper')} | smooth(angle=60)"]
    for side in (1, -1):
        for off in (0.23, 0.335):
            x = side * off
            y = axle_y(car.surface_s(x, b["z"], from_tail=True)) - 0.02
            pieces.append(f"pipe(0.042, 0.032, 0.10, segs=24) | rot(-90, 0, 0) "
                          f"| move({fmt(x)}, {fmt(y)}, {fmt(b['z'])}) | {mat('exhaust')}")
    _replace(stmts, "bumper_rear", _chain("bumper_rear", pieces))

    # trim: sills, engine-lid grille with slats, door handles, body-coloured style mirrors in black
    T = TRIM
    pieces = [f"_sill_r | {mat('chrome')}", f"_sill_l | {mat('chrome')}", f"_grille | {mat('grille')}"]
    gr = T["grille"]
    for k in range(gr["slats"]):
        c = -1 + 2 * (k + 0.5) / gr["slats"]
        u, side = 1 - abs(c) * (1 - gr["u_edge"]), 1 if c >= 0 else -1
        p0, p1 = car.surface(gr["s0"] + 0.02, u, side, 0.012), car.surface(gr["s1"] - 0.02, u, side, 0.012)
        pitch = math.degrees(math.atan2(p0[2] - p1[2], p0[1] - p1[1]))
        mid = [(a + b) / 2 for a, b in zip(p0, p1)]
        pieces.append(f"box(0.010, {fmt(math.dist(p0, p1))}, 0.014) | rot({fmt(pitch)}, 0, 0) "
                      f"| move({fmt(mid[0])}, {fmt(mid[1])}, {fmt(mid[2])}) | {mat('chrome')}")
    dh = T["handle"]
    for side in (1, -1):
        x = side * (car.surface_x(dh["s"], dh["z"]) + 0.004)
        pieces.append(f"box(0.010, 0.15, 0.024) | bevel(all, 0.004) "
                      f"| move({fmt(x)}, {fmt(axle_y(dh['s']))}, {fmt(dh['z'])}) | {mat('chrome')}")
    mr = T["mirror"]
    for side in (1, -1):
        xs = car.surface_x(mr["s"], mr["z"])
        pieces.append(f"box(0.09, 0.05, 0.025) | bevel(all, 0.008) "
                      f"| move({fmt(side * (xs + 0.035))}, {fmt(axle_y(mr['s']))}, {fmt(mr['z'])}) "
                      f"| {mat('chrome')}")
        pieces.append(f"box(0.11, 0.15, 0.085) | bevel(all, 0.035) "
                      f"| move({fmt(side * (xs + 0.115))}, {fmt(axle_y(mr['s'] + 0.03))}, {fmt(mr['z'] + 0.04)}) "
                      f"| {mat('chrome')}")
    _replace(stmts, "trim", _chain("trim", pieces))

    # wheels: five twin spokes
    _spoked_wheel(stmts, gen, mat, 5, twin=True)

    # helper sheets go right after the body loft so every later part can use them
    i = next(i for i, st in enumerate(stmts) if st.startswith("_shell = "))
    stmts[i + 1:i + 1] = extra
    return "\n".join(stmts) + "\n"

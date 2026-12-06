"""Halden 16 Crossover: compact crossover SUV from the rear-engined sports-car maker (2014 on).

Proportions follow the maker's mid-2010s compact crossover: a tall, heavy five-door body that keeps
the family face, with a long clamshell bonnet between raised wings, swept-back headlamps above big
outer intakes, a coupe-like roofline that slopes into a raked tailgate glass under a black roof
spoiler, slim tail lamps wrapping the rear corners, black lower cladding, four tailpipes, more
ground clearance than the coupes, and 20-inch wheels.
Dimensions: length 4.68 m, width 1.92 m, height 1.62 m, wheelbase 2.81 m, track 1.655 / 1.651 m,
20-inch wheels (radius 0.37 m front and rear), about 0.20 m ground clearance.

All tables are [(s, value), ...] with s in metres from the nose. Heights are above the ground,
widths are half-widths from the centreline. Over the cabin, "belt" is the side-window sill and
"crown" the roof edge; over the bonnet, "crown" is the wing crest.
"""
import math

ID = "c16_crossover"
NAME = "Halden 16 Crossover"
LENGTH = 4.68

PROFILE = {
    # centreline top: nose, clamshell bonnet, windscreen, roof, sloping roof, tailgate glass, tail
    "top": [(0.0, 0.62), (0.05, 0.74), (0.18, 0.85), (0.50, 0.92), (0.90, 0.97), (1.30, 1.02),
            (1.62, 1.06), (1.90, 1.26), (2.15, 1.45), (2.38, 1.575), (2.60, 1.62), (3.00, 1.62),
            (3.40, 1.60), (3.80, 1.535), (4.10, 1.45), (4.32, 1.36), (4.48, 1.26), (4.58, 1.13),
            (4.64, 1.04), (4.68, 0.88)],
    "bottom": [(0.0, 0.42), (0.12, 0.33), (0.45, 0.26), (0.90, 0.22), (1.30, 0.205), (3.40, 0.205),
               (3.90, 0.24), (4.40, 0.33), (4.68, 0.46)],
    # rise of the lower body corner above the bottom line
    "sill": [(0.0, 0.08), (4.68, 0.08)],
    "half_width": [(0.0, 0.74), (0.20, 0.88), (0.50, 0.935), (0.93, 0.952), (1.40, 0.945), (2.00, 0.928),
                   (2.60, 0.932), (3.20, 0.952), (3.74, 0.958), (4.20, 0.94), (4.50, 0.89), (4.68, 0.80)],
    "widest_z": [(0.0, 0.56), (0.50, 0.68), (2.00, 0.70), (3.70, 0.76), (4.68, 0.66)],
    # side-window sill (shoulder) height and its half-width as a fraction of the widest half-width
    "belt": [(0.0, 0.62), (0.25, 0.82), (0.90, 0.93), (1.60, 1.02), (2.20, 1.05), (3.00, 1.07),
             (3.60, 1.08), (4.20, 1.09), (4.50, 1.04), (4.68, 0.76)],
    "shoulder": [(0.0, 0.95), (4.68, 0.95)],
    # crown: wing crest over the bonnet, then the roof edge back to the tailgate, then the tail corner
    "crown_x": [(0.0, 0.60), (0.20, 0.70), (0.90, 0.73), (1.55, 0.74), (1.65, 0.73), (2.30, 0.63),
                (3.30, 0.62), (3.90, 0.61), (4.35, 0.63), (4.50, 0.70), (4.68, 0.66)],
    "crown_z": [(0.0, 0.68), (0.12, 0.86), (0.35, 0.95), (0.90, 1.01), (1.55, 1.08), (2.30, 1.545),
                (3.30, 1.565), (3.80, 1.49), (4.20, 1.39), (4.45, 1.21), (4.58, 1.07), (4.68, 0.82)],
    # inner point: bonnet edge between the wings, roof, tailgate; height relative to the top line
    "inner_x": [(0.0, 0.36), (0.40, 0.48), (1.55, 0.50), (2.30, 0.38), (3.30, 0.38), (4.30, 0.39),
                (4.68, 0.40)],
    "inner_dz": [(0.0, 0.0), (0.30, 0.012), (1.50, 0.01), (1.62, 0.0), (2.30, -0.012), (3.30, -0.012),
                 (4.30, -0.01), (4.68, -0.01)],
}

# Rounding of the nose and tail in plan and side view.
ENDS = {"nose": 0.22, "tail": 0.10, "min_x": 0.66, "min_z": 0.70}

BODY = {
    "points": 104,      # per section (Forma loft segs, max 128)
    "sections": 136,
    "arch": {"radius": 0.405, "length": 0.62, "inset": 0.085, "lift": 0.018, "segs": 40},
}

WHEELS = {
    "front_s": 0.93, "rear_s": 3.74,
    "front_track": 1.655, "rear_track": 1.651,
    "radius": 0.37, "rim_radius": 0.255, "width": 0.27, "rim_segs": 48, "tyre_profile": 20, "tyre_segs": 48,
}

GLASS = {
    "offset": 0.012, "thickness": 0.006,
    "windscreen": {"u_edge": 0.735, "base_centre": 1.68, "base_edge": 1.74, "top_centre": 2.30,
                   "top_edge": 2.36, "rows": 10, "cols": 18},
    "side": {"s0": 1.80, "s1": 4.10, "u_lo": 0.583, "u_hi": 0.705, "taper_s": 3.55, "rows": 24, "cols": 6},
    "rear": {"s0": 3.95, "s1": 4.40, "u_edge": 0.84, "rows": 10, "cols": 14},
}

LIGHTS = {
    # wide headlamp swept back along the wing, seated flush in the surface
    "head": {"x": 0.66, "z": 0.84, "ring_r": 0.115, "lens_r": 0.102, "oval": 1.55, "depth": 0.05,
             "proud": 0.03, "seat": 0.85, "tilt": -6},
    # slim light strips above the big outer intakes
    "indicator": {"x": 0.68, "z": 0.58, "size": (0.20, 0.03, 0.024)},
    # slim tail lamps wrapping round each rear corner under the tailgate glass (x and size feed only
    # the generator's default tail lamps, which customize() replaces)
    "tail": {"z": 1.02, "height": 0.07, "centre_s": 4.20, "phi": (24, 86), "cols": 20,
             "x": 0.6, "size": (0.2, 0.05, 0.03)},
}

BUMPERS = {
    # black lower cladding at the front and a black valance at the back; the bumpers themselves are
    # part of the painted body
    "front": {"z": 0.42, "height": 0.14, "centre_s": 0.78, "sweep": 70, "gap": 0.004, "bulge": 0.006,
              "rows": 5, "cols": 36, "thickness": 0.02},
    "rear": {"z": 0.45, "height": 0.14, "centre_s": 4.20, "sweep": 66, "gap": 0.004, "bulge": 0.006,
             "rows": 5, "cols": 36, "thickness": 0.02},
}

TRIM = {
    # black sill cladding
    "sill": {"s0": 1.18, "s1": 3.45, "u0": 0.29, "u1": 0.34, "rows": 20},
    # the generator's "grille" sheet is used as the black roof spoiler over the tailgate glass
    "grille": {"s0": 4.34, "s1": 4.47, "u_edge": 0.88, "rows": 6, "cols": 14},
    "handle": {"s": 2.72, "z": 1.0},
    "mirror": {"s": 1.92, "z": 1.12, "side": -1},
}

INTERIOR = {"seat_x": 0.38, "seat_s": 2.65, "floor_z": 0.42, "dash_s": 1.95, "dash_z": 1.02, "wheel_x": -0.40}

PAINT = (0.12, 0.42, 0.22)      # green metallic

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

    # front: wide headlamps swept back along the wings, slim light strips above the outer intakes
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
        # the lens follows the wing surface; its long axis runs back along the wing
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

    # rear: one slim lamp wrapping round each tail corner under the tailgate glass
    tl = LIGHTS["tail"]
    p0, p1 = tl["phi"]
    extra.append(_corner_band(car, gen, "_tail_r", tl["z"], tl["height"], tl["centre_s"], p0, p1, tl["cols"],
                              0.006, 0.010))
    extra.append(_corner_band(car, gen, "_tail_l", tl["z"], tl["height"], tl["centre_s"], -p1, -p0, tl["cols"],
                              0.006, 0.010))
    _replace(stmts, "lights_rear", _chain("lights_rear", [f"_tail_r | {mat('tail')}", f"_tail_l | {mat('tail')}"]))

    # bumpers: black lower cladding at the front; black valance with four round tailpipes at the back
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

    # trim: sill cladding, black roof spoiler, door handles, mirrors
    T = TRIM
    pieces = [f"_sill_r | {mat('chrome')}", f"_sill_l | {mat('chrome')}", f"_grille | {mat('grille')}"]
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

    # wheels: ten slim spokes
    _spoked_wheel(stmts, gen, mat, 10, twin=False)

    # helper sheets go right after the body loft so every later part can use them
    i = next(i for i, st in enumerate(stmts) if st.startswith("_shell = "))
    stmts[i + 1:i + 1] = extra
    return "\n".join(stmts) + "\n"

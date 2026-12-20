"""Car generator: turns a spec of profile tables into a Forma script, then builds the GLB.

Usage (from the repo root, with conda Python):
  python -I tools/cargen/cargen.py c64_coupe                 write tools/forma/c64_coupe.forma
  python -I tools/cargen/cargen.py c64_coupe --build         also build game/cars/c64_coupe/car.glb
  python -I tools/cargen/cargen.py c64_coupe --build --engine bob     the same with Bob, in Docker
  python -I tools/cargen/cargen.py c64_coupe --build --render OUT_DIR [--views quad,right,iso]

The spec (tools/cargen/specs/<id>.py) holds the shape as data: side profile, plan half-width and
section key points as tables over the station s (metres from the nose), plus wheels, glass, lights,
bumpers, trim and colours. This module turns those tables into:
  - one dense loft for the body, every section resampled to N points evenly spaced by arc length
    (Forma resamples by arc length too, so character lines stay put between sections);
  - thin sheet panels for glass, bumpers and trim, sampled from the same surface and pushed outward;
  - wheels as inst() parts so each pivot sits at its hub.

Forma coordinates: Z up, nose toward +Y, +X is the car's right side. glTF/Godot: nose faces -Z,
so the car's left wheels (_fl, _rl) sit at x < 0.
"""
import argparse
import bisect
import importlib.util
import json
import math
import os
import re
import subprocess
import sys
import tempfile
from functools import lru_cache
from pathlib import Path

sys.dont_write_bytecode = True     # keep spec modules from leaving __pycache__ in the repo
ROOT = Path(__file__).resolve().parents[2]
FORMA_DIR = Path("E:/gamedev/tools/forma-trial")   # has forma-3d 0.4.5 installed
BOB_DIR = Path(os.environ.get("BOB_DIR", "D:/ai_code/bob-sandbox/bin"))   # has bob-linux-x86_64 0.1.5
BOB_IMAGE = "ubuntu:24.04"
BODY_VERTEX_CAP = 15000
KEYS = 8            # key points per half section, bottom centre (u=0) to top centre (u=1)
SEG = KEYS - 1


def load_spec(name):
    path = ROOT / "tools" / "cargen" / "specs" / f"{name}.py"
    spec = importlib.util.spec_from_file_location(f"spec_{name}", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def table(points):
    """Monotone cubic (Fritsch-Carlson) interpolation through [(s, v), ...]; clamps outside."""
    xs = [p[0] for p in points]
    ys = [p[1] for p in points]
    n = len(xs)
    if n == 1:
        return lambda s: ys[0]
    h = [xs[i + 1] - xs[i] for i in range(n - 1)]
    d = [(ys[i + 1] - ys[i]) / h[i] for i in range(n - 1)]
    m = [d[0]] + [0.0] * (n - 2) + [d[-1]]
    for i in range(1, n - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(s):
        if s <= xs[0]:
            return ys[0]
        if s >= xs[-1]:
            return ys[-1]
        i = bisect.bisect_right(xs, s) - 1
        t = (s - xs[i]) / h[i]
        t2, t3 = t * t, t * t * t
        return ((2 * t3 - 3 * t2 + 1) * ys[i] + (t3 - 2 * t2 + t) * h[i] * m[i]
                + (-2 * t3 + 3 * t2) * ys[i + 1] + (t3 - t2) * h[i] * m[i + 1])
    return f


def clamp01(v):
    return min(1.0, max(0.0, v))


def fmt(v):
    s = f"{v:.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def catmull_rom_closed(pts, samples):
    """Centripetal Catmull-Rom through a closed list of 2D points. Returns (points, segment, t)."""
    n = len(pts)
    out = []
    for j in range(n):
        p0, p1, p2, p3 = pts[(j - 1) % n], pts[j], pts[(j + 1) % n], pts[(j + 2) % n]

        def knot(a, b, t):
            return t + max(1e-6, math.dist(a, b)) ** 0.5
        t0 = 0.0
        t1 = knot(p0, p1, t0)
        t2 = knot(p1, p2, t1)
        t3 = knot(p2, p3, t2)
        for k in range(samples):
            f = k / samples
            t = t1 + (t2 - t1) * f

            def lerp(a, b, ta, tb):
                w = (t - ta) / (tb - ta)
                return (a[0] + (b[0] - a[0]) * w, a[1] + (b[1] - a[1]) * w)
            a1 = lerp(p0, p1, t0, t1)
            a2 = lerp(p1, p2, t1, t2)
            a3 = lerp(p2, p3, t2, t3)
            b1 = lerp(a1, a2, t0, t2)
            b2 = lerp(a2, a3, t1, t3)
            out.append((lerp(b1, b2, t1, t2), j, f))
    return out


class Car:
    def __init__(self, spec):
        self.spec = spec
        self.L = spec.LENGTH
        p = spec.PROFILE
        self.f = {k: table(v) for k, v in p.items()}

    # ---- section geometry -------------------------------------------------------------------
    def keys(self, s):
        """Half-section key points (x >= 0) for station s, after end rounding."""
        f = self.f
        hw, lo, top, belt = f["half_width"](s), f["bottom"](s), f["top"](s), f["belt"](s)
        k = [
            (0.0, lo),
            (0.78 * hw, lo),
            (0.97 * hw, lo + f["sill"](s)),
            (hw, f["widest_z"](s)),
            (f["shoulder"](s) * hw, belt),
            (f["crown_x"](s), f["crown_z"](s)),
            (f["inner_x"](s), top + f["inner_dz"](s)),
            (0.0, top),
        ]
        e = self.spec.ENDS
        a = clamp01(s / e["nose"])
        b = clamp01((self.L - s) / e["tail"])
        en = math.sqrt(a * (2 - a)) * math.sqrt(b * (2 - b))
        sx = e["min_x"] + (1 - e["min_x"]) * en
        sz = e["min_z"] + (1 - e["min_z"]) * en
        zc = (lo + top) / 2
        return [(x * sx, zc + (z - zc) * sz) for x, z in k]

    @lru_cache(maxsize=4096)
    def dense(self, s):
        """Dense closed section: list of (x, z, u, side). u runs 0 (bottom centre) to 1 (top centre)."""
        k = self.keys(s)
        loop = k + [(-x, z) for x, z in reversed(k[1:-1])]
        out = []
        for (x, z), j, t in catmull_rom_closed(loop, 24):
            if j < SEG:
                out.append((x, z, (j + t) / SEG, 1))
            else:
                out.append((x, z, 1 - (j - SEG + t) / SEG, -1))
        return out

    def ring(self, s, n):
        """n points evenly spaced by arc length, starting at the bottom centre."""
        d = self.dense(s)
        pts = [(p[0], p[1]) for p in d] + [(d[0][0], d[0][1])]
        cum = [0.0]
        for i in range(1, len(pts)):
            cum.append(cum[-1] + math.dist(pts[i - 1], pts[i]))
        total = cum[-1]
        out = []
        for i in range(n):
            target = total * i / n
            j = max(0, bisect.bisect_right(cum, target) - 1)
            w = (target - cum[j]) / max(1e-9, cum[j + 1] - cum[j])
            out.append((pts[j][0] + (pts[j + 1][0] - pts[j][0]) * w, pts[j][1] + (pts[j + 1][1] - pts[j][1]) * w))
        return out

    def at_u(self, s, u, side):
        """Point (x, z) on the section at parameter u on the given side (+1 right, -1 left)."""
        d = [p for p in self.dense(round(s, 4)) if p[3] == side]
        if side < 0:
            d = sorted(d, key=lambda p: p[2])
        for i in range(len(d) - 1):
            if d[i][2] <= u <= d[i + 1][2]:
                w = (u - d[i][2]) / max(1e-9, d[i + 1][2] - d[i][2])
                return (d[i][0] + (d[i + 1][0] - d[i][0]) * w, d[i][1] + (d[i + 1][1] - d[i][1]) * w)
        p = d[-1] if u >= d[-1][2] else d[0]
        return (p[0], p[1])

    def inside(self, s, x, z):
        """Is (x, z) inside the section at s (even-odd rule)?"""
        if s < 0 or s > self.L:
            return False
        d = self.dense(round(s, 3))
        c = False
        n = len(d)
        for i in range(n):
            x1, z1 = d[i][0], d[i][1]
            x2, z2 = d[(i + 1) % n][0], d[(i + 1) % n][1]
            if (z1 > z) != (z2 > z) and x < x1 + (z - z1) * (x2 - x1) / (z2 - z1):
                c = not c
        return c

    def world(self, s, x, z):
        """Station coordinates to Forma world coordinates."""
        return (x, self.L / 2 - s, z)

    def surface(self, s, u, side, off=0.0):
        """World point on the body surface at (s, u), pushed off metres along the outward normal."""
        x, z = self.at_u(s, u, side)
        if off == 0.0:
            return self.world(s, x, z)
        ds, du = 0.01, 0.004
        xa, za = self.at_u(s + ds, u, side)
        xb, zb = self.at_u(s - ds, u, side)
        xc, zc = self.at_u(s, min(1.0, u + du), side)
        xd, zd = self.at_u(s, max(0.0, u - du), side)
        ps = (xa - xb, 2 * ds, za - zb)            # d/ds in (x, s, z)
        pu = (xc - xd, 0.0, zc - zd)                # d/du
        n = (ps[1] * pu[2] - ps[2] * pu[1], ps[2] * pu[0] - ps[0] * pu[2], ps[0] * pu[1] - ps[1] * pu[0])
        ln = math.sqrt(sum(c * c for c in n)) or 1.0
        n = [c / ln for c in n]
        mid = (self.f["bottom"](s) + self.f["top"](s)) / 2
        if n[0] * x + n[2] * (z - mid) < 0:
            n = [-c for c in n]
        return self.world(s + n[1] * off, x + n[0] * off, z + n[2] * off)

    def plan_boundary(self, z, s_c, phi):
        """Body outline at height z along a plan-view ray from (x=0, s=s_c); phi=0 points at the nose
        when s_c is in the front half, at the tail otherwise. Returns (s, x)."""
        sign = -1 if s_c < self.L / 2 else 1
        dx, ds = math.sin(phi), sign * math.cos(phi)
        lo, hi = 0.0, 2.0
        for _ in range(30):
            mid = (lo + hi) / 2
            if self.inside(s_c + ds * mid, abs(dx * mid), z):
                lo = mid
            else:
                hi = mid
        return s_c + ds * lo, dx * lo

    def surface_s(self, x, z, from_tail=False):
        """Station where the body surface passes through (x, z), searching from the nose or tail."""
        lo, hi = (self.L / 2, self.L) if from_tail else (0.0, self.L / 2)
        for _ in range(30):
            mid = (lo + hi) / 2
            if self.inside(mid, abs(x), z) != from_tail:
                hi = mid
            else:
                lo = mid
        return (lo + hi) / 2

    def surface_x(self, s, z):
        lo, hi = 0.0, 1.2
        for _ in range(30):
            mid = (lo + hi) / 2
            if self.inside(s, mid, z):
                lo = mid
            else:
                hi = mid
        return lo

    # ---- Forma text -------------------------------------------------------------------------
    def stations(self):
        n = self.spec.BODY["sections"]
        out = []
        for i in range(n):
            t = i / (n - 1)
            out.append(self.L * (0.5 * t + 0.5 * (1 - math.cos(math.pi * t)) / 2))
        return out

    def body_loft(self):
        n = self.spec.BODY["points"]
        secs = []
        for s in self.stations():
            pts = ", ".join(f"({fmt(x)}, {fmt(z)})" for x, z in self.ring(s, n))
            secs.append(f"  ({fmt(s)}, [{pts}])")
        return ("_shell = loft([\n" + ",\n".join(secs) + f"], segs={n})\n"
                f"  | rot(90, 0, 0) | move(0, {fmt(self.L / 2)}, 0)")


def pt(p):
    return f"({fmt(p[0])}, {fmt(p[1])}, {fmt(p[2])})"


def sheet(name, grid, t):
    rows = ["[" + ", ".join(pt(p) for p in row) + "]" for row in grid]
    return f"{name} = sheet([\n  " + ",\n  ".join(rows) + f"], t={fmt(t)})"


def mat(spec, key):
    m = spec.MATERIALS[key]
    args = [f'"{key}"', f"color=({', '.join(fmt(c) for c in m['color'])})"]
    for k in ("metallic", "roughness", "alpha", "emissive_strength"):
        if k in m:
            args.append(f"{k}={fmt(m[k])}")
    if "emissive" in m:
        args.append(f"emissive=({', '.join(fmt(c) for c in m['emissive'])})")
    return f"mat({', '.join(args)})"


def lerp(a, b, t):
    return a + (b - a) * t


def write_forma(spec, car):
    L = car.L
    out = [f"# Generated by tools/cargen/cargen.py from specs/{spec.ID}.py; do not edit by hand.",
           f"# {spec.NAME}. Z up, nose toward +Y, +X is the car's right side.",
           car.body_loft()]
    W = spec.WHEELS

    def axle_y(s):
        return L / 2 - s

    # ---- body: loft, wheel arches ----
    arch = spec.BODY["arch"]
    centres = []
    for s, half in ((W["front_s"], W["front_track"] / 2), (W["rear_s"], W["rear_track"] / 2)):
        for side in (1, -1):
            centres.append((side * (half + arch["inset"]), axle_y(s), W["radius"] + arch["lift"]))
    out.append("body = _shell\n"
               f"  | cut(cyl({fmt(arch['radius'])}, {fmt(arch['length'])}, segs={arch['segs']}, axis=x), "
               f"at=[{', '.join(pt(c) for c in centres)}])\n"
               f"  | smooth(angle=40) | {mat(spec, 'paint')} | group(\"car\")")

    # ---- glass: windscreen, side windows, rear window as thin sheets off the body surface ----
    G = spec.GLASS
    off, t = G["offset"], G["thickness"]
    ws = G["windscreen"]
    grid = []
    for i in range(ws["rows"]):
        v = i / (ws["rows"] - 1)
        row = []
        for j in range(ws["cols"]):
            c = -1 + 2 * j / (ws["cols"] - 1)
            e = abs(c)
            u = 1 - e * (1 - ws["u_edge"])
            s = lerp(lerp(ws["base_centre"], ws["base_edge"], e), lerp(ws["top_centre"], ws["top_edge"], e), v)
            row.append(car.surface(s, u, 1 if c >= 0 else -1, off))
        grid.append(row)
    out.append(sheet("_ws", grid, t))
    sw = G["side"]
    for side, nm in ((1, "_sw_r"), (-1, "_sw_l")):
        grid = []
        for i in range(sw["rows"]):
            s = lerp(sw["s0"], sw["s1"], i / (sw["rows"] - 1))
            k = clamp01((s - sw["taper_s"]) / (sw["s1"] - sw["taper_s"]))
            hi = sw["u_hi"] - (sw["u_hi"] - sw["u_lo"] - 0.004) * (1 - math.sqrt(1 - k * k))   # rounded rear corner
            row = [car.surface(s, lerp(sw["u_lo"], hi, j / (sw["cols"] - 1)), side, off) for j in range(sw["cols"])]
            grid.append(row if side > 0 else row[::-1])
        out.append(sheet(nm, grid, t))
    rw = G["rear"]
    grid = []
    for i in range(rw["rows"]):
        s = lerp(rw["s0"], rw["s1"], i / (rw["rows"] - 1))
        row = []
        for j in range(rw["cols"]):
            c = -1 + 2 * j / (rw["cols"] - 1)
            row.append(car.surface(s, 1 - abs(c) * (1 - rw["u_edge"]), 1 if c >= 0 else -1, off))
        grid.append(row)
    out.append(sheet("_rw", grid, t))
    out.append(f"glass = _ws | add(_sw_r) | add(_sw_l) | add(_rw)\n  | {mat(spec, 'glass')} | smooth(angle=50) | group(\"car\")")

    # ---- lights ----
    LT = spec.LIGHTS
    hl = LT["head"]
    parts = []
    for side in (1, -1):
        x = side * hl["x"]
        # front face between the mean and the most forward body point over the lamp's disc:
        # the wing wraps the lower rim while the lens stays visible
        disc = [(x + hl["ring_r"] * math.cos(a), hl["z"] + hl["ring_r"] * math.sin(a))
                for a in (2 * math.pi * k / 12 for k in range(12))] + [(x, hl["z"])]
        ys = [axle_y(car.surface_s(px, pz)) for px, pz in disc]
        y = lerp(sum(ys) / len(ys), max(ys), hl["seat"]) + hl["proud"] - hl["depth"] / 2
        place = f"rot({fmt(hl['tilt'])}, 0, 0) | move({fmt(x)}, {fmt(y)}, {fmt(hl['z'])})"
        parts.append(f"(pipe({fmt(hl['ring_r'])}, {fmt(hl['lens_r'] + 0.002)}, {fmt(hl['depth'])}) "
                     f"| rot(-90, 0, 0) | {place} | {mat(spec, 'chrome')})")
        parts.append(f"(cyl({fmt(hl['lens_r'])}, {fmt(hl['depth'] - 0.012)}, segs=32, axis=y) "
                     f"| move(0, -0.006, 0) | {place} | {mat(spec, 'lamp')})")
    ind = LT["indicator"]
    for side in (1, -1):
        x = side * ind["x"]
        y = axle_y(car.surface_s(x, ind["z"])) + 0.012 - ind["size"][1] / 2
        parts.append(f"(box({fmt(ind['size'][0])}, {fmt(ind['size'][1])}, {fmt(ind['size'][2])}) "
                     f"| bevel(all, 0.008) | move({fmt(x)}, {fmt(y)}, {fmt(ind['z'])}) "
                     f"| {mat(spec, 'indicator')})")
    out.append("lights_front = " + parts[0] + "".join(f"\n  | add{p}" for p in parts[1:]) + '\n  | group("car")')
    tl = LT["tail"]
    parts = []
    for side in (1, -1):
        x = side * tl["x"]
        y = axle_y(car.surface_s(x, tl["z"], from_tail=True)) - 0.012 + tl["size"][1] / 2
        parts.append(f"(box({fmt(tl['size'][0])}, {fmt(tl['size'][1])}, {fmt(tl['size'][2])}) "
                     f"| bevel(all, 0.012) | move({fmt(x)}, {fmt(y)}, {fmt(tl['z'])}) "
                     f"| {mat(spec, 'tail')})")
    out.append("lights_rear = " + parts[0] + "".join(f"\n  | add{p}" for p in parts[1:]) + '\n  | group("car")')

    # ---- bumpers: blades that follow the body outline in plan ----
    for key, name in (("front", "bumper_front"), ("rear", "bumper_rear")):
        b = spec.BUMPERS[key]
        grid = []
        for i in range(b["rows"]):
            v = i / (b["rows"] - 1)
            z = b["z"] - b["height"] / 2 + b["height"] * v
            bulge = b["bulge"] * math.sin(math.pi * v)
            row = []
            for j in range(b["cols"]):
                phi = math.radians(-b["sweep"] + 2 * b["sweep"] * j / (b["cols"] - 1))
                s, x = car.plan_boundary(z, b["centre_s"], phi)
                sign = -1 if b["centre_s"] < L / 2 else 1
                r = b["gap"] + bulge
                row.append(car.world(s + sign * math.cos(phi) * r, x + math.sin(phi) * r, z))
            grid.append(row)
        out.append(sheet(f"_{name}", grid, b["thickness"]))
        out.append(f"{name} = _{name} | {mat(spec, 'chrome')} | smooth(angle=60) | group(\"car\")")

    # ---- trim: sill strips, door handles, mirror, engine lid grille ----
    T = spec.TRIM
    pieces = []
    sill = T["sill"]
    for side, nm in ((1, "_sill_r"), (-1, "_sill_l")):
        grid = []
        for i in range(sill["rows"]):
            s = lerp(sill["s0"], sill["s1"], i / (sill["rows"] - 1))
            row = [car.surface(s, lerp(sill["u0"], sill["u1"], j / 2), side, 0.006) for j in range(3)]
            grid.append(row if side > 0 else row[::-1])
        out.append(sheet(nm, grid, 0.006))
        pieces.append(f"{nm} | {mat(spec, 'chrome')}")
    gr = T["grille"]
    grid = []
    for i in range(gr["rows"]):
        s = lerp(gr["s0"], gr["s1"], i / (gr["rows"] - 1))
        row = []
        for j in range(gr["cols"]):
            c = -1 + 2 * j / (gr["cols"] - 1)
            row.append(car.surface(s, 1 - abs(c) * (1 - gr["u_edge"]), 1 if c >= 0 else -1, 0.005))
        grid.append(row)
    out.append(sheet("_grille", grid, 0.006))
    pieces.append(f"_grille | {mat(spec, 'grille')}")
    dh = T["handle"]
    for side in (1, -1):
        x = side * (car.surface_x(dh["s"], dh["z"]) + 0.008)
        pieces.append(f"box(0.016, 0.12, 0.022) | bevel(all, 0.006) | move({fmt(x)}, {fmt(axle_y(dh['s']))}, {fmt(dh['z'])}) "
                      f"| {mat(spec, 'chrome')}")
    mr = T["mirror"]
    x = mr["side"] * (car.surface_x(mr["s"], mr["z"]) + 0.03)
    pieces.append(f"cyl(0.012, 0.07, segs=10, axis=x) | move({fmt(x - mr['side'] * 0.01)}, {fmt(axle_y(mr['s']))}, {fmt(mr['z'] + 0.02)}) "
                  f"| {mat(spec, 'chrome')}")
    pieces.append(f"cyl(0.05, 0.03, segs=20, axis=y) | move({fmt(x + mr['side'] * 0.035)}, {fmt(axle_y(mr['s']))}, {fmt(mr['z'] + 0.07)}) "
                  f"| {mat(spec, 'chrome')}")
    out.append("trim = " + pieces[0] + "".join(f"\n  | add({p})" for p in pieces[1:]) + '\n  | group("car")')

    # ---- interior (seats, dash, steering wheel) ----
    I = spec.INTERIOR
    pieces = []
    for sx in (-I["seat_x"], I["seat_x"]):
        pieces.append(f"box(0.46, 0.50, 0.12) | bevel(all, 0.03) | move({fmt(sx)}, {fmt(axle_y(I['seat_s']))}, {fmt(I['floor_z'] + 0.12)})")
        pieces.append(f"box(0.46, 0.12, 0.62) | bevel(all, 0.04) | rot(-18, 0, 0) "
                      f"| move({fmt(sx)}, {fmt(axle_y(I['seat_s'] + 0.30))}, {fmt(I['floor_z'] + 0.48)})")
    pieces.append(f"box(1.30, 0.30, 0.16) | bevel(all, 0.03) | move(0, {fmt(axle_y(I['dash_s']))}, {fmt(I['dash_z'])})")
    pieces.append(f"torus(0.19, 0.014) | rot(70, 0, 0) | move({fmt(I['wheel_x'])}, {fmt(axle_y(I['dash_s'] + 0.30))}, {fmt(I['dash_z'] - 0.02)})")
    out.append("interior = " + pieces[0] + "".join(f"\n  | add({p})" for p in pieces[1:]) +
               f"\n  | {mat(spec, 'interior')} | group(\"car\")")

    # ---- wheels: one prototype at the origin, four instances at the hubs ----
    r, rim_r, width = W["radius"], W["rim_radius"], W["width"]
    side_h = (r - rim_r) / 2
    hw = width / 2 - 0.012
    rim = [(0, -hw), (rim_r - 0.004, -hw), (rim_r - 0.004, hw), (rim_r - 0.02, hw), (0.15, hw - 0.025),
           (0.11, hw - 0.01), (0.075, hw + 0.005), (0.03, hw + 0.012), (0, hw + 0.014)]
    # tyre: a rounded-square section swept round the hub circle in the YZ plane. For this path the
    # sweep frame puts the profile's first coordinate radial and the second along the axle (X).
    prof = []
    for k in range(W["tyre_profile"]):
        a = 2 * math.pi * k / W["tyre_profile"]
        c, s_ = math.cos(a), math.sin(a)
        prof.append((side_h * math.copysign(abs(c) ** 0.6, c), width / 2 * math.copysign(abs(s_) ** 0.45, s_)))
    n = W["tyre_segs"]
    path = [(0, (rim_r + side_h) * math.cos(2 * math.pi * i / n), (rim_r + side_h) * math.sin(2 * math.pi * i / n))
            for i in range(n)]
    out.append(f"_wheel = sweep([{', '.join(f'({fmt(a)}, {fmt(b)})' for a, b in prof)}], "
               f"[{', '.join(pt(p) for p in path)}], closed=true) | {mat(spec, 'tyre')} | smooth(angle=50)\n"
               f"  | add(revolve([{', '.join(f'({fmt(a)}, {fmt(b)})' for a, b in rim)}], segs={W['rim_segs']}) "
               f"| rot(0, 90, 0) | {mat(spec, 'rim')})")
    for name, s, half, side in (("wheel_fl", W["front_s"], W["front_track"] / 2, -1),
                                ("wheel_fr", W["front_s"], W["front_track"] / 2, 1),
                                ("wheel_rl", W["rear_s"], W["rear_track"] / 2, -1),
                                ("wheel_rr", W["rear_s"], W["rear_track"] / 2, 1)):
        rot = ", rot=(0, 0, 180)" if side < 0 else ""
        out.append(f'{name} = inst(_wheel, at={pt((side * half, axle_y(s), r))}{rot}, name="{name}", group="car/wheels")')
    text = "\n".join(out) + "\n"
    # Era-specific features (open cockpit, roll bar, pop-up lamps, light bars...) live in the
    # car's own spec: customize(text, car, gen) may rewrite or extend the Forma source. `gen` is
    # this module, for fmt/pt/mat and friends; axle_y(s) is car.L / 2 - s.
    if hasattr(spec, "customize"):
        text = spec.customize(text, car, sys.modules[__name__])
    return text


def turned_around(text):
    """The same Forma scene rotated 180 degrees about Z, so the fixed render cameras see the other end."""
    parts = re.findall(r"^([a-z]\w*) = (?!inst\()", text, flags=re.M)
    text = re.sub(r"at=\((-?[\d.]+), (-?[\d.]+), (-?[\d.]+)\)(, rot=\(0, 0, 180\))?",
                  lambda m: f"at=({fmt(-float(m.group(1)))}, {fmt(-float(m.group(2)))}, {m.group(3)})"
                            + ("" if m.group(4) else ", rot=(0, 0, 180)"),
                  text)
    return text + "".join(f"{p} = {p} | rot(0, 0, 180)\n" for p in parts)


def run_forma(args):
    cmd = ["npx.cmd" if sys.platform == "win32" else "npx", "forma-3d"] + args
    res = subprocess.run(cmd, cwd=FORMA_DIR, capture_output=True, text=True)
    return res.returncode, res.stdout + res.stderr


def run_bob(work, args):
    """Bob in a container without network, on one folder."""
    cmd = ["docker", "run", "--rm", "--network", "none", "--read-only", "--cap-drop", "ALL",
           "--security-opt", "no-new-privileges", "--memory", "6g", "--pids-limit", "256", "--user", "1000:1000",
           "-v", f"{BOB_DIR.as_posix()}:/opt/bob:ro", "-v", f"{Path(work).as_posix()}:/work", "-w", "/work",
           "--entrypoint", "/opt/bob/bob-linux-x86_64", BOB_IMAGE] + args
    res = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", timeout=600)
    return res.returncode, res.stdout, res.stderr


def build_bob(forma, glb):
    """Forma script -> Bob script -> raw GLB -> the game's car.glb. Returns True when it worked."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    from bob_adapter import adapt
    game, _, manifest = adapt(forma.read_text(encoding="utf-8"))
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp).resolve()
        (tmp / "car.pipe").write_text(game, encoding="utf-8", newline="\n")
        (tmp / "parts.json").write_text(json.dumps(manifest), encoding="utf-8")
        code, out, err = run_bob(tmp, ["eval", "--json", "--scene", "--out", "raw.glb", "car.pipe"])
        if code != 0:
            print(f"BOB BUILD FAILED\n{out[-2000:]}{err[-2000:]}")
            return False
        report = json.loads(out)
        leaky = [n for n, p in report["parts"].items() if not p["watertight"]]
        body_v = sum(p["verts"] for n, p in report["parts"].items() if n.startswith("body__"))
        print(f"Bob: {report['eval_ms']:.0f} ms, {len(report['parts'])} pieces, not closed: {leaky or 'none'}")
        print(f"body vertices (Bob): {body_v} (cap {BODY_VERTEX_CAP})")
        if body_v > BODY_VERTEX_CAP:
            print("BODY VERTEX CAP EXCEEDED")
            return False
        res = subprocess.run(["node", str(Path(__file__).resolve().parent / "assemble.mjs"),
                              str(tmp / "raw.glb"), str(tmp / "parts.json"), str(glb)],
                             capture_output=True, text=True, encoding="utf-8")
        print((res.stdout + res.stderr).strip())
        return res.returncode == 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("spec")
    ap.add_argument("--build", action="store_true", help="run Forma (strict) and write the GLB")
    ap.add_argument("--engine", choices=("forma", "bob"), default="forma")
    ap.add_argument("--out", type=Path, metavar="GLB", help="write the model here, not into the game")
    ap.add_argument("--render", metavar="DIR", help="also write PNG renders into DIR")
    ap.add_argument("--views", default="quad,right,iso")
    ap.add_argument("--size", type=int, default=1024)
    a = ap.parse_args()
    spec = load_spec(a.spec)
    car = Car(spec)
    forma = ROOT / "tools" / "forma" / f"{spec.ID}.forma"
    forma.write_text(write_forma(spec, car), encoding="utf-8", newline="\n")
    print(f"wrote {forma} ({forma.stat().st_size} bytes)")
    if not a.build:
        return 0
    glb = ROOT / "game" / "cars" / spec.ID / "car.glb"
    glb = a.out.resolve() if a.out else glb
    glb.parent.mkdir(parents=True, exist_ok=True)
    if a.engine == "bob":
        if a.render:
            ap.error("--render works with --engine forma only")
        return 0 if build_bob(forma, glb) else 1
    code, log = run_forma(["eval", "--strict", "--scene", "--out", str(glb), str(forma)])
    print(log.strip())
    if code != 0 or not log.lstrip().startswith("OK"):
        print("FORMA BUILD FAILED")
        return 1
    m = re.search(r"- body: V=(\d+)", log)
    body_v = int(m.group(1)) if m else -1
    print(f"body vertices (Forma): {body_v} (cap {BODY_VERTEX_CAP})")
    if not 0 < body_v <= BODY_VERTEX_CAP:
        print("BODY VERTEX CAP EXCEEDED")
        return 1
    if a.render:
        outdir = Path(a.render).resolve()   # Forma runs from its own folder
        outdir.mkdir(parents=True, exist_ok=True)
        tmp = outdir / f"{spec.ID}_render.glb"
        turned = outdir / f"{spec.ID}_turned.forma"
        turned.write_text(turned_around(forma.read_text(encoding="utf-8")), encoding="utf-8", newline="\n")
        for view in a.views.split(","):
            # "<view>_turned" renders the car rotated 180 degrees, e.g. iso_turned for a front 3/4 view
            src = turned if view.endswith("_turned") else forma
            png = outdir / f"{spec.ID}_{view}.png"
            code, log = run_forma(["eval", "--strict", "--scene", "--out", str(tmp), "--render", str(png),
                                   "--view", view.removesuffix("_turned"), "--size", str(a.size), str(src)])
            print(f"render {view}: {'ok' if code == 0 else log}")
        tmp.unlink(missing_ok=True)
        turned.unlink(missing_ok=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())

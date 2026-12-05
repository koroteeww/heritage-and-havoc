"""Halden 64 Coupe: 1960s rear-engined fastback coupe.

Proportions follow the classic small rear-engined fastback of 1964-73: long sloping roof that runs
into the engine lid, upright round headlights in raised front wings with a low bonnet between them,
short front overhang, narrow body with gently swelling rear hips.
Dimensions: length 4.16 m, width 1.61 m, height 1.32 m, wheelbase 2.21 m, track 1.34 / 1.32 m,
15-inch wheels.

All tables are [(s, value), ...] with s in metres from the nose. Heights are above the ground,
widths are half-widths from the centreline.
"""

ID = "c64_coupe"
NAME = "Halden 64 Coupe"
LENGTH = 4.16

PROFILE = {
    # centreline top: bonnet, windscreen, roof, fastback, engine lid, tail
    "top": [(0.0, 0.48), (0.10, 0.57), (0.30, 0.63), (0.70, 0.705), (1.10, 0.785), (1.38, 0.845),
            (1.45, 0.88), (1.70, 1.10), (1.93, 1.275), (2.10, 1.315), (2.30, 1.32), (2.50, 1.30),
            (2.70, 1.255), (2.95, 1.17), (3.25, 1.06), (3.55, 0.955), (3.85, 0.86), (4.02, 0.80),
            (4.12, 0.70), (4.16, 0.60)],
    "bottom": [(0.0, 0.34), (0.12, 0.27), (0.35, 0.21), (0.80, 0.19), (1.20, 0.17), (2.70, 0.17),
               (3.30, 0.19), (3.80, 0.24), (4.05, 0.30), (4.16, 0.36)],
    # rise of the lower body corner above the bottom line
    "sill": [(0.0, 0.07), (4.16, 0.07)],
    "half_width": [(0.0, 0.60), (0.25, 0.72), (0.60, 0.785), (0.90, 0.795), (1.30, 0.785), (2.00, 0.775),
                   (2.60, 0.785), (3.00, 0.805), (3.45, 0.80), (3.85, 0.76), (4.16, 0.66)],
    "widest_z": [(0.0, 0.45), (0.50, 0.52), (2.00, 0.55), (3.60, 0.55), (4.16, 0.48)],
    # beltline (shoulder) height and its half-width as a fraction of the widest half-width
    "belt": [(0.0, 0.55), (0.30, 0.66), (0.80, 0.74), (1.40, 0.86), (2.00, 0.89), (2.60, 0.91),
             (3.05, 0.90), (3.50, 0.84), (4.00, 0.74), (4.16, 0.62)],
    "shoulder": [(0.0, 0.965), (4.16, 0.965)],
    # crown: front wing crest, then A-pillar and roof edge (drip rail), then rear hip
    "crown_x": [(0.0, 0.52), (0.20, 0.585), (0.90, 0.60), (1.35, 0.64), (1.45, 0.66), (2.00, 0.575),
                (2.50, 0.575), (2.85, 0.62), (3.10, 0.68), (3.60, 0.68), (4.16, 0.58)],
    "crown_z": [(0.0, 0.62), (0.12, 0.775), (0.30, 0.80), (0.60, 0.82), (1.00, 0.835), (1.40, 0.87), (2.00, 1.255),
                (2.50, 1.255), (2.80, 1.14), (3.10, 0.935), (3.50, 0.88), (3.90, 0.80), (4.16, 0.65)],
    # inner point: bonnet edge between the wings, roof, engine lid; height relative to the top line
    "inner_x": [(0.0, 0.25), (0.50, 0.33), (1.35, 0.38), (2.00, 0.30), (2.60, 0.30), (3.20, 0.36),
                (4.16, 0.30)],
    "inner_dz": [(0.0, 0.0), (0.30, 0.02), (1.30, 0.015), (1.45, 0.0), (2.00, -0.015), (2.60, -0.015),
                 (3.20, -0.035), (4.16, -0.02)],
}

# Rounding of the nose and tail in plan and side view.
ENDS = {"nose": 0.18, "tail": 0.16, "min_x": 0.55, "min_z": 0.60}

BODY = {
    "points": 104,      # per section (Forma loft segs, max 128)
    "sections": 140,
    "arch": {"radius": 0.355, "length": 0.55, "inset": 0.105, "lift": 0.01, "segs": 40},
}

WHEELS = {
    "front_s": 0.82, "rear_s": 3.03,
    "front_track": 1.34, "rear_track": 1.32,
    "radius": 0.30, "rim_radius": 0.19, "width": 0.165, "rim_segs": 64, "tyre_profile": 20, "tyre_segs": 48,
}

GLASS = {
    "offset": 0.012, "thickness": 0.006,
    "windscreen": {"u_edge": 0.735, "base_centre": 1.42, "base_edge": 1.47, "top_centre": 1.93,
                   "top_edge": 2.01, "rows": 10, "cols": 18},
    "side": {"s0": 1.52, "s1": 2.98, "u_lo": 0.583, "u_hi": 0.705, "taper_s": 2.62, "rows": 24, "cols": 6},
    "rear": {"s0": 2.64, "s1": 3.24, "u_edge": 0.84, "rows": 10, "cols": 14},
}

LIGHTS = {
    "head": {"x": 0.585, "z": 0.675, "ring_r": 0.095, "lens_r": 0.080, "depth": 0.30, "proud": 0.012, "seat": 0.7, "tilt": 8},
    "indicator": {"x": 0.47, "z": 0.47, "size": (0.10, 0.04, 0.04)},
    "tail": {"x": 0.56, "z": 0.66, "size": (0.17, 0.05, 0.06)},
}

BUMPERS = {
    "front": {"z": 0.40, "height": 0.09, "centre_s": 0.30, "sweep": 92, "gap": 0.02, "bulge": 0.012,
              "rows": 5, "cols": 40, "thickness": 0.035},
    "rear": {"z": 0.43, "height": 0.09, "centre_s": 3.80, "sweep": 92, "gap": 0.02, "bulge": 0.012,
             "rows": 5, "cols": 40, "thickness": 0.035},
}

TRIM = {
    "sill": {"s0": 1.22, "s1": 2.62, "u0": 0.30, "u1": 0.325, "rows": 20},
    "grille": {"s0": 3.58, "s1": 3.86, "u_edge": 0.94, "rows": 8, "cols": 10},
    "handle": {"s": 2.42, "z": 0.84},
    "mirror": {"s": 1.62, "z": 0.90, "side": -1},
}

INTERIOR = {"seat_x": 0.30, "seat_s": 2.25, "floor_z": 0.30, "dash_s": 1.62, "dash_z": 0.80, "wheel_x": -0.36}

PAINT = (0.93, 0.42, 0.10)      # signal orange

MATERIALS = {
    "paint": {"color": PAINT, "metallic": 0.0, "roughness": 0.25},
    "glass": {"color": (0.06, 0.08, 0.10), "metallic": 0.2, "roughness": 0.05},
    "chrome": {"color": (0.86, 0.86, 0.88), "metallic": 1.0, "roughness": 0.15},
    "lamp": {"color": (0.95, 0.95, 0.90), "emissive": (1.0, 0.96, 0.85), "emissive_strength": 1.5,
             "roughness": 0.1},
    "indicator": {"color": (1.0, 0.55, 0.10), "emissive": (1.0, 0.45, 0.05), "emissive_strength": 0.5},
    "tail": {"color": (0.70, 0.04, 0.03), "emissive": (0.8, 0.02, 0.02), "emissive_strength": 0.6,
             "roughness": 0.2},
    "grille": {"color": (0.16, 0.16, 0.17), "metallic": 0.6, "roughness": 0.6},
    "interior": {"color": (0.12, 0.10, 0.09), "roughness": 0.8},
    "tyre": {"color": (0.05, 0.05, 0.05), "roughness": 0.9},
    "rim": {"color": (0.80, 0.80, 0.82), "metallic": 1.0, "roughness": 0.25},
}

"""Compare a rebuilt car.glb with a reference one: tree, pivots, materials, size, triangles.

Usage: python -I tools/cargen/compare_glb.py REFERENCE.glb NEW.glb     exits 1 on a mismatch
"""
import json
import struct
import sys

MM = 0.001


def read(path):
    b = open(path, "rb").read()
    n = struct.unpack_from("<I", b, 12)[0]
    j = json.loads(b[20:20 + n])
    out = {}

    def walk(i, parent):
        node = j["nodes"][i]
        where = f"{parent}/{node['name']}".lstrip("/")
        e = {"at": node.get("translation", [0, 0, 0]), "rot": node.get("rotation", [0, 0, 0, 1])}
        if "mesh" in node:
            prims = j["meshes"][node["mesh"]]["primitives"]
            pos = [j["accessors"][p["attributes"]["POSITION"]] for p in prims]
            e["tris"] = sum(j["accessors"][p["indices"]]["count"] // 3 for p in prims)
            e["verts"] = sum(a["count"] for a in pos)
            e["min"] = [min(a["min"][k] for a in pos) for k in range(3)]
            e["max"] = [max(a["max"][k] for a in pos) for k in range(3)]
            e["mats"] = {}
            for p in prims:
                m = j["materials"][p["material"]]
                pbr = m.get("pbrMetallicRoughness", {})
                strength = m.get("extensions", {}).get("KHR_materials_emissive_strength", {}).get("emissiveStrength", 1)
                glow = m.get("emissiveFactor", [0, 0, 0])
                e["mats"][m["name"]] = (pbr.get("baseColorFactor", [1] * 4)
                                        + [pbr.get("metallicFactor", 1), pbr.get("roughnessFactor", 1)] + glow
                                        + [strength if any(glow) else 1, m.get("alphaMode", "OPAQUE") == "BLEND"])
        out[where] = e
        for c in node.get("children", []):
            walk(c, where)
    for r in j["scenes"][j.get("scene", 0)]["nodes"]:
        walk(r, "")
    return out


def main():
    ref, new = read(sys.argv[1]), read(sys.argv[2])
    bad = []
    if set(ref) != set(new):
        bad.append(f"nodes differ: missing {sorted(set(ref) - set(new))}, extra {sorted(set(new) - set(ref))}")
    worst = 0.0
    for name in sorted(set(ref) & set(new)):
        a, b = ref[name], new[name]
        for k in ("at", "rot"):
            if max(abs(x - y) for x, y in zip(a[k], b[k])) > 1e-5:
                bad.append(f"{name}: {k} {a[k]} -> {b[k]}")
        if ("tris" in a) != ("tris" in b):
            bad.append(f"{name}: mesh on one side only")
        if "tris" not in a or "tris" not in b:
            continue
        off = max(abs(x - y) for k in ("min", "max") for x, y in zip(a[k], b[k]))
        worst = max(worst, off)
        if off > MM:
            bad.append(f"{name}: size off by {off * 1000:.2f} mm")
        if set(a["mats"]) != set(b["mats"]):
            bad.append(f"{name}: materials {sorted(a['mats'])} -> {sorted(b['mats'])}")
        for m in set(a["mats"]) & set(b["mats"]):
            if max(abs(x - y) for x, y in zip(a["mats"][m], b["mats"][m])) > 1e-3:
                bad.append(f"{name}: material {m} {a['mats'][m]} -> {b['mats'][m]}")
        print(f"{name:24} triangles {a['tris']:6} -> {b['tris']:6}   vertices {a['verts']:6} -> {b['verts']:6}")
    ta, tb = (sum(e.get("tris", 0) for e in d.values()) for d in (ref, new))
    print(f"total triangles {ta} -> {tb} ({(tb / ta - 1) * 100:+.1f}%), largest size difference {worst * 1000:.3f} mm")
    if abs(tb / ta - 1) > 0.10:
        bad.append("triangle count off by more than 10%")
    for line in bad:
        print("MISMATCH", line)
    print("SAME" if not bad else f"{len(bad)} mismatches")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())

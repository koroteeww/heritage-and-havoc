"""Turns a generated Forma script into a script Bob 0.1.5 can build, plus a parts manifest.

Bob (github.com/bndrwe/bob) reads the same language with these differences, handled here:
  - no inst() or group(): wheels are written once at the origin and the hubs go to the manifest;
  - one material per part: each part is split into pieces of one material, named <part>__<n>;
  - mat() names act as presets ("glass" turns see-through), so pieces use neutral names m0, m1...;
  - colours are linear, Forma's are sRGB;
  - parts without smooth() are flat, Forma smooths them. smooth(angle=35) matches Forma's vertices.
assemble.mjs reads the manifest and puts the parts, materials, names and wheel pivots back.

Usage (from the repo root, with conda Python):
  python -I tools/cargen/bob_adapter.py tools/forma/c64_coupe.forma OUT_DIR
writes OUT_DIR/<id>.pipe (for the game), <id>.parts.json and <id>_scene.pipe (car standing on its
wheels, for pictures; add a camera and lights).
"""
import argparse
import ast
import json
import re
import sys
from pathlib import Path

TRANSFORMS = ("move", "rot", "scale")
DEFAULT_SMOOTH = "smooth(angle=35)"
SHAPE_OPS = ("cut", "bevel", "radial", "smooth") + TRANSFORMS


class AdapterError(ValueError):
    pass


def split_top(text, sep):
    """Split on sep outside brackets and strings."""
    out, depth, quote, start = [], 0, False, 0
    for i, c in enumerate(text):
        if c == '"':
            quote = not quote
        elif quote:
            continue
        elif c in "([":
            depth += 1
        elif c in ")]":
            depth -= 1
        elif c == sep and depth == 0:
            out.append(text[start:i].strip())
            start = i + 1
    out.append(text[start:].strip())
    return out


def call(text):
    """'move(1, 2)' -> ('move', '1, 2'); None when text is not one whole call."""
    m = re.match(r"([A-Za-z_]\w*)\(", text)
    if not m or not text.endswith(")"):
        return None
    return m.group(1), text[m.end():-1]


def linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def num(v):
    return f"{v:.6f}".rstrip("0").rstrip(".") or "0"


def parse_mat(args):
    """Arguments of a mat() call as {name, color, metallic, ...}, values as Forma has them."""
    parts = split_top(args, ",")
    out = {"name": ast.literal_eval(parts[0])}
    for p in parts[1:]:
        k, v = p.split("=", 1)
        out[k.strip()] = ast.literal_eval(v.strip())
    return out


def mat_call(m, name):
    args = [f'"{name}"']
    for k, v in m.items():
        if k in ("color", "emissive"):
            args.append(f"{k}=({', '.join(num(linear(c)) for c in v)})")
        elif k != "name":
            args.append(f"{k}={num(v)}")
    return f"mat({', '.join(args)})"


def pieces_of(expr):
    """A part expression as (pieces, group); a piece is {"base", "ops", "mat"} with one material."""
    ops = split_top(expr, "|")
    base = ops[0]
    group = None
    if base.startswith("(") and len(split_top(base[1:-1], ",")) == 1:
        pieces, group = pieces_of(base[1:-1])
    else:
        pieces = [{"base": base, "ops": [], "mat": None}]
    done = []           # every shape operation so far, as written
    for op in ops[1:]:
        c = call(op)
        if c is None:
            raise AdapterError(f"not an operation: {op[:80]}")
        name, args = c
        if name == "group":
            group = ast.literal_eval(args)
        elif name == "mat":
            # A mat() at the end covers everything before it, so the part is one solid again
            # (Bob keeps the first part's material and ignores those inside add()).
            if len(pieces) > 1:
                if base.startswith("("):
                    raise AdapterError("mat() over a bracketed part of several materials")
                pieces = [{"base": base, "ops": list(done), "mat": None}]
            pieces[0]["mat"] = parse_mat(args)
            continue
        elif name == "add":
            if len(split_top(args, ",")) != 1:
                raise AdapterError(f"add() with options: {args[:80]}")
            sub, _ = pieces_of(args)
            if any(p["mat"] for p in sub):
                pieces += sub
            elif len(pieces) == 1:
                pieces[0]["ops"].append(op)
            else:
                raise AdapterError("add() without a material onto parts of several materials")
        elif name in SHAPE_OPS:
            for p in pieces:
                p["ops"].append(op)
        else:
            raise AdapterError(f"operation the adapter does not know: {name}")
        if name != "group":
            done.append(op)
    return pieces, group


def statements(text):
    """(name, expression) for each 'name = ...' of a script, comments dropped."""
    text = "\n".join(line for line in text.splitlines() if not line.startswith("#"))
    heads = list(re.finditer(r"^([A-Za-z_]\w*) = ", text, flags=re.M))
    for h, nxt in zip(heads, heads[1:] + [None]):
        yield h.group(1), text[h.end():nxt.start() if nxt else len(text)].strip()


def adapt(text):
    """Returns (game script, picture script, manifest)."""
    helpers, shared, parts, wheels, materials = [], [], [], [], []

    def emit(name, pieces):
        names = []
        for i, p in enumerate(pieces):
            if p["mat"] is None:
                raise AdapterError(f"{name}: a piece has no material")
            if p["mat"] not in materials:
                materials.append(p["mat"])
            piece = f"{name}__{i}"
            ops = p["ops"]
            if not any(op.startswith("smooth(") for op in ops):
                ops = ops + [DEFAULT_SMOOTH]
            chain = [p["base"]] + ops + [mat_call(p["mat"], f"m{materials.index(p['mat'])}")]
            shared.append((piece, "\n  | ".join(chain)))
            names.append(piece)
        return names

    protos = {}
    for name, expr in statements(text):
        c = call(expr)
        if c and c[0] == "inst":
            args = split_top(c[1], ",")
            kw = {k.strip(): ast.literal_eval(v.strip()) for k, v in (a.split("=", 1) for a in args[1:])}
            unknown = set(kw) - {"at", "rot", "name", "group"}
            if unknown or kw["name"] != name:
                raise AdapterError(f"inst() of {name}: unexpected {sorted(unknown) or kw['name']}")
            wheels.append({"name": name, "proto": args[0], "at": list(kw["at"]),
                           "rot": list(kw.get("rot", (0, 0, 0))), "group": kw["group"]})
        elif name.startswith("_") and re.search(r"\bmat\(", expr):
            protos[name] = pieces_of(expr)[0]
        elif name.startswith("_"):
            helpers.append(f"{name} = {expr}")
        else:
            pieces, group = pieces_of(expr)
            parts.append({"name": name, "group": group, "pieces": emit(name, pieces)})

    proto_names = {w["proto"] for w in wheels}
    if proto_names != set(protos):
        raise AdapterError(f"helpers with materials {sorted(protos)}, instanced {sorted(proto_names)}")
    proto_pieces = {p: emit(p.lstrip("_"), protos[p]) for p in sorted(protos)}
    for w in wheels:
        w["pieces"] = proto_pieces[w.pop("proto")]

    head = "# Generated by tools/cargen/bob_adapter.py; do not edit by hand.\n"
    game = head + "\n".join(helpers + [f"{n} = {e}" for n, e in shared]) + "\n"
    instanced = {n for names in proto_pieces.values() for n in names}
    scene = [f"{'_' if n in instanced else ''}{n} = {e}" for n, e in shared]
    for w in wheels:
        rx, ry, rz = (num(v) for v in w["rot"])
        x, y, z = (num(v) for v in w["at"])
        scene += [f"{w['name']}__{i} = _{n} | rot({rx}, {ry}, {rz}) | move({x}, {y}, {z})"
                  for i, n in enumerate(w["pieces"])]
    manifest = {"parts": parts, "wheels": wheels, "materials": [m["name"] for m in materials]}
    return game, head + "\n".join(helpers + scene) + "\n", manifest


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("script", type=Path)
    ap.add_argument("out", type=Path)
    a = ap.parse_args()
    game, scene, manifest = adapt(a.script.read_text(encoding="utf-8"))
    a.out.mkdir(parents=True, exist_ok=True)
    car = a.script.stem
    for name, body in ((f"{car}.pipe", game), (f"{car}_scene.pipe", scene),
                       (f"{car}.parts.json", json.dumps(manifest, indent=1) + "\n")):
        (a.out / name).write_text(body, encoding="utf-8", newline="\n")
    print(f"{car}: {len(manifest['parts'])} parts, {len(manifest['wheels'])} wheels, "
          f"{len(manifest['materials'])} materials")
    return 0


if __name__ == "__main__":
    sys.exit(main())

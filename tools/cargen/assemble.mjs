// Turns Bob's raw GLB (one node per single-material piece) into the car.glb the game loads:
// car > body, glass, bumpers, lights, trim, interior, and car > wheels > four wheel nodes that
// share one mesh, each with its pivot at the hub. Names come from bob_adapter.py's manifest.
//
// Usage: node tools/cargen/assemble.mjs RAW.glb PARTS.json OUT.glb
import { readFileSync, writeFileSync } from 'node:fs';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { joinPrimitives, prune, unpartition, weld } from '@gltf-transform/functions';
import validator from 'gltf-validator';

const [rawPath, partsPath, outPath] = process.argv.slice(2);
if (!outPath) throw new Error('usage: assemble.mjs RAW.glb PARTS.json OUT.glb');
const manifest = JSON.parse(readFileSync(partsPath, 'utf8'));
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(rawPath);
const root = doc.getRoot();
const scene = root.getDefaultScene() ?? root.listScenes()[0];
const pieces = new Map(root.listNodes().map((n) => [n.getName(), n]));

// Bob writes one material per piece, all pieces of one material alike: keep the first of each.
const materials = new Map();
function material(prim) {
  const key = prim.getMaterial().getName();
  if (!materials.has(key)) materials.set(key, prim.getMaterial());
  return materials.get(key);
}

// One mesh from pieces, with one primitive per material in order of first use.
function mesh(name, names) {
  const byMaterial = new Map();
  for (const n of names) {
    const node = pieces.get(n);
    if (!node) throw new Error(`Bob's file has no piece ${n}`);
    for (const prim of node.getMesh().listPrimitives()) {
      const m = material(prim);
      prim.setMaterial(m);
      byMaterial.set(m, [...(byMaterial.get(m) ?? []), prim]);
    }
  }
  const out = doc.createMesh(name);
  for (const prims of byMaterial.values()) out.addPrimitive(prims.length > 1 ? joinPrimitives(prims) : prims[0]);
  return out;
}

const groups = new Map();
function group(path) {
  if (!groups.has(path)) {
    const at = path.lastIndexOf('/');
    const node = doc.createNode(path.slice(at + 1));
    if (at < 0) scene.addChild(node);
    else group(path.slice(0, at)).addChild(node);
    groups.set(path, node);
  }
  return groups.get(path);
}

for (const p of manifest.parts) {
  group(p.group).addChild(doc.createNode(p.name).setMesh(mesh(p.name, p.pieces)));
}
const wheelMeshes = new Map();
for (const w of manifest.wheels) {
  const key = w.pieces.join();
  if (!wheelMeshes.has(key)) wheelMeshes.set(key, mesh(w.name, w.pieces));
  const [rx, ry, rz] = w.rot;
  if (rx || ry) throw new Error(`${w.name}: only turns about the vertical axis are supported`);
  const half = (rz * Math.PI) / 360;
  const [x, y, z] = w.at; // Z up in the script, Y up in glTF
  const node = doc.createNode(w.name).setMesh(wheelMeshes.get(key)).setTranslation([x, z, -y]);
  if (rz) node.setRotation([0, Math.sin(half), 0, Math.cos(half)]);
  group(w.group).addChild(node);
}

for (const [key, m] of materials) m.setName(manifest.materials[Number(key.slice(1))]);
for (const n of pieces.values()) n.dispose();
// Bob gives every triangle its own three vertices; welding shares those with equal normals.
await doc.transform(weld(), prune(), unpartition());

const glb = await io.writeBinary(doc);
const report = await validator.validateBytes(glb);
for (const m of report.issues.messages.filter((m) => m.severity < 2)) console.log(`${m.code} ${m.pointer}: ${m.message}`);
console.log(`validator: ${report.issues.numErrors} errors, ${report.issues.numWarnings} warnings`);
if (report.issues.numErrors) process.exit(1);
writeFileSync(outPath, glb);
console.log(`wrote ${outPath} (${glb.length} bytes)`);

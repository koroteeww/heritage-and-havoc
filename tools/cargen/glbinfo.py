import json, struct, sys
p = sys.argv[1]
b = open(p, 'rb').read()
ln = struct.unpack_from('<I', b, 12)[0]
j = json.loads(b[20:20+ln])
print("nodes:")
for i, n in enumerate(j.get('nodes', [])):
    print(f"  [{i}] name={n.get('name')} mesh={n.get('mesh')} children={n.get('children')} T={n.get('translation')} R={n.get('rotation')} S={n.get('scale')} ext={list(n.get('extensions',{}).keys())}")
print("scene roots:", j['scenes'][0]['nodes'])
acc = j['accessors']
tv = tt = 0
for mi, m in enumerate(j['meshes']):
    for pr in m['primitives']:
        v = acc[pr['attributes']['POSITION']]['count']; t = acc[pr['indices']]['count']//3
        print(f"  mesh[{mi}] {m.get('name')} mat={pr.get('material')} V={v} T={t} attrs={list(pr['attributes'])}")
print("materials:")
for i, m in enumerate(j.get('materials', [])):
    print(f"  [{i}] {json.dumps(m)[:220]}")
print("extensionsUsed:", j.get('extensionsUsed'))
# per-node totals (instances counted)
for n in j.get('nodes', []):
    if 'mesh' in n:
        for pr in j['meshes'][n['mesh']]['primitives']:
            tv += acc[pr['attributes']['POSITION']]['count']; tt += acc[pr['indices']]['count']//3
print(f"TOTAL rendered (per node, instances counted): V={tv} T={tt}")

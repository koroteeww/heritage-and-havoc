class_name TrackScenery
extends RefCounted
## Land beside the road and cheap themed scenery for a built track. Repeated
## objects are drawn with MultiMeshInstance3D, bucketed into 250 m cells so
## the renderer can cull what is off screen.

const LAMP_SPACING := 26.0
const CELL := 250.0
const BUILDING_SHADER := preload("res://tracks/building.gdshader")
## Building footprints are bucketed in cells this size, and kept this far apart.
const FOOT_CELL := 32.0
const FOOT_GAP := 0.5

var b: TrackBuilder
var d: TrackDef
var rng := RandomNumberGenerator.new()
var root: Node3D
## Per side (0 left, 1 right): per ring, land profile points in track space.
var land_pts := [[], []]
var land_lat := [[], []]
var inside_side := 0
var interior_tris := PackedVector3Array()
var meshes := {}
var mats := {}
var batches := {}
## Cell -> footprints (2D boxes) of the buildings placed so far.
var footprints := {}


static func build(builder: TrackBuilder) -> void:
	var s := TrackScenery.new()
	s._run(builder)


func _run(builder: TrackBuilder) -> void:
	b = builder
	d = b.def
	rng.seed = hash(d.id)
	root = Node3D.new()
	root.name = "Scenery"
	b.add_child(root)
	_make_meshes()
	if not b.is_arena:
		inside_side = _find_inside_side()
	_build_land()
	_build_ground()
	_build_interior()
	match d.scenery:
		TrackDef.Scenery.ALPINE:
			_alpine()
		TrackDef.Scenery.COAST:
			_coast()
		TrackDef.Scenery.TOWN:
			_town()
		TrackDef.Scenery.ARENA:
			_arena()
	_rail_posts()
	_flush()


# --- Land -----------------------------------------------------------------

func _kind(side: int) -> int:
	return d.side_left if side < 0 else d.side_right


func _side_index(side: int) -> int:
	return 0 if side < 0 else 1


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z).normalized()


## Smooth pseudo-noise along the track, 0..1.
static func _wave(x: float, seed_shift: float) -> float:
	return clampf(0.5 + 0.25 * sin(x * 0.011 + seed_shift) + 0.15 * sin(x * 0.037 + 1.3 + seed_shift)
		+ 0.1 * sin(x * 0.093 + 2.1 + seed_shift * 2.0), 0.0, 1.0)


## The side (-1 left, 1 right) that faces the inside of the loop.
func _find_inside_side() -> int:
	var poly := PackedVector2Array()
	for i in range(0, b.ring_frames.size(), 4):
		var o := b.ring_frames[i].origin
		poly.append(Vector2(o.x, o.z))
	var votes := 0
	for i in range(0, b.ring_frames.size(), 25):
		var f := b.ring_frames[i]
		var p := f.origin + _flat(f.basis.x) * 30.0
		votes += 1 if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), poly) else -1
	return 1 if votes > 0 else -1


## Furthest the land on this side may reach before it would fold over on a
## tight inside corner or run into another part of the road.
func _max_reach(i: int, side: int) -> float:
	var n := b.ring_frames.size()
	var f := b.ring_frames[i]
	var edge := b.edge_lateral(i, side)
	var fp := -b.ring_frames[(i - 2 + n) % n].basis.z
	var fn := -b.ring_frames[(i + 2) % n].basis.z
	var limit := 90.0
	var ang := fp.angle_to(fn)
	if ang > 0.001:
		var turn_inside := 1 if fp.cross(fn).y < 0.0 else -1
		if side == turn_inside:
			limit = minf(limit, maxf(1.5, 0.7 * (4.0 * TrackBuilder.RING_STEP / ang) - edge))
	var hout := _flat(f.basis.x) * side
	var ok := 1.5
	for lat: float in [6.0, 12.0, 20.0, 30.0, 45.0, 65.0, 90.0]:
		if lat > limit:
			return maxf(ok, limit)
		var p: Vector3 = f.origin + hout * (edge + lat)
		if b.distance_to_other_road(p, b.ring_offsets[i], 2.0 * (edge + lat) + 10.0) < b.half_total + b.max_runoff + 5.0:
			return ok
		ok = lat
	return limit


## Profile beyond the shoulder: x is metres outward, y metres up from the road edge.
func _profile(kind: int, i: int, side: int) -> Array:
	var off := b.ring_offsets[i]
	var edge_y := b.ring_frames[i].origin.y
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var w := _wave(off, 1.7 * side)
	var rock := d.rock_color * (0.85 + 0.3 * _wave(off * 3.0, 0.4))
	var land := d.land_color * (0.85 + 0.3 * _wave(off * 2.0, 2.2))
	var shoulder := d.shoulder_color
	match kind:
		TrackDef.Roadside.CLIFF_UP:
			var h := 7.0 + 18.0 * w
			pts = PackedVector2Array([Vector2(0, -TrackBuilder.SHOULDER_DROP), Vector2(1.0, 0.1),
				Vector2(2.4, h * 0.35), Vector2(3.4, h * 0.75), Vector2(4.8, h), Vector2(26.0, h + 5.0)])
			cols = PackedColorArray([shoulder, land, rock, rock * 1.12, land.lerp(rock, 0.3), land])
		TrackDef.Roadside.DROP_DOWN:
			var drop := maxf(0.5, edge_y - d.floor_y)
			pts = PackedVector2Array([Vector2(0, -TrackBuilder.SHOULDER_DROP), Vector2(2.5, -0.6),
				Vector2(2.5 + drop * 0.45, -drop * 0.5), Vector2(4.0 + drop * 0.95, -drop - 0.5),
				Vector2(34.0 + drop * 0.95, -drop - 0.5)])
			var low := d.land_color.darkened(0.25)
			if d.scenery == TrackDef.Scenery.COAST:
				cols = PackedColorArray([shoulder, land, rock, rock.darkened(0.2), Color(0.76, 0.66, 0.5)])
			else:
				cols = PackedColorArray([shoulder, land, land.lerp(rock, 0.35), low, low])
		TrackDef.Roadside.TOWN:
			var pave := Color(0.42, 0.4, 0.38)
			pts = PackedVector2Array([Vector2(0, -TrackBuilder.SHOULDER_DROP), Vector2(0.02, 0.16),
				Vector2(4.5, 0.16), Vector2(40.0, 0.16)])
			cols = PackedColorArray([pave, pave, pave, pave.darkened(0.15)])
		_:
			pts = PackedVector2Array([Vector2(0, -TrackBuilder.SHOULDER_DROP), Vector2(3.0, -0.12), Vector2(40.0, -0.3)])
			cols = PackedColorArray([shoulder, land, land.darkened(0.1)])
	return [pts, cols]


func _build_land() -> void:
	var n := b.ring_frames.size()
	for side: int in [-1, 1]:
		var si := _side_index(side)
		var kind := _kind(side)
		# Reach is sampled every fourth ring, then each ring takes the minimum of its neighbours.
		var coarse := PackedFloat32Array()
		for i in range(0, n, 4):
			coarse.append(_max_reach(i, side))
		var reach := PackedFloat32Array()
		reach.resize(n)
		var m := coarse.size()
		for i in n:
			var c := i / 4
			reach[i] = minf(coarse[c], minf(coarse[(c + 1) % m], coarse[(c - 1 + m) % m]))
		var rows: Array = []
		var lats: Array = []
		var colors: Array = []
		for i in n:
			var pr := _profile(kind, i, side)
			var pts: PackedVector2Array = pr[0]
			var last := pts[pts.size() - 1].x
			var scale := minf(1.0, reach[i] / last)
			var f := b.ring_frames[i]
			var hout := _flat(f.basis.x) * side
			var edge := b.edge_lateral(i, side)
			var row := PackedVector3Array()
			var lat := PackedFloat32Array()
			for k in pts.size():
				if k == 0:
					row.append(f.origin + f.basis.x * side * edge + f.basis.y * pts[0].y)
				else:
					row.append(f.origin + hout * (edge + pts[k].x * scale) + Vector3.UP * pts[k].y)
				lat.append(pts[k].x * scale)
			rows.append(row)
			lats.append(lat)
			colors.append(pr[1])
		land_pts[si] = rows
		land_lat[si] = lats
		_land_mesh(rows, colors, side)


func _land_mesh(rows: Array, colors: Array, side: int) -> void:
	var n := rows.size()
	var cols: int = rows[0].size()
	var start := 0
	while start < n:
		var end := mini(start + TrackBuilder.RINGS_PER_CHUNK, n)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var verts := 0
		var prev := -1
		for i in range(start, end + 1):
			var ri := i % n
			if b.ring_skipped[ri] == 1:
				prev = -1
				continue
			var base := verts
			for k in cols:
				st.set_color(colors[ri][k])
				st.set_uv(Vector2(rows[ri][k].x, rows[ri][k].z))
				st.add_vertex(rows[ri][k])
				verts += 1
			if prev >= 0:
				for k in cols - 1:
					if side < 0:
						b._quad(st, prev + k + 1, prev + k, base + k + 1, base + k)
					else:
						b._quad(st, prev + k, prev + k + 1, base + k, base + k + 1)
			prev = base
		if verts > 0:
			st.generate_normals()
			var mesh := st.commit()
			if mesh.get_surface_count() > 0:
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.material_override = b.materials["land"]
				root.add_child(mi)
		start = end


## Point on the land at a lateral distance (metres beyond the shoulder) from ring i.
func _land_point(i: int, side: int, lat: float) -> Vector3:
	var si := _side_index(side)
	var row: PackedVector3Array = land_pts[si][i]
	var lats: PackedFloat32Array = land_lat[si][i]
	for k in range(1, lats.size()):
		if lat <= lats[k]:
			var t := (lat - lats[k - 1]) / maxf(lats[k] - lats[k - 1], 0.001)
			return row[k - 1].lerp(row[k], clampf(t, 0.0, 1.0))
	return row[row.size() - 1]


func _land_reach(i: int, side: int) -> float:
	var lats: PackedFloat32Array = land_lat[_side_index(side)][i]
	return lats[lats.size() - 1]


func _build_ground() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	mi.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = d.land_color.darkened(0.3)
	gm.albedo_texture = b.materials["noise"]
	gm.uv1_triplanar = true
	gm.uv1_world_triplanar = true
	gm.uv1_scale = Vector3.ONE * 0.02
	gm.roughness = 1.0
	mi.material_override = gm
	var c := _centre()
	mi.position = Vector3(c.x, d.floor_y - 0.8, c.z)
	root.add_child(mi)


func _centre() -> Vector3:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for f in b.ring_frames:
		lo = lo.min(f.origin)
		hi = hi.max(f.origin)
	return (lo + hi) * 0.5


func _extent() -> float:
	var c := _centre()
	var r := 0.0
	for f in b.ring_frames:
		r = maxf(r, Vector2(f.origin.x - c.x, f.origin.z - c.z).length())
	return r


## Fills the inside of the loop at the height where the inner land ends.
func _build_interior() -> void:
	if inside_side == 0 or _kind(inside_side) == TrackDef.Roadside.DROP_DOWN:
		return
	var si := _side_index(inside_side)
	var poly := PackedVector2Array()
	var hs := PackedFloat32Array()
	for i in range(0, b.ring_frames.size(), 3):
		var row: PackedVector3Array = land_pts[si][i]
		var p := row[row.size() - 1]
		poly.append(Vector2(p.x, p.z))
		hs.append(p.y)
	# The outline can pinch where the land was cut short on tight corners;
	# offsetting it a little resolves self-crossings and tucks it under the land.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col: Color = d.land_color
	if _kind(inside_side) == TrackDef.Roadside.TOWN:
		col = Color(0.36, 0.34, 0.32)
	for clean in Geometry2D.offset_polygon(poly, 0.4):
		if Geometry2D.is_polygon_clockwise(clean) != Geometry2D.is_polygon_clockwise(poly):
			continue
		var idx := Geometry2D.triangulate_polygon(clean)
		for t in range(0, idx.size(), 3):
			var v := []
			for k in [idx[t], idx[t + 1], idx[t + 2]]:
				v.append(Vector3(clean[k].x, _nearest_height(clean[k], poly, hs) - 0.03, clean[k].y))
			if (v[1] - v[0]).cross(v[2] - v[0]).y > 0.0:
				v = [v[0], v[2], v[1]]
			for p in v:
				st.set_color(col)
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
				interior_tris.append(p)
	if interior_tris.is_empty():
		push_warning("Track %s: inner land outline does not triangulate; interior left open" % d.id)
		return
	var mi := MeshInstance3D.new()
	mi.name = "Interior"
	mi.mesh = st.commit()
	mi.material_override = b.materials["land"]
	root.add_child(mi)


static func _nearest_height(p: Vector2, poly: PackedVector2Array, hs: PackedFloat32Array) -> float:
	var best := INF
	var h := 0.0
	for i in poly.size():
		var dd := p.distance_squared_to(poly[i])
		if dd < best:
			best = dd
			h = hs[i]
	return h


## Random point on the interior fill, weighted by triangle area.
func _interior_point() -> Vector3:
	var count := interior_tris.size() / 3
	if count == 0:
		return Vector3(INF, INF, INF)
	for attempt in 8:
		var t := rng.randi_range(0, count - 1)
		var a := interior_tris[t * 3]
		var bb := interior_tris[t * 3 + 1]
		var c := interior_tris[t * 3 + 2]
		var area := (bb - a).cross(c - a).length()
		if rng.randf() * 4000.0 < area or attempt == 7:
			var u := rng.randf()
			var v := rng.randf()
			if u + v > 1.0:
				u = 1.0 - u
				v = 1.0 - v
			return a + (bb - a) * u + (c - a) * v
	return Vector3(INF, INF, INF)


func _clear_of_road(p: Vector3, clearance: float) -> bool:
	return b.distance_to_other_road(p, 0.0, -1.0, clearance) > clearance


# --- Meshes ---------------------------------------------------------------

## Quad seen from outside as bottom-left, top-left, top-right, bottom-right.
static func _face(st: SurfaceTool, a: Vector3, bb: Vector3, c: Vector3, e: Vector3, col: Color) -> void:
	for p in [a, bb, c, a, c, e]:
		st.set_color(col)
		st.add_vertex(p)


static func _box(st: SurfaceTool, c: Vector3, h: Vector3, col: Color, bottom := false) -> void:
	var faces := [[Vector3.UP, Vector3.FORWARD], [Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP],
		[Vector3.FORWARD, Vector3.UP], [Vector3.BACK, Vector3.UP]]
	if bottom:
		faces.append([Vector3.DOWN, Vector3.BACK])
	for fu in faces:
		var nrm: Vector3 = fu[0]
		var up: Vector3 = fu[1]
		var right := (-nrm).cross(up)
		var fc := c + nrm * absf(nrm.dot(h))
		var ru := right * absf(right.dot(h))
		var uu := up * absf(up.dot(h))
		_face(st, fc - ru - uu, fc - ru + uu, fc + ru + uu, fc + ru - uu, col * (0.85 + 0.15 * nrm.y))


## Stack of rings around the Y axis: radii and heights per ring, colours per ring.
static func _lathe(st: SurfaceTool, base: Vector3, radii: Array, heights: Array, cols: Array, sides: int,
		jitter := 0.0, rng_l: RandomNumberGenerator = null) -> void:
	var rings := []
	for r in radii.size():
		var ring := []
		for s in sides:
			var a := TAU * s / sides
			var rr: float = radii[r]
			if jitter > 0.0 and rng_l != null and r > 0 and r < radii.size() - 1:
				rr *= 1.0 + rng_l.randf_range(-jitter, jitter)
			ring.append(base + Vector3(cos(a) * rr, heights[r], sin(a) * rr))
		rings.append(ring)
	for r in radii.size() - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			var p0: Vector3 = rings[r][s]
			var p1: Vector3 = rings[r][s2]
			var q0: Vector3 = rings[r + 1][s]
			var q1: Vector3 = rings[r + 1][s2]
			for pc in [[p0, cols[r]], [p1, cols[r]], [q1, cols[r + 1]], [p0, cols[r]], [q1, cols[r + 1]], [q0, cols[r + 1]]]:
				st.set_color(pc[1])
				st.add_vertex(pc[0])


static func _finish(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	return st.commit()


func _make_meshes() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var bark := Color(0.3, 0.2, 0.13)
	# Pine: trunk and three foliage tiers.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lathe(st, Vector3.ZERO, [0.28, 0.2], [0.0, 3.0], [bark, bark], 6)
	var g1 := Color(0.1, 0.2, 0.12)
	var g2 := Color(0.16, 0.3, 0.17)
	_lathe(st, Vector3.ZERO, [2.8, 0.0], [1.8, 7.0], [g1, g2], 8)
	_lathe(st, Vector3.ZERO, [2.2, 0.0], [4.4, 9.4], [g1, g2], 8)
	_lathe(st, Vector3.ZERO, [1.4, 0.0], [7.0, 11.6], [g1, g2.lightened(0.1)], 8)
	meshes["pine"] = _finish(st)
	# Cypress: tall spindle.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lathe(st, Vector3.ZERO, [0.2, 0.2], [0.0, 1.0], [bark, bark], 5)
	var c1 := Color(0.09, 0.17, 0.08)
	var c2 := Color(0.15, 0.25, 0.1)
	_lathe(st, Vector3.ZERO, [0.6, 1.25, 1.1, 0.0], [0.6, 3.0, 7.0, 12.0], [c1, c1, c2, c2], 7)
	meshes["cypress"] = _finish(st)
	# Umbrella tree: bare trunk and a flat crown.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lathe(st, Vector3.ZERO, [0.3, 0.22], [0.0, 6.0], [bark, bark], 6)
	var u1 := Color(0.14, 0.24, 0.1)
	var u2 := Color(0.22, 0.34, 0.14)
	_lathe(st, Vector3.ZERO, [0.6, 4.2, 3.6, 0.0], [5.4, 6.4, 7.6, 8.2], [u1, u1, u2, u2], 9)
	meshes["umbrella"] = _finish(st)
	# Rock: lumpy double cone.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rc := Color(0.55, 0.52, 0.5)
	_lathe(st, Vector3(0, -0.4, 0), [0.0, 1.0, 0.8, 0.0], [0.0, 0.5, 1.1, 1.5], [rc, rc, rc * 1.1, rc * 1.15], 7, 0.3, r)
	meshes["rock"] = _finish(st)
	# Mountain with a snow cap, and a green headland without.
	for key in ["mountain", "headland"]:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lo := Color(0.3, 0.32, 0.46) if key == "mountain" else d.land_color.darkened(0.1)
		var mid := Color(0.42, 0.42, 0.55) if key == "mountain" else d.rock_color
		var top := Color(0.95, 0.95, 1.0) if key == "mountain" else d.land_color.lightened(0.1)
		_lathe(st, Vector3(0, -0.05, 0), [1.0, 0.62, 0.34, 0.0], [0.0, 0.42, 0.7, 1.0], [lo, mid, top, top], 14, 0.25, r)
		meshes[key] = _finish(st)
	# Building: unit box, y from -0.15 to 1 so it sinks a little into the ground.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 0.425, 0), Vector3(0.5, 0.575, 0.5), Color.WHITE)
	st.generate_normals()
	meshes["building"] = st.commit()
	# Roof: unit gable along X, sitting on y = 0.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tc := Color(0.62, 0.3, 0.2)
	var a0 := Vector3(-0.52, 0, 0.55)
	var a1 := Vector3(0.52, 0, 0.55)
	var b0 := Vector3(-0.52, 0, -0.55)
	var b1 := Vector3(0.52, 0, -0.55)
	var r0 := Vector3(-0.52, 1, 0)
	var r1 := Vector3(0.52, 1, 0)
	_face(st, a1, r1, r0, a0, tc)
	_face(st, b0, r0, r1, b1, tc * 0.9)
	for tri in [[a0, r0, b0], [b1, r1, a1]]:
		for p in tri:
			st.set_color(tc * 0.8)
			st.add_vertex(p)
	meshes["roof"] = _finish(st)
	# Post for guard rails.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 0.25, 0), Vector3(0.07, 0.6, 0.07), Color(0.5, 0.5, 0.52))
	meshes["post"] = _finish(st)
	# Street lamp: pole and an arm reaching over the road along +X, glowing head.
	var iron := Color(0.12, 0.12, 0.13)
	var lamp := ArrayMesh.new()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 3.0, 0), Vector3(0.1, 3.0, 0.1), iron)
	_box(st, Vector3(1.0, 6.0, 0), Vector3(1.0, 0.05, 0.05), iron)
	st.generate_normals()
	st.commit(lamp)
	lamp.surface_set_material(0, _material("vertex"))
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(1.9, 5.85, 0), Vector3(0.4, 0.12, 0.25), Color.WHITE, true)
	st.generate_normals()
	st.commit(lamp)
	lamp.surface_set_material(1, _material("glow"))
	meshes["lamp"] = lamp
	# Floodlight tower; the lamp panel faces -Z.
	var tower := ArrayMesh.new()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 13.0, 0), Vector3(0.35, 13.0, 0.35), Color(0.45, 0.45, 0.48))
	_box(st, Vector3(0, 26.5, 0.1), Vector3(3.4, 1.9, 0.15), Color(0.3, 0.3, 0.32))
	st.generate_normals()
	st.commit(tower)
	tower.surface_set_material(0, _material("vertex"))
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 26.5, -0.1), Vector3(3.2, 1.7, 0.1), Color.WHITE, true)
	st.generate_normals()
	st.commit(tower)
	tower.surface_set_material(1, _material("glow"))
	meshes["lamp_tower"] = tower


func _material(key: String) -> Material:
	if mats.has(key):
		return mats[key]
	var m: Material
	match key:
		"building":
			var sm := ShaderMaterial.new()
			sm.shader = BUILDING_SHADER
			sm.set_shader_parameter("night", 1.0 if d.is_night else 0.0)
			m = sm
		"far":
			# Distant peaks skip depth fog, which would wash them into the sky;
			# their colours carry the haze instead.
			var fm := StandardMaterial3D.new()
			fm.vertex_color_use_as_albedo = true
			fm.roughness = 1.0
			fm.disable_fog = true
			m = fm
		"glow":
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(1.0, 0.85, 0.6)
			gm.emission_enabled = true
			gm.emission = Color(1.0, 0.8, 0.5)
			gm.emission_energy_multiplier = 4.0
			m = gm
		_:
			var vm := StandardMaterial3D.new()
			vm.vertex_color_use_as_albedo = true
			vm.roughness = 0.95
			m = vm
	mats[key] = m
	return m


## Queues one instance; instances are grouped per mesh and per 250 m cell.
func _add(key: String, xf: Transform3D, col := Color.WHITE, custom := Color(0, 0, 0, 0), mat_key := "") -> void:
	var cell := Vector2i(floori(xf.origin.x / CELL), floori(xf.origin.z / CELL))
	var bk := "%s|%s|%d|%d" % [key, mat_key, cell.x, cell.y]
	if not batches.has(bk):
		batches[bk] = {"mesh": key, "mat": mat_key if mat_key != "" else "vertex", "xf": [], "col": [], "cus": []}
	batches[bk]["xf"].append(xf)
	batches[bk]["col"].append(col)
	batches[bk]["cus"].append(custom)


func _flush() -> void:
	for bk in batches:
		var bt: Dictionary = batches[bk]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = meshes[bt["mesh"]]
		mm.instance_count = bt["xf"].size()
		for k in mm.instance_count:
			mm.set_instance_transform(k, bt["xf"][k])
			mm.set_instance_color(k, bt["col"][k])
			mm.set_instance_custom_data(k, bt["cus"][k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if bt["mat"] != "own":
			mmi.material_override = _material(bt["mat"])
		root.add_child(mmi)


static func _upright(pos: Vector3, yaw: float, s: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(s), pos)


## Scatters trees or rocks on one side's land between lateral lo and the land's reach.
func _scatter_side(side: int, key: String, every: int, per: int, lo: float, size: Vector2, tint: Color,
		reach_cap := 1000.0, sink := 0.2) -> void:
	var n := b.ring_frames.size()
	for i in range(rng.randi_range(0, every - 1), n, every):
		if b.ring_skipped[i] == 1:
			continue
		var hi := minf(_land_reach(i, side), reach_cap)
		if hi <= lo:
			continue
		for k in per:
			var lat := rng.randf_range(lo, hi)
			var p := _land_point(i, side, lat)
			var s := rng.randf_range(size.x, size.y)
			_add(key, _upright(p + Vector3.DOWN * sink, rng.randf() * TAU, Vector3.ONE * s),
				tint * rng.randf_range(0.8, 1.15))


func _scatter_interior(key: String, count: int, size: Vector2, tint: Color, clearance: float) -> void:
	for k in count:
		var p := _interior_point()
		if p.x == INF or not _clear_of_road(p, clearance):
			continue
		var s := rng.randf_range(size.x, size.y)
		_add(key, _upright(p + Vector3.DOWN * 0.2, rng.randf() * TAU, Vector3.ONE * s), tint * rng.randf_range(0.8, 1.15))


func _far_ring(key: String, count: int, dist: Vector2, height: Vector2, radius: Vector2, base_y: float,
		tint: Color, mat_key := "") -> void:
	var c := _centre()
	var ext := _extent()
	for k in count:
		var a := TAU * (k + rng.randf()) / count
		var dd := ext + rng.randf_range(dist.x, dist.y)
		var p := Vector3(c.x + cos(a) * dd, base_y, c.z + sin(a) * dd)
		var rr := rng.randf_range(radius.x, radius.y)
		_add(key, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(
			Vector3(rr, rng.randf_range(height.x, height.y), rr * rng.randf_range(0.7, 1.2))), p), tint, Color(), mat_key)


func _rail_posts() -> void:
	var n := b.ring_frames.size()
	for side: int in [-1, 1]:
		var style: int = d.wall_left if side < 0 else d.wall_right
		if style != TrackDef.WallStyle.GUARD_RAIL:
			continue
		for i in range(0, n, 2):
			if not b.wall_allowed(i, side):
				continue
			var f := b.ring_frames[i]
			var p := f.origin + f.basis.x * side * (b.edge_lateral(i, side) + 0.12)
			_add("post", Transform3D(Basis(Vector3.UP, atan2(f.basis.x.x, f.basis.x.z)), p))


# --- Themes ---------------------------------------------------------------

func _alpine() -> void:
	var out := -inside_side
	_scatter_side(out, "pine", 2, 2, 3.5, Vector2(0.8, 1.5), Color.WHITE)
	_scatter_side(inside_side, "pine", 2, 1, 6.0, Vector2(0.9, 1.6), Color.WHITE)
	_scatter_side(inside_side, "rock", 6, 1, 6.0, Vector2(1.0, 2.6), Color(0.95, 0.92, 0.9), 1000.0, 0.4)
	_scatter_side(out, "rock", 7, 1, 3.0, Vector2(1.0, 2.5), Color(0.9, 0.9, 0.95))
	_scatter_interior("pine", 1400, Vector2(0.9, 1.7), Color.WHITE, 14.0)
	# Valley forest below the road on the outside.
	var c := _centre()
	var ext := _extent()
	for k in 2200:
		var a := rng.randf() * TAU
		var dd := sqrt(rng.randf()) * (ext + 450.0)
		var p := Vector3(c.x + cos(a) * dd, d.floor_y - 0.8, c.z + sin(a) * dd)
		if not _clear_of_road(p, 16.0):
			continue
		_add("pine", _upright(p, rng.randf() * TAU, Vector3.ONE * rng.randf_range(1.0, 1.9)),
			Color.WHITE * rng.randf_range(0.75, 1.05))
	_far_ring("mountain", 30, Vector2(900, 2400), Vector2(650, 1300), Vector2(380, 650), d.floor_y - 20.0,
		Color(1, 1, 1), "far")


func _coast() -> void:
	var out := -inside_side
	_scatter_side(inside_side, "cypress", 3, 1, 6.0, Vector2(0.8, 1.3), Color.WHITE)
	_scatter_side(inside_side, "umbrella", 5, 1, 8.0, Vector2(0.9, 1.3), Color.WHITE)
	_scatter_side(out, "cypress", 11, 1, 3.0, Vector2(0.6, 0.9), Color.WHITE, 6.0)
	_scatter_side(out, "rock", 2, 2, 10.0, Vector2(2.0, 5.0), d.rock_color * 1.5, 1000.0, 0.0)
	_scatter_interior("cypress", 500, Vector2(0.8, 1.4), Color.WHITE, 14.0)
	_scatter_interior("umbrella", 350, Vector2(0.8, 1.3), Color.WHITE, 14.0)
	# Village houses on the hillside inside the loop.
	var house_cols := [Color(0.93, 0.9, 0.82), Color(0.95, 0.82, 0.7), Color(0.9, 0.75, 0.62), Color(0.97, 0.95, 0.9)]
	for k in 160:
		var p := _interior_point()
		if p.x == INF or not _clear_of_road(p, 16.0):
			continue
		_house(p, rng.randf() * TAU, Vector3(rng.randf_range(7, 12), rng.randf_range(5, 9), rng.randf_range(6, 9)),
			house_cols[k % house_cols.size()], true)
	# Sea and islands.
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(14000, 14000)
	sea.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.06, 0.13, 0.26)
	sm.roughness = 0.12
	sm.metallic_specular = 0.8
	sea.material_override = sm
	var c := _centre()
	sea.position = Vector3(c.x, d.floor_y + 3.0, c.z)
	root.add_child(sea)
	_far_ring("headland", 14, Vector2(500, 1900), Vector2(140, 420), Vector2(300, 700), d.floor_y - 5.0, Color.WHITE)


## Building footprint as a 2D box (x, z corners), grown by half the gap kept between blocks.
static func _footprint(p: Vector3, basis: Basis, size: Vector3) -> PackedVector2Array:
	var c := Vector2(p.x, p.z)
	var ax := Vector2(basis.x.x, basis.x.z).normalized() * (size.x + FOOT_GAP) * 0.5
	var az := Vector2(basis.z.x, basis.z.z).normalized() * (size.z + FOOT_GAP) * 0.5
	return PackedVector2Array([c - ax - az, c + ax - az, c + ax + az, c - ax + az])


## Reserves a footprint if it overlaps no building placed so far. Blocks that
## overlap would show each other's walls through, flickering, so they are refused.
func _claim(poly: PackedVector2Array) -> bool:
	var lo := poly[0]
	var hi := poly[0]
	for q in poly:
		lo = lo.min(q)
		hi = hi.max(q)
	var c0 := Vector2i(floori(lo.x / FOOT_CELL), floori(lo.y / FOOT_CELL))
	var c1 := Vector2i(floori(hi.x / FOOT_CELL), floori(hi.y / FOOT_CELL))
	for cx in range(c0.x, c1.x + 1):
		for cz in range(c0.y, c1.y + 1):
			for other: PackedVector2Array in footprints.get(Vector2i(cx, cz), []):
				if not Geometry2D.intersect_polygons(poly, other).is_empty():
					return false
	for cx in range(c0.x, c1.x + 1):
		for cz in range(c0.y, c1.y + 1):
			var cell := Vector2i(cx, cz)
			if not footprints.has(cell):
				footprints[cell] = []
			footprints[cell].append(poly)
	return true


## Places a building (and roof) unless its footprint would overlap another one.
func _house(p: Vector3, yaw: float, size: Vector3, col: Color, roof: bool) -> bool:
	var basis := Basis(Vector3.UP, yaw)
	# A roof overhangs its walls a little.
	var foot := Vector3(size.x * 1.04, size.y, size.z * 1.1) if roof else size
	if not _claim(_footprint(p, basis, foot)):
		return false
	# Scaled along the block's own axes, so its footprint is the rotated box claimed above.
	_add("building", Transform3D(basis.scaled_local(size), p), col,
		Color(size.x, size.y, size.z, rng.randf() * 100.0), "building")
	if roof:
		_add("roof", Transform3D(basis.scaled_local(Vector3(size.x, size.y * 0.3 + 1.0, size.z)), p + Vector3.UP * size.y), Color.WHITE)
	return true


func _town() -> void:
	var palette := [Color(0.78, 0.62, 0.42), Color(0.72, 0.66, 0.56), Color(0.66, 0.5, 0.42),
		Color(0.6, 0.6, 0.62), Color(0.8, 0.72, 0.58), Color(0.55, 0.45, 0.38)]
	var n := b.ring_frames.size()
	# Setbacks step through a fixed pattern, so neighbouring facades never share a plane.
	var setbacks := [0.0, 0.45, 0.2, 0.65]
	var placed := 0
	for side: int in [-1, 1]:
		for row in 2:
			var off := rng.randf_range(0.0, 10.0)
			while off < b.length - 8.0:
				var w := rng.randf_range(9.0, 16.0)
				var depth := rng.randf_range(10.0, 14.0)
				var h := rng.randf_range(8.0, 15.0) + row * rng.randf_range(2.0, 8.0)
				var i := int(off / b.length * n) % n
				var f := b.frame_at(off + w * 0.5)
				var hout := _flat(f.basis.x) * side
				var edge := b.edge_lateral(i, side)
				var lat: float = edge + 4.6 + setbacks[placed % setbacks.size()] + depth * 0.5 + row * (depth + 4.0)
				var p := f.origin + hout * lat + Vector3.UP * 0.16
				var ok := b.ring_skipped[i] == 0 and lat + depth * 0.5 < _land_reach(i, side) + edge
				ok = ok and b.distance_to_other_road(p, off, 2.0 * lat + 30.0, 32.0) > b.half_total + b.max_runoff + maxf(w, depth) * 0.75 + 4.0
				if ok and (row == 0 or rng.randf() < 0.7):
					var basis := Basis(_flat(-f.basis.z) * side, Vector3.UP, hout)
					if not _claim(_footprint(p, basis, Vector3(w, h, depth))):
						# Blocks crowd together on the inside of bends: shift along and try again.
						off += 2.0
						continue
					placed += 1
					_add("building", Transform3D(basis.scaled_local(Vector3(w, h, depth)), p),
						palette[rng.randi_range(0, palette.size() - 1)], Color(w, h, depth, rng.randf() * 100.0), "building")
				off += w + rng.randf_range(0.2, 1.8)
	# Street lamps; the road shader lights the asphalt under each one.
	var count := int(b.length / LAMP_SPACING)
	for k in count:
		var side := -1 if k % 2 == 0 else 1
		var f := b.frame_at(k * LAMP_SPACING)
		var i := int(k * LAMP_SPACING / b.length * n) % n
		if b.ring_skipped[i] == 1:
			continue
		var x := -_flat(f.basis.x) * side
		var p := f.origin + f.basis.x * side * (b.edge_lateral(i, side) + 0.8) + Vector3.UP * 0.16
		_add("lamp", Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), p), Color.WHITE, Color(), "own")
	# Old town blocks and a few bell towers inside the loop.
	for k in 260:
		var p := _interior_point()
		if p.x == INF:
			continue
		var size := Vector3(rng.randf_range(10, 18), rng.randf_range(9, 18), rng.randf_range(10, 16))
		if not _clear_of_road(p, b.half_total + b.max_runoff + size.length() * 0.5 + 3.0):
			continue
		_house(p + Vector3.DOWN * 0.1, rng.randf() * TAU, size, palette[k % palette.size()], false)
	for k in 3:
		var p := _interior_point()
		if p.x != INF and _clear_of_road(p, 30.0):
			_house(p, rng.randf() * TAU, Vector3(7, 34, 7), Color(0.7, 0.62, 0.5), true)
	_scatter_interior("umbrella", 80, Vector2(0.7, 1.0), Color(1.1, 1.2, 1.0), 14.0)
	_far_ring("headland", 12, Vector2(700, 1800), Vector2(120, 300), Vector2(400, 800), d.floor_y - 5.0,
		Color(0.5, 0.5, 0.6))


func _arena() -> void:
	# Infield and run-off: solid dirt ground under the whole arena.
	var body := StaticBody3D.new()
	body.name = "Infield"
	body.add_to_group("Dirt")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1200, 1, 1200)
	cs.shape = box
	var c := _centre()
	cs.position = Vector3(c.x, -0.6, c.z)
	body.add_child(cs)
	root.add_child(body)
	var ext := _extent()
	# Grandstands facing the arena from all sides.
	var stand_cols := [Color(0.7, 0.15, 0.12), Color(0.15, 0.25, 0.6), Color(0.85, 0.75, 0.2)]
	var stands := 10
	for k in stands:
		var a := TAU * k / stands
		var dir := Vector3(cos(a), 0, sin(a))
		var p := c + dir * (ext + 34.0)
		p.y = 0.0
		var basis := Basis(Vector3.UP, atan2(dir.x, dir.z))
		# Stepped rows, each a box from the ground up, further out and higher.
		for row in 6:
			var rp := p + basis * Vector3(0, 0, row * 1.6)
			var size := Vector3(46, 0.9 * (row + 1), 1.6)
			var col: Color = stand_cols[k % 3] if row % 2 == 0 else Color(0.5, 0.5, 0.52)
			_add("building", Transform3D(basis.scaled(size), rp), col)
		# Floodlight tower behind every other stand.
		if k % 2 == 0:
			var tp := p + dir * 14.0
			_add("lamp_tower", Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), tp), Color.WHITE, Color(), "own")
	_far_ring("headland", 10, Vector2(600, 1500), Vector2(80, 220), Vector2(300, 600), -5.0, Color(0.45, 0.4, 0.42))


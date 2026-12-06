class_name TrackBuilder
extends Node3D
## Builds a whole venue from one TrackDef when it enters the tree: road and
## its collision, walls, checkpoints, start line and grid, sky and scenery.
## Everything follows a single closed Curve3D. Race code uses the public
## methods at the top to place cars and to track their progress.

signal built

## Road rings are this far apart along the centreline, metres.
const RING_STEP := 2.0
## Offset lookup table spacing, metres.
const SAMPLE_STEP := 1.0
const RINGS_PER_CHUNK := 50
const CHECKPOINT_SPACING := 100.0
const GRID_SLOTS := 6
## Distance from the start line to the first slot, and between slots along the road.
const GRID_FIRST := 6.0
const GRID_GAP := 8.0
const GRID_LATERAL := 2.6
const SLOT_LIFT := 0.05
const SHOULDER_DROP := 0.08
## Raised kerb: top height above the road, and the width of the ramp on each side of it.
const KERB_HEIGHT := 0.05
const KERB_RAMP := 0.25
## Kerb toes sit this far above the asphalt so the two surfaces never fight.
const KERB_LIFT := 0.004
## Wall collider: thickness, and how far it reaches below the road and above the wall top.
const WALL_THICK := 0.6
const WALL_SINK := 0.3

## Racing line: how far ahead the AI aims through a bend, and the window the
## line is smoothed over, metres.
const RACING_LOOK := 24.0
const RACING_SMOOTH := 16.0

const ROAD_SHADER := preload("res://tracks/road.gdshader")

@export var def: TrackDef
## Multiplier on roadside dressing: trees, rocks, posts, signs and fences.
## Lower it to win back frame time on slow GPUs.
@export_range(0.0, 2.0, 0.05) var scenery_density := 1.0

var curve: Curve3D
var length := 0.0
var is_arena := false
var start_offset := 0.0

## Lateral distance from the centreline to the edge of asphalt, kerb and shoulder.
var half_road := 5.5
var half_kerb := 6.4
var half_total := 7.9

## Widest run-off anywhere on the lap, metres.
var max_runoff := 0.0

var ring_frames: Array[Transform3D] = []
var ring_offsets := PackedFloat32Array()
## Per side (0 left, 1 right): run-off width and raised-kerb height per ring.
var ring_runoff := [PackedFloat32Array(), PackedFloat32Array()]
var ring_kerb := [PackedFloat32Array(), PackedFloat32Array()]
## Rings left out of the swept road (the arena crossing plate replaces them).
var ring_skipped := PackedByteArray()
var crossing_centres := PackedVector3Array()
var materials := {}

var _samples := PackedVector3Array()
var _sample_step := SAMPLE_STEP
## Control points sorted by their offset along the centreline.
var _pt_offsets := PackedFloat32Array()
var _pt_index := PackedInt32Array()
var _tilt_values := PackedFloat32Array()
var _crossing_offsets := PackedFloat32Array()
var _checkpoints: Array[Area3D] = []
var _grid: Array[Transform3D] = []
var _hash := {}
const HASH_CELL := 16.0


func _ready() -> void:
	if def != null:
		build()


# --- Public API -----------------------------------------------------------

## Six start slots behind the line, a few cm above the road, -Z facing the race direction.
func get_grid_transforms() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for t in _grid:
		out.append(global_transform * t)
	return out


## Checkpoint areas in race order; the first one sits on the start/finish line.
func get_checkpoints() -> Array[Area3D]:
	return _checkpoints.duplicate()


func get_start_offset() -> float:
	return start_offset


## Distance along the centreline nearest to world_pos. With last_offset >= 0 only
## the stretch within window metres of last_offset is searched, so progress never
## jumps to another part of the track (the figure-8 crossing, close hairpins).
## A negative last_offset does a global search; use it only on spawn and reset.
func closest_offset(world_pos: Vector3, last_offset: float, window := 30.0) -> float:
	var p := to_local(world_pos)
	if last_offset < 0.0:
		return wrapf(curve.get_closest_offset(p), 0.0, length)
	var n := _samples.size()
	var i0 := int(round(wrapf(last_offset, 0.0, length) / _sample_step))
	var r := int(ceil(window / _sample_step))
	var best := i0
	var best_d := INF
	for k in range(i0 - r, i0 + r + 1):
		var d := _samples[posmod(k, n)].distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = k
	var result := float(best)
	best_d = INF
	for k in [best - 1, best]:
		var a := _samples[posmod(k, n)]
		var b := _samples[posmod(k + 1, n)]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var d := (a + ab * t).distance_squared_to(p)
		if d < best_d:
			best_d = d
			result = k + t
	return wrapf(result * _sample_step, 0.0, length)


## Road-surface point on the centreline at offset, upright on the road and
## facing the race direction (-Z forward, +X right).
func sample_transform(offset: float) -> Transform3D:
	return global_transform * frame_at(offset)


## Offsets where the figure-8 passes its crossing (one per branch). Empty on circuits.
func get_crossing_offsets() -> PackedFloat32Array:
	return _crossing_offsets


func get_ring_frames() -> Array[Transform3D]:
	return ring_frames


# --- Build ----------------------------------------------------------------

func build() -> void:
	is_arena = def.is_arena
	half_road = def.road_width * 0.5
	half_kerb = half_road + def.kerb_width
	half_total = half_kerb + def.shoulder_width
	_make_curve()
	start_offset = wrapf(def.start_offset, 0.0, length)
	_make_rings()
	if is_arena:
		_find_crossings()
	_make_materials()
	_build_road()
	_build_runoff()
	_build_kerbs()
	_build_walls()
	if not is_arena:
		_build_checkpoints()
	_build_start()
	_build_environment()
	TrackScenery.build(self)
	built.emit()


func _make_curve() -> void:
	curve = Curve3D.new()
	curve.bake_interval = 0.5
	curve.up_vector_enabled = false
	for i in def.points.size():
		var hin := def.handles_in[i] if i < def.handles_in.size() else Vector3.ZERO
		var hout := def.handles_out[i] if i < def.handles_out.size() else Vector3.ZERO
		curve.add_point(def.points[i], hin, hout)
	curve.closed = true
	length = curve.get_baked_length()
	var pairs := []
	_tilt_values.resize(def.points.size())
	for i in def.points.size():
		var tilt := deg_to_rad(def.tilt_degrees[i]) if i < def.tilt_degrees.size() else 0.0
		curve.set_point_tilt(i, tilt)
		_tilt_values[i] = tilt
		pairs.append([wrapf(curve.get_closest_offset(def.points[i]), 0.0, length), i])
	pairs.sort_custom(func(a, b): return a[0] < b[0])
	for p in pairs:
		_pt_offsets.append(p[0])
		_pt_index.append(p[1])
	for w in def.runoff_left + def.runoff_right:
		max_runoff = maxf(max_runoff, w)
	var n := maxi(8, int(round(length / SAMPLE_STEP)))
	_sample_step = length / n
	_samples.resize(n)
	for i in n:
		_samples[i] = curve.sample_baked(i * _sample_step, true)


func _tilt_at(offset: float) -> float:
	return _point_lerp(_tilt_values, offset)


## Value at an offset, eased between the per-point values of the control points
## either side of it. Missing values count as zero.
func _point_lerp(values: PackedFloat32Array, offset: float) -> float:
	var n := _pt_offsets.size()
	if n == 0 or values.is_empty():
		return 0.0
	var o := wrapf(offset, 0.0, length)
	var j := n - 1
	for k in n:
		if _pt_offsets[k] > o:
			j = k - 1
			break
	var a_off := _pt_offsets[j] if j >= 0 else _pt_offsets[n - 1] - length
	var a_val := _value(values, _pt_index[j if j >= 0 else n - 1])
	var nj := j + 1
	var b_off := _pt_offsets[nj] if nj < n else _pt_offsets[0] + length
	var b_val := _value(values, _pt_index[nj if nj < n else 0])
	var t := clampf((o - a_off) / maxf(b_off - a_off, 0.01), 0.0, 1.0)
	return lerpf(a_val, b_val, smoothstep(0.0, 1.0, t))


static func _value(values: PackedFloat32Array, i: int) -> float:
	return values[i] if i < values.size() else 0.0


## Control point nearest to an offset along the centreline.
func _nearest_point(offset: float) -> int:
	var best := 0
	var best_d := INF
	for k in _pt_offsets.size():
		var dd := absf(wrapf(_pt_offsets[k] - offset, -length * 0.5, length * 0.5))
		if dd < best_d:
			best_d = dd
			best = _pt_index[k]
	return best


## Run-off width beside ring i on a side (-1 left, 1 right), metres.
func runoff_width(i: int, side: int) -> float:
	return ring_runoff[0 if side < 0 else 1][i]


## Lateral distance from the centreline to the wall foot beside ring i: road,
## kerb, shoulder and run-off.
func edge_lateral(i: int, side: int) -> float:
	return half_total + runoff_width(i, side)


## Same as edge_lateral, at any offset along the centreline.
func edge_lateral_at(offset: float, side: int) -> float:
	return half_total + _point_lerp(def.runoff_left if side < 0 else def.runoff_right, offset)


## Height of the raised kerb top at ring i on a side; zero where there is no kerb.
func kerb_height(i: int, side: int) -> float:
	return ring_kerb[0 if side < 0 else 1][i]


## Local frame on the road surface: origin on the centreline, -Z forward, +X right,
## +Y up rolled by the banking.
func frame_at(offset: float) -> Transform3D:
	var o := wrapf(offset, 0.0, length)
	var p := curve.sample_baked(o, true)
	var f := (curve.sample_baked(wrapf(o + 0.75, 0.0, length), true)
		- curve.sample_baked(wrapf(o - 0.75, 0.0, length), true)).normalized()
	var r := f.cross(Vector3.UP).normalized()
	var u := r.cross(f)
	var tilt := _tilt_at(o)
	if tilt != 0.0:
		r = r.rotated(f, tilt)
		u = u.rotated(f, tilt)
	return Transform3D(Basis(r, u, -f), p)


func _make_rings() -> void:
	var n := maxi(8, int(round(length / RING_STEP)))
	ring_frames.resize(n)
	ring_offsets.resize(n)
	ring_skipped.resize(n)
	for i in n:
		var o := length * i / n
		ring_offsets[i] = o
		ring_frames[i] = frame_at(o)
		ring_skipped[i] = 0
		var c := Vector2i(floori(ring_frames[i].origin.x / HASH_CELL), floori(ring_frames[i].origin.z / HASH_CELL))
		if not _hash.has(c):
			_hash[c] = PackedInt32Array()
		_hash[c].append(i)
	# Run-off eases between points; a kerb follows the flag of the nearest point
	# and ramps up from zero over one ring where a kerb run starts or ends.
	for si in 2:
		var widths: PackedFloat32Array = def.runoff_left if si == 0 else def.runoff_right
		var bit := TrackDef.KERB_LEFT if si == 0 else TrackDef.KERB_RIGHT
		var on := PackedByteArray()
		on.resize(n)
		ring_runoff[si].resize(n)
		ring_kerb[si].resize(n)
		for i in n:
			ring_runoff[si][i] = _point_lerp(widths, ring_offsets[i])
			var p := _nearest_point(ring_offsets[i])
			on[i] = 1 if p < def.kerb_flags.size() and def.kerb_flags[p] & bit else 0
		for i in n:
			var full := on[i] == 1 and on[(i + 1) % n] == 1 and on[(i - 1 + n) % n] == 1
			ring_kerb[si][i] = KERB_HEIGHT if full else 0.0


## Horizontal distance from p to the nearest centreline ring that lies more than
## exclude metres along the track from own_offset. Rings further than radius
## away may be missed (the result is then INF or larger than radius).
func distance_to_other_road(p: Vector3, own_offset: float, exclude: float, radius := HASH_CELL) -> float:
	var best := INF
	var cx := floori(p.x / HASH_CELL)
	var cz := floori(p.z / HASH_CELL)
	var reach := int(ceil(radius / HASH_CELL))
	for dx in range(-reach, reach + 1):
		for dz in range(-reach, reach + 1):
			var cell = _hash.get(Vector2i(cx + dx, cz + dz))
			if cell == null:
				continue
			for j in cell:
				if absf(wrapf(ring_offsets[j] - own_offset, -length * 0.5, length * 0.5)) < exclude:
					continue
				var q := ring_frames[j].origin
				best = minf(best, Vector2(q.x - p.x, q.z - p.z).length())
	return best


## The figure-8 crosses itself once: find both offsets and leave the rings around
## them out of the swept road so one flat plate can cover the crossing.
func _find_crossings() -> void:
	var n := ring_frames.size()
	var min_gap := int(60.0 / RING_STEP)
	var best_d := INF
	var bi := -1
	var bj := -1
	for i in n:
		var pi := ring_frames[i].origin
		for j in range(i + min_gap, n):
			if n - (j - i) < min_gap:
				continue
			var pj := ring_frames[j].origin
			var d := Vector2(pi.x - pj.x, pi.z - pj.z).length()
			if d < best_d and absf(pi.y - pj.y) < 1.0:
				best_d = d
				bi = i
				bj = j
	if bi < 0 or best_d > RING_STEP * 2.0:
		return
	var oa := _refine_crossing(ring_offsets[bi], ring_offsets[bj])
	var ob := _refine_crossing(oa.y, oa.x)
	_crossing_offsets = PackedFloat32Array([ob.y, ob.x])
	var ta := -frame_at(_crossing_offsets[0]).basis.z
	var tb := -frame_at(_crossing_offsets[1]).basis.z
	var sin_angle := clampf(absf(ta.cross(tb).y), 0.3, 1.0)
	var clear := half_total / sin_angle + 0.5
	var centre := (frame_at(_crossing_offsets[0]).origin + frame_at(_crossing_offsets[1]).origin) * 0.5
	crossing_centres.append(centre)
	for i in n:
		for c in _crossing_offsets:
			if absf(wrapf(ring_offsets[i] - c, -length * 0.5, length * 0.5)) < clear:
				ring_skipped[i] = 1


## Given rough offsets on two branches, returns (a, b) where b is the point on the
## second branch nearest to a's point, searched within 10 m.
func _refine_crossing(a: float, b: float) -> Vector2:
	var pa := frame_at(a).origin
	var best := b
	var best_d := INF
	var o := b - 10.0
	while o <= b + 10.0:
		var q := frame_at(o).origin
		var d := Vector2(q.x - pa.x, q.z - pa.z).length()
		if d < best_d:
			best_d = d
			best = o
		o += 0.1
	return Vector2(a, wrapf(best, 0.0, length))


func _make_materials() -> void:
	var road := ShaderMaterial.new()
	road.shader = ROAD_SHADER
	road.set_shader_parameter("asphalt_color", def.asphalt_color)
	road.set_shader_parameter("shoulder_color", def.shoulder_color)
	road.set_shader_parameter("half_road", half_road)
	road.set_shader_parameter("half_kerb", half_kerb)
	road.set_shader_parameter("striped_kerbs", def.kerbs_striped)
	road.set_shader_parameter("centre_line", not is_arena)
	road.set_shader_parameter("dash_period", length / maxf(1.0, round(length / 9.0)))
	road.set_shader_parameter("lamp_color", Color(1.0, 0.72, 0.4))
	road.set_shader_parameter("surface_variant", def.road_variant)
	materials["road"] = road
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	materials["noise"] = tex
	materials["land"] = _vertex_material(tex, 0.08)
	materials["wall"] = _vertex_material(tex, 0.35)
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.metallic = 0.6
	metal.roughness = 0.35
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	materials["metal"] = metal
	var plain := StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.roughness = 0.9
	materials["plain"] = plain


## Vertex-coloured material with a world-space noise detail texture.
func _vertex_material(tex: Texture2D, scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.roughness = 1.0
	return m


# --- Road -----------------------------------------------------------------

func _road_section() -> Array:
	var xs := [-half_total, -half_kerb, -half_road, 0.0, half_road, half_kerb, half_total]
	var ys := [-SHOULDER_DROP, 0.0, 0.0, 0.0, 0.0, 0.0, -SHOULDER_DROP]
	return [xs, ys]


func _build_road() -> void:
	var road_root := Node3D.new()
	road_root.name = "Road"
	add_child(road_root)
	var body := StaticBody3D.new()
	body.name = "RoadBody"
	body.add_to_group("Road")
	add_child(body)
	var sec := _road_section()
	var xs: Array = sec[0]
	var ys: Array = sec[1]
	var light := _lamp_light_per_ring()
	var line := racing_line_per_ring()
	var n := ring_frames.size()
	var start := 0
	while start < n:
		var end := mini(start + RINGS_PER_CHUNK, n)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var verts := 0
		var prev_base := -1
		for i in range(start, end + 1):
			var ri := i % n
			var has_next := i < end
			if ring_skipped[ri] == 1:
				prev_base = -1
				continue
			var f := ring_frames[ri]
			var along := length * i / n
			var base := verts
			for k in xs.size():
				st.set_normal(f.basis.y)
				st.set_uv(Vector2(xs[k], along))
				st.set_uv2(Vector2(light[ri], line[ri]))
				st.add_vertex(f.origin + f.basis.x * xs[k] + f.basis.y * ys[k])
				verts += 1
			if prev_base >= 0:
				for k in xs.size() - 1:
					_quad(st, prev_base + k, prev_base + k + 1, base + k, base + k + 1)
			prev_base = base
			if not has_next:
				break
		if verts > 0:
			var mesh := st.commit()
			if mesh.get_surface_count() > 0:
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.material_override = materials["road"]
				road_root.add_child(mi)
				var cs := CollisionShape3D.new()
				cs.shape = mesh.create_trimesh_shape()
				body.add_child(cs)
		start = end
	if is_arena and not _crossing_offsets.is_empty():
		_build_crossing_plate(road_root, body)


## Two triangles between ring a (a0 left, a1 right) and the next ring b, facing up.
func _quad(st: SurfaceTool, a0: int, a1: int, b0: int, b1: int) -> void:
	st.add_index(a0)
	st.add_index(b0)
	st.add_index(b1)
	st.add_index(a0)
	st.add_index(b1)
	st.add_index(a1)


## One flat plate over the figure-8 crossing, bounded by the end rings of both branches.
func _build_crossing_plate(road_root: Node3D, body: StaticBody3D) -> void:
	var centre := crossing_centres[0]
	var n := ring_frames.size()
	var rim := []
	for i in n:
		if ring_skipped[i] == 1:
			continue
		if ring_skipped[(i + 1) % n] == 1 or ring_skipped[(i - 1 + n) % n] == 1:
			var f := ring_frames[i]
			rim.append(f.origin - f.basis.x * half_total + f.basis.y * -SHOULDER_DROP)
			rim.append(f.origin - f.basis.x * half_kerb)
			rim.append(f.origin + f.basis.x * half_kerb)
			rim.append(f.origin + f.basis.x * half_total + f.basis.y * -SHOULDER_DROP)
	rim.sort_custom(func(a, b): return atan2(a.z - centre.z, a.x - centre.x) < atan2(b.z - centre.z, b.x - centre.x))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(half_road * 0.5, 0.0))
	st.set_uv2(Vector2.ZERO)
	st.add_vertex(centre)
	for p in rim:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(half_road * 0.5, 0.0))
		st.set_uv2(Vector2.ZERO)
		st.add_vertex(p)
	# Rim runs by ascending angle in XZ, which is clockwise seen from above: front face up.
	for k in rim.size():
		st.add_index(0)
		st.add_index(1 + k)
		st.add_index(1 + (k + 1) % rim.size())
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "CrossingPlate"
	mi.mesh = mesh
	mi.material_override = materials["road"]
	road_root.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)


## Lateral offset of the racing line from the centreline per ring, metres (+ right).
## The AI steers at a point on the centreline some way ahead, so through a bend
## it runs on the inside by roughly the sagitta of its look-ahead chord; the
## road shader darkens the asphalt along that line.
func racing_line_per_ring() -> PackedFloat32Array:
	var n := ring_frames.size()
	var raw := PackedFloat32Array()
	raw.resize(n)
	var reach := 5
	for i in n:
		var fp := -ring_frames[(i - reach + n) % n].basis.z
		var fn := -ring_frames[(i + reach) % n].basis.z
		var ang := Vector2(fp.x, fp.z).angle_to(Vector2(fn.x, fn.z))
		# Curvature over the 2 * reach rings between the two tangents; positive turns right.
		var curv := ang / (2.0 * reach * RING_STEP)
		raw[i] = RACING_LOOK * RACING_LOOK * 0.5 * curv
	var out := PackedFloat32Array()
	out.resize(n)
	var limit := maxf(0.0, half_road - 1.6)
	var win := int(RACING_SMOOTH / RING_STEP)
	for i in n:
		var sum := 0.0
		for k in range(-win, win + 1):
			sum += raw[(i + k + n) % n]
		out[i] = clampf(sum / (2 * win + 1), -limit, limit)
	return out


## Night venues light the road under each street lamp; the scenery places lamps
## at the same offsets.
func _lamp_light_per_ring() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(ring_frames.size())
	out.fill(0.0)
	if not def.is_night:
		return out
	var spacing := TrackScenery.LAMP_SPACING
	for i in ring_frames.size():
		var d := fposmod(ring_offsets[i], spacing)
		d = minf(d, spacing - d)
		out[i] = exp(-d * d / 28.0)
	return out


# --- Run-off and kerbs ----------------------------------------------------

## Grass or dirt strips from the shoulder edge out to the walls, level with the
## road edge, with their own collider so wheels feel the softer surface.
func _build_runoff() -> void:
	if max_runoff <= 0.0:
		return
	var root := Node3D.new()
	root.name = "Runoff"
	add_child(root)
	var body := StaticBody3D.new()
	body.name = "RunoffBody"
	body.add_to_group(def.runoff_group)
	add_child(body)
	var col := def.land_color if def.runoff_group == "Grass" else def.shoulder_color
	var n := ring_frames.size()
	for side: int in [-1, 1]:
		# One collider per side for the whole lap, so wheels meet no seam between shapes.
		var faces := PackedVector3Array()
		var start := 0
		while start < n:
			var end := mini(start + RINGS_PER_CHUNK, n)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var verts := 0
			var prev := -1
			for i in range(start, end + 1):
				var ri := i % n
				if ring_skipped[ri] == 1 or runoff_width(ri, side) <= 0.0:
					prev = -1
					continue
				var f := ring_frames[ri]
				var shade := 0.92 + 0.08 * sin(ring_offsets[ri] * 0.21 + side)
				# Vertices by ascending lateral x, as in the road section.
				var xs := [-edge_lateral(ri, side), -half_total] if side < 0 else [half_total, edge_lateral(ri, side)]
				var base := verts
				for x: float in xs:
					st.set_color(col * shade)
					st.set_normal(f.basis.y)
					st.add_vertex(f.origin + f.basis.x * x - f.basis.y * SHOULDER_DROP)
					verts += 1
				if prev >= 0:
					_quad(st, prev, prev + 1, base, base + 1)
				prev = base
			if verts > 0:
				var mesh := st.commit()
				if mesh.get_surface_count() > 0:
					var mi := MeshInstance3D.new()
					mi.mesh = mesh
					mi.material_override = materials["land"]
					root.add_child(mi)
					faces.append_array(mesh.get_faces())
			start = end
		if not faces.is_empty():
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(faces)
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)


## Raised kerbs on the flagged stretches: a low ramped strip over the painted
## kerb, striped red and white, with its own collider in group Kerb.
func _build_kerbs() -> void:
	var n := ring_frames.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := 0
	var xs := PackedFloat32Array([half_road, half_road + KERB_RAMP, half_kerb - KERB_RAMP, half_kerb])
	var rises := PackedFloat32Array([0.0, 1.0, 1.0, 0.0])
	for side: int in [-1, 1]:
		for i in n:
			var j := (i + 1) % n
			var ha := kerb_height(i, side)
			var hb := kerb_height(j, side)
			if (ha <= 0.0 and hb <= 0.0) or ring_skipped[i] == 1 or ring_skipped[j] == 1:
				continue
			var a := ring_frames[i]
			var b := ring_frames[j]
			var col := Color(0.8, 0.1, 0.08) if (i / 2) % 2 == 0 else Color(0.92, 0.92, 0.9)
			for k in xs.size() - 1:
				var a0 := a.origin + a.basis.x * side * xs[k] + a.basis.y * (KERB_LIFT + ha * rises[k])
				var a1 := a.origin + a.basis.x * side * xs[k + 1] + a.basis.y * (KERB_LIFT + ha * rises[k + 1])
				var b0 := b.origin + b.basis.x * side * xs[k] + b.basis.y * (KERB_LIFT + hb * rises[k])
				var b1 := b.origin + b.basis.x * side * xs[k + 1] + b.basis.y * (KERB_LIFT + hb * rises[k + 1])
				_up_tri(st, a0, b0, b1, a.basis.y, col)
				_up_tri(st, a0, b1, a1, a.basis.y, col)
				tris += 2
	if tris == 0:
		return
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Kerbs"
	mi.mesh = mesh
	mi.material_override = materials["plain"]
	add_child(mi)
	var body := StaticBody3D.new()
	body.name = "KerbBody"
	body.add_to_group("Kerb")
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	add_child(body)


## One triangle wound to face along up (Godot's front faces wind clockwise).
static func _up_tri(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, up: Vector3, col: Color) -> void:
	if (p1 - p0).cross(p2 - p0).dot(up) > 0.0:
		var t := p1
		p1 = p2
		p2 = t
	for p in [p0, p1, p2]:
		st.set_color(col)
		st.add_vertex(p)


# --- Walls ----------------------------------------------------------------

## Profile of each wall style: (outward, up) points from the road side.
func wall_profile(style: int) -> PackedVector2Array:
	match style:
		TrackDef.WallStyle.GUARD_RAIL:
			return PackedVector2Array([Vector2(0.0, 0.45), Vector2(0.09, 0.62), Vector2(0.0, 0.8)])
		TrackDef.WallStyle.STONE_WALL:
			return PackedVector2Array([Vector2(0.0, -0.3), Vector2(0.0, 0.75), Vector2(0.12, 0.9),
				Vector2(0.48, 0.9), Vector2(0.6, 0.75), Vector2(0.6, -0.3)])
		TrackDef.WallStyle.CONCRETE:
			return PackedVector2Array([Vector2(0.0, -0.3), Vector2(0.0, 0.25), Vector2(0.15, 0.4),
				Vector2(0.2, 1.05), Vector2(0.4, 1.05), Vector2(0.45, -0.3)])
		TrackDef.WallStyle.HIGH_CONCRETE:
			return PackedVector2Array([Vector2(0.0, -0.3), Vector2(0.0, 3.0), Vector2(0.5, 3.0), Vector2(0.5, -0.3)])
	return PackedVector2Array()


func wall_height(style: int) -> float:
	match style:
		TrackDef.WallStyle.HIGH_CONCRETE:
			return 3.0
		TrackDef.WallStyle.NONE:
			return 0.0
	return 1.1


func wall_color(style: int) -> Color:
	match style:
		TrackDef.WallStyle.GUARD_RAIL:
			return Color(0.75, 0.76, 0.78)
		TrackDef.WallStyle.STONE_WALL:
			return def.rock_color.lightened(0.15)
		TrackDef.WallStyle.CONCRETE:
			return Color(0.72, 0.7, 0.66)
	return Color(0.62, 0.6, 0.58)


## True where a wall can stand beside ring i on the given side (-1 left, 1 right):
## not on the crossing and not on top of another part of the road.
func wall_allowed(i: int, side: int) -> bool:
	if ring_skipped[i] == 1:
		return false
	var f := ring_frames[i]
	var p := f.origin + f.basis.x * side * edge_lateral(i, side)
	return distance_to_other_road(p, ring_offsets[i], 4.0 * half_total) > half_total + 1.5


func _build_walls() -> void:
	var n := ring_frames.size()
	var friction := PhysicsMaterial.new()
	friction.friction = 0.25
	friction.bounce = 0.1
	for side: int in [-1, 1]:
		var style: int = def.wall_left if side < 0 else def.wall_right
		if style == TrackDef.WallStyle.NONE:
			continue
		var allowed := PackedByteArray()
		allowed.resize(n)
		for i in n:
			allowed[i] = 1 if wall_allowed(i, side) else 0
		var body := StaticBody3D.new()
		body.name = "WallsLeft" if side < 0 else "WallsRight"
		body.add_to_group("track_wall")
		body.physics_material_override = friction
		add_child(body)
		_build_wall_mesh(body, style, side, allowed)
		var cs := CollisionShape3D.new()
		cs.shape = _wall_shape(wall_height(style), side, allowed)
		body.add_child(cs)


## The wall collider for one side as a single seamless mesh: road face, top and
## back swept along the run-off edge. Neighbouring rings share their vertices, so
## a car sliding along it meets no joint or box corner to snag on.
func _wall_shape(h: float, side: int, allowed: PackedByteArray) -> ConcavePolygonShape3D:
	var n := ring_frames.size()
	var prof := [Vector2(0.0, -WALL_SINK), Vector2(0.0, h + WALL_SINK),
		Vector2(WALL_THICK, h + WALL_SINK), Vector2(WALL_THICK, -WALL_SINK)]
	var rings := []
	rings.resize(n)
	for i in n:
		var f := ring_frames[i]
		var out_dir := f.basis.x * side
		var base_p := f.origin + out_dir * edge_lateral(i, side)
		var pts := PackedVector3Array()
		for pp: Vector2 in prof:
			pts.append(base_p + out_dir * pp.x + f.basis.y * pp.y)
		rings[i] = pts
	var faces := PackedVector3Array()
	for i in n:
		var j := (i + 1) % n
		if allowed[i] == 0 or allowed[j] == 0:
			continue
		var a: PackedVector3Array = rings[i]
		var b: PackedVector3Array = rings[j]
		for k in prof.size() - 1:
			faces.append_array(PackedVector3Array([a[k], b[k], b[k + 1], a[k], b[k + 1], a[k + 1]]))
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape


func _build_wall_mesh(parent: Node3D, style: int, side: int, allowed: PackedByteArray) -> void:
	var prof := wall_profile(style)
	var n := ring_frames.size()
	var col := wall_color(style)
	var mat: Material = materials["wall"]
	if style == TrackDef.WallStyle.GUARD_RAIL:
		mat = materials["metal"]
	elif style != TrackDef.WallStyle.STONE_WALL:
		mat = materials["plain"]
	var start := 0
	while start < n:
		var end := mini(start + RINGS_PER_CHUNK, n)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var verts := 0
		var prev := -1
		for i in range(start, end + 1):
			var ri := i % n
			if allowed[ri] == 0:
				prev = -1
				if i == end:
					break
				continue
			var f := ring_frames[ri]
			var out_dir := f.basis.x * side
			var base_p := f.origin + out_dir * edge_lateral(ri, side)
			var base := verts
			var shade := 0.9 + 0.1 * sin(ring_offsets[ri] * 0.37)
			var ring_col := col
			if style == TrackDef.WallStyle.HIGH_CONCRETE and (ri / 6) % 2 == 1:
				ring_col = Color(0.75, 0.12, 0.1)
			for k in prof.size():
				var pp := prof[k]
				var nrm: Vector3
				if k < prof.size() - 1:
					var d := prof[k + 1] - pp
					nrm = (-out_dir * d.y + f.basis.y * d.x).normalized()
				else:
					var d2 := pp - prof[k - 1]
					nrm = (-out_dir * d2.y + f.basis.y * d2.x).normalized()
				st.set_color(ring_col * shade)
				st.set_normal(nrm)
				st.add_vertex(base_p + out_dir * pp.x + f.basis.y * pp.y)
				verts += 1
			if prev >= 0:
				# Seen from the road, the left wall runs forward to the right and the
				# right wall runs forward to the left; profile index rises upward.
				for k in prof.size() - 1:
					if side < 0:
						_quad(st, prev + k, base + k, prev + k + 1, base + k + 1)
					else:
						_quad(st, base + k, prev + k, base + k + 1, prev + k + 1)
			prev = base
			if i == end:
				break
		if verts > 0:
			var mesh := st.commit()
			if mesh.get_surface_count() > 0:
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.material_override = mat
				parent.add_child(mi)
		start = end


# --- Checkpoints, start line, grid ---------------------------------------

func _build_checkpoints() -> void:
	var root := Node3D.new()
	root.name = "Checkpoints"
	add_child(root)
	var count := maxi(1, int(round(length / CHECKPOINT_SPACING)))
	var spacing := length / count
	for i in count:
		var o := wrapf(start_offset + i * spacing, 0.0, length)
		var area := Area3D.new()
		area.name = "Checkpoint%02d" % i
		area.monitorable = false
		area.transform = frame_at(o)
		area.set_meta("index", i)
		area.set_meta("offset", o)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		# Wall to wall, so a car out on the run-off still passes through.
		box.size = Vector3((half_total + max_runoff) * 2.0 + 4.0, 8.0, 4.0)
		cs.shape = box
		cs.position = Vector3(0, 3.5, 0)
		area.add_child(cs)
		root.add_child(area)
		_checkpoints.append(area)


func _build_start() -> void:
	_grid.clear()
	var slot_offsets := []
	var slot_laterals := []
	for i in GRID_SLOTS:
		var o := start_offset - GRID_FIRST - i * GRID_GAP
		var lateral := -GRID_LATERAL if i % 2 == 0 else GRID_LATERAL
		var f := frame_at(o)
		f.origin += f.basis.x * lateral + f.basis.y * SLOT_LIFT
		_grid.append(f)
		slot_offsets.append(o)
		slot_laterals.append(lateral)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Chequered line across the asphalt.
	var cols := 14
	var cell := def.road_width / cols
	for row in 2:
		for c in cols:
			var white := (row + c) % 2 == 0
			_paint_rect(st, start_offset + (row - 1) * cell, -half_road + c * cell, cell, cell,
				Color(0.95, 0.95, 0.95) if white else Color(0.05, 0.05, 0.05))
	# Grid boxes: a painted bar in front of each slot.
	for i in GRID_SLOTS:
		_paint_rect(st, slot_offsets[i] + 2.6, slot_laterals[i] - 1.2, 0.25, 2.4, Color(0.92, 0.92, 0.9))
	var mi := MeshInstance3D.new()
	mi.name = "StartLine"
	mi.mesh = st.commit()
	mi.material_override = materials["plain"]
	add_child(mi)
	if not is_arena:
		_build_gantry()


## Paints a flat rectangle on the road: depth metres along, width metres across from lateral x0.
func _paint_rect(st: SurfaceTool, offset: float, x0: float, depth: float, width: float, col: Color) -> void:
	var a := frame_at(offset)
	var b := frame_at(offset + depth)
	var lift := 0.02
	var pts := [a.origin + a.basis.x * x0 + a.basis.y * lift,
		a.origin + a.basis.x * (x0 + width) + a.basis.y * lift,
		b.origin + b.basis.x * x0 + b.basis.y * lift,
		b.origin + b.basis.x * (x0 + width) + b.basis.y * lift]
	for p in [pts[0], pts[2], pts[3], pts[0], pts[3], pts[1]]:
		st.set_color(col)
		st.set_normal(a.basis.y)
		st.add_vertex(p)


func _build_gantry() -> void:
	var f := frame_at(start_offset)
	var root := Node3D.new()
	root.name = "Gantry"
	root.transform = f
	add_child(root)
	var post_col := Color(0.25, 0.26, 0.3)
	# Posts stand behind the walls, clear of the run-off.
	var reach := maxf(edge_lateral_at(start_offset, -1), edge_lateral_at(start_offset, 1)) + WALL_THICK
	for side: int in [-1, 1]:
		_box(root, Vector3(side * (reach + 0.5), 3.5, 0), Vector3(0.4, 7.0, 0.4), post_col)
	_box(root, Vector3(0, 6.6, 0), Vector3(reach * 2.0 + 1.4, 1.2, 0.3), Color(0.12, 0.12, 0.16))
	var banner := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(reach * 2.0, 0.9)
	banner.mesh = quad
	banner.position = Vector3(0, 6.6, 0.17)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.12, 0.1)
	m.emission_enabled = def.is_night
	m.emission = Color(0.9, 0.2, 0.15)
	m.emission_energy_multiplier = 1.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	banner.material_override = m
	root.add_child(banner)
	var back := banner.duplicate()
	back.position.z = -0.17
	root.add_child(back)


func _box(parent: Node3D, pos: Vector3, size: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.6
	mi.material_override = m
	parent.add_child(mi)
	return mi


# --- Environment ----------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = def.sky_top
	sky_mat.sky_horizon_color = def.sky_horizon
	sky_mat.sky_curve = 0.12
	sky_mat.ground_horizon_color = def.sky_horizon.darkened(0.2)
	sky_mat.ground_bottom_color = def.ground_color
	sky_mat.ground_curve = 0.05
	sky_mat.sun_angle_max = 8.0 if not def.is_night else 2.0
	sky_mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = def.ambient_color
	env.ambient_light_energy = def.ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	# Depth fog: clear near the road, thickening into the horizon colour far out.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = def.fog_color
	env.fog_density = def.fog_density
	env.fog_depth_begin = def.fog_begin
	env.fog_depth_end = def.fog_end
	env.fog_depth_curve = 1.0
	env.fog_sun_scatter = 0.25 if not def.is_night else 0.0
	env.fog_sky_affect = 0.25
	env.glow_intensity = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.9
	# One colour grade per venue: lifted, tinted shadows and warm or cool highlights.
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	env.adjustment_contrast = 1.0
	var grade := Gradient.new()
	grade.set_color(0, def.grade_lift)
	grade.set_color(1, def.grade_gain)
	var lut := GradientTexture1D.new()
	lut.gradient = grade
	lut.width = 256
	env.adjustment_color_correction = lut
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-def.sun_elevation, def.sun_azimuth, 0.0)
	sun.light_color = def.sun_color
	sun.light_energy = def.sun_energy
	sun.shadow_enabled = true
	add_child(sun)
	var settings := get_node_or_null("/root/Settings")
	if settings != null:
		settings.apply_to_world(sun, env)
		if settings.wants_reflection_probe():
			_build_reflection_probe()


## One probe over the whole venue, rendered once: paint and glass pick up the
## sky and the low sun without a per-frame cost. The venue's own ambient colour
## stays in charge of the lighting inside the box.
func _build_reflection_probe() -> void:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for f in ring_frames:
		lo = lo.min(f.origin)
		hi = hi.max(f.origin)
	var probe := ReflectionProbe.new()
	probe.name = "ReflectionProbe"
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.size = Vector3(hi.x - lo.x + 200.0, hi.y - lo.y + 160.0, hi.z - lo.z + 200.0)
	probe.max_distance = 3000.0
	probe.position = (lo + hi) * 0.5
	# Capture from high above the highest road, clear of cliffs and rooftops.
	probe.origin_offset = Vector3(0.0, (hi.y - lo.y) * 0.5 + 60.0, 0.0)
	add_child(probe)

extends SceneTree
# Generates the four TrackDef .tres files from point lists (smooth handles,
# banking from curvature) and writes a top-down plot per track for checking.

# Run: <godot console> --headless --path game -s ../tools/tracks/gen_tracks.gd
const OUT_PLOT := "user://track_plot_%s.png"
## Banking: degrees = TILT_PER_RADIUS / corner radius, at most TILT_MAX, and at
## most TILT_HAIRPIN on corners tighter than HAIRPIN_RADIUS.
const TILT_MAX := 8.0
const TILT_PER_RADIUS := 520.0
const TILT_HAIRPIN := 4.0
const HAIRPIN_RADIUS := 45.0
## Run-off width, metres: RUNOFF_MIN on straights and inside corners; on the
## outside it widens from corners tighter than RUNOFF_WIDE_FROM to the track's
## maximum at RUNOFF_FULL_AT metres radius.
const RUNOFF_MIN := 3.0
const RUNOFF_MAX := 8.0
const RUNOFF_WIDE_FROM := 160.0
const RUNOFF_FULL_AT := 50.0
## Raised kerbs on both sides of corners tighter than this radius, metres.
const KERB_RADIUS := 120.0
## A point counts as part of a corner whose apex lies within this many metres of it.
const CORNER_REACH := 40.0
## Pass/fail gates printed per track: closest approach of two road sections
## (centrelines), tightest corner and sharpest crest (vertical radius), metres.
const GATE_OTHER_DIST := 40.0
const GATE_MIN_RADIUS := 20.0
const GATE_CREST_RADIUS := 90.0


func _init() -> void:
	var TD = load("res://tracks/track_def.gd")
	var specs := [
		{
			"id": "alpine_pass", "name": "Alpine Pass", "start": 2, "scenery": 0, "scale": Vector2(1.0, 0.8),
			# Start straight, a sweeper onto the climb, two hairpins up the face,
			# a blind crest at the summit and a long cambered descent.
			"pts": [[-200, 0, 0], [-100, 0, 0], [0, 0, 0], [100, 0, 1], [200, -10, 3], [290, -50, 6],
				[340, -125, 10], [350, -215, 14],
				[345, -282, 17], [312, -312, 18], [280, -287, 19],
				[276, -225, 22], [272, -165, 25],
				[266, -130, 26], [238, -108, 27], [210, -128, 28],
				[205, -190, 31], [200, -270, 35], [185, -340, 38], [150, -385, 40],
				[100, -405, 42], [45, -400, 45.5], [10, -398, 48.5], [-25, -400, 45.5],
				[-90, -395, 40], [-180, -368, 33], [-262, -310, 26], [-320, -228, 19],
				[-345, -135, 11], [-322, -55, 4], [-268, -12, 1]],
			"level": [0, 1, 2, 30],
			"walls": [2, 1], "sides": [1, 2], "floor": -45.0, "width": 11.0, "kerbs": false,
			"runoff_group": "Grass",
			"mood": {"sky_top": Color(0.1, 0.14, 0.4), "sky_horizon": Color(0.82, 0.62, 0.76),
				"ground_color": Color(0.12, 0.14, 0.2), "sun_elevation": 6.0, "sun_azimuth": 70.0,
				"sun_color": Color(0.96, 0.66, 0.66), "sun_energy": 0.8, "fog_color": Color(0.74, 0.6, 0.76),
				"fog_density": 0.85, "fog_begin": 200.0, "fog_end": 950.0,
				"ambient_color": Color(0.42, 0.46, 0.72), "ambient_energy": 0.65,
				"grade_lift": Color(0.03, 0.04, 0.1), "grade_gain": Color(0.98, 0.96, 1.02),
				"skyline_color": Color(0.36, 0.38, 0.58), "skyline_height": 420.0,
				"asphalt_color": Color(0.3, 0.3, 0.35), "shoulder_color": Color(0.34, 0.32, 0.3),
				"land_color": Color(0.24, 0.3, 0.2), "rock_color": Color(0.45, 0.42, 0.46), "road_variant": 0},
		},
		{
			"id": "riviera_coast", "name": "Riviera Coast", "start": 2, "scenery": 1,
			# Seafront straight, a fast cambered sweeper along the water, the climb to
			# a hairpin on the headland, a crest at the top and esses back down.
			"pts": [[-220, 0, 2], [-110, 0, 2], [0, 0, 2], [110, 6, 3], [210, 30, 5], [300, 35, 7],
				[375, 5, 10], [425, -60, 14], [440, -145, 18], [442, -225, 21],
				[430, -282, 23], [400, -305, 24], [370, -285, 25],
				[362, -225, 27], [330, -180, 29], [262, -176, 31], [232, -182, 33.5], [202, -190, 31],
				[130, -210, 28], [60, -182, 27], [-10, -210, 26], [-90, -195, 23], [-170, -225, 20],
				[-240, -262, 18], [-305, -240, 15], [-322, -170, 12], [-302, -100, 8],
				[-286, -40, 4], [-256, -6, 2]],
			"level": [0, 1, 2, 28],
			"walls": [2, 2], "sides": [1, 2], "floor": -22.0, "width": 11.0, "kerbs": false,
			"runoff_group": "Dirt",
			"mood": {"sky_top": Color(0.36, 0.25, 0.55), "sky_horizon": Color(1.0, 0.6, 0.52),
				"ground_color": Color(0.2, 0.12, 0.15), "sun_elevation": 4.0, "sun_azimuth": 110.0,
				"sun_color": Color(1.0, 0.56, 0.32), "sun_energy": 1.4, "fog_color": Color(0.95, 0.62, 0.58),
				"fog_density": 0.8, "fog_begin": 180.0, "fog_end": 850.0,
				"ambient_color": Color(0.55, 0.42, 0.55), "ambient_energy": 0.55,
				"grade_lift": Color(0.08, 0.03, 0.09), "grade_gain": Color(1.03, 0.97, 0.93),
				"skyline_color": Color(0.5, 0.36, 0.46), "skyline_height": 0.0,
				"asphalt_color": Color(0.33, 0.31, 0.31), "shoulder_color": Color(0.55, 0.45, 0.35),
				"land_color": Color(0.4, 0.38, 0.22), "rock_color": Color(0.62, 0.45, 0.32), "road_variant": 1},
		},
		{
			"id": "old_town", "name": "Old Town", "start": 2, "scenery": 2, "scale": Vector2(1.2, 1.0),
			# Main street, a long run up the side street to a hairpin round the square,
			# a hump-backed bridge over the canal and a fast sweeper home. The streets
			# are narrow, so run-off and banking stay modest.
			"pts": [[-160, 0, 0], [-60, 0, 0], [40, 0, 0], [140, 0, 0], [200, -12, 1], [228, -60, 2],
				[232, -130, 3], [240, -200, 4.5], [236, -258, 6],
				[220, -298, 7], [192, -312, 7], [166, -296, 7],
				[158, -245, 7], [150, -198, 7.5], [118, -180, 8],
				[72, -190, 8.5], [47, -195, 11], [22, -200, 8.5],
				[-40, -206, 8], [-100, -226, 7], [-150, -212, 6], [-186, -165, 4],
				[-196, -95, 2], [-184, -35, 1]],
			"level": [0, 1, 2, 3, 23],
			"tilt_max": 5.0,
			"walls": [3, 3], "sides": [3, 3], "floor": -2.0, "width": 11.0, "kerbs": true, "night": true,
			"runoff_group": "Dirt", "runoff_max": 5.0,
			"mood": {"sky_top": Color(0.015, 0.02, 0.07), "sky_horizon": Color(0.2, 0.13, 0.22),
				"ground_color": Color(0.02, 0.02, 0.03), "sun_elevation": 2.0, "sun_azimuth": 95.0,
				"sun_color": Color(1.0, 0.5, 0.3), "sun_energy": 0.3, "fog_color": Color(0.13, 0.1, 0.18),
				"fog_density": 0.9, "fog_begin": 150.0, "fog_end": 600.0,
				"ambient_color": Color(0.2, 0.2, 0.28), "ambient_energy": 0.4,
				"grade_lift": Color(0.02, 0.02, 0.06), "grade_gain": Color(1.04, 0.98, 0.9),
				"skyline_color": Color(0.05, 0.05, 0.09), "skyline_height": 110.0,
				"asphalt_color": Color(0.22, 0.22, 0.24), "shoulder_color": Color(0.3, 0.3, 0.3),
				"land_color": Color(0.2, 0.2, 0.18), "rock_color": Color(0.45, 0.42, 0.4), "road_variant": 2},
		},
	]
	for spec in specs:
		var d = TD.new()
		var pts := PackedVector3Array()
		var sc: Vector2 = spec.get("scale", Vector2.ONE)
		for p in spec["pts"]:
			pts.append(Vector3(p[0] * sc.x, p[2] * sc.y, p[1] * sc.x))
		_fill(d, spec, pts, _smooth_handles(pts), spec["level"])
		_save(d, spec)
	# Figure-8 arena: lemniscate of Gerono, crossing at right angles, flat.
	var a := 85.0
	var n := 16
	var pts := PackedVector3Array()
	var hin := PackedVector3Array()
	var hout := PackedVector3Array()
	for k in n:
		var t := TAU * k / n
		pts.append(Vector3(a * cos(t), 0.0, a * sin(t) * cos(t)))
		var dv := Vector3(-a * sin(t), 0.0, a * cos(2.0 * t)) * (TAU / n / 3.0)
		hin.append(-dv)
		hout.append(dv)
	var arena = TD.new()
	var aspec := {"id": "crash_arena", "name": "Crash Arena", "start": 0, "scenery": 3,
		"walls": [4, 4], "sides": [0, 0], "floor": 0.55, "width": 14.0, "kerbs": false, "arena": true,
		"mood": {"sky_top": Color(0.28, 0.24, 0.45), "sky_horizon": Color(1.0, 0.62, 0.4),
			"ground_color": Color(0.2, 0.15, 0.14), "sun_elevation": 9.0, "sun_azimuth": 60.0,
			"sun_color": Color(1.0, 0.68, 0.45), "sun_energy": 1.2, "fog_color": Color(0.93, 0.62, 0.46),
			"fog_density": 0.7, "fog_begin": 220.0, "fog_end": 1000.0,
			"ambient_color": Color(0.5, 0.45, 0.5), "ambient_energy": 0.6,
			"grade_lift": Color(0.07, 0.04, 0.05), "grade_gain": Color(1.04, 0.98, 0.9),
			"skyline_color": Color(0.55, 0.4, 0.36), "skyline_height": 90.0,
			"asphalt_color": Color(0.3, 0.3, 0.31), "shoulder_color": Color(0.42, 0.36, 0.3),
			"land_color": Color(0.45, 0.36, 0.26), "rock_color": Color(0.5, 0.5, 0.5), "road_variant": 3}}
	_fill(arena, aspec, pts, [hin, hout], range(n))
	_save(arena, aspec)
	quit()


## Catmull-style handles: tangent from neighbours, length a third of each segment.
func _smooth_handles(pts: PackedVector3Array) -> Array:
	var n := pts.size()
	var hin := PackedVector3Array()
	var hout := PackedVector3Array()
	for i in n:
		var p := pts[i]
		var prev := pts[(i - 1 + n) % n]
		var nxt := pts[(i + 1) % n]
		var dir := (nxt - prev).normalized()
		hin.append(-dir * p.distance_to(prev) / 3.0)
		hout.append(dir * p.distance_to(nxt) / 3.0)
	return [hin, hout]


func _fill(d, spec: Dictionary, pts: PackedVector3Array, handles: Array, level) -> void:
	d.id = spec["id"]
	d.display_name = spec["name"]
	d.points = pts
	d.handles_in = handles[0]
	d.handles_out = handles[1]
	var n := pts.size()
	var tilts := PackedFloat32Array()
	var run_l := PackedFloat32Array()
	var run_r := PackedFloat32Array()
	var kerbs := PackedByteArray()
	var circuit: bool = not spec.get("arena", false)
	var run_max: float = spec.get("runoff_max", RUNOFF_MAX)
	var c := Curve3D.new()
	for i in n:
		c.add_point(pts[i], d.handles_in[i], d.handles_out[i])
	c.closed = true
	for i in n:
		# Corner radius from the smoothed road itself: at the point, and the
		# tightest within CORNER_REACH metres either side of it.
		var o := c.get_closest_offset(pts[i])
		var curv := _curvature(c, o)
		var radius := 1.0 / maxf(absf(curv), 0.00001)
		var tightest := radius
		for k in [-2, -1, 1, 2]:
			tightest = minf(tightest, 1.0 / maxf(absf(_curvature(c, o + k * CORNER_REACH * 0.5)), 0.00001))
		# Banking into the turn: up to 8 degrees on fast corners, less on hairpins.
		var bank := minf(spec.get("tilt_max", TILT_MAX), TILT_PER_RADIUS / radius)
		if tightest < HAIRPIN_RADIUS:
			bank = minf(bank, TILT_HAIRPIN)
		radius = tightest
		var tilt := bank * signf(curv)
		if i in level:
			tilt = 0.0
		tilts.append(tilt)
		# Run-off: narrow on the inside, widening on the outside as the corner tightens.
		var outer := RUNOFF_MIN + (run_max - RUNOFF_MIN) * clampf((RUNOFF_WIDE_FROM - radius) / (RUNOFF_WIDE_FROM - RUNOFF_FULL_AT), 0.0, 1.0)
		run_l.append(outer if curv > 0.0 else RUNOFF_MIN)
		run_r.append(outer if curv < 0.0 else RUNOFF_MIN)
		kerbs.append(3 if radius < KERB_RADIUS and not (i in level) else 0)
	d.tilt_degrees = tilts
	if circuit:
		d.runoff_left = run_l
		d.runoff_right = run_r
		d.kerb_flags = kerbs
		d.runoff_group = spec.get("runoff_group", "Grass")
	d.road_width = spec["width"]
	d.kerbs_striped = spec["kerbs"]
	d.is_arena = spec.get("arena", false)
	d.wall_left = spec["walls"][0]
	d.wall_right = spec["walls"][1]
	d.side_left = spec["sides"][0]
	d.side_right = spec["sides"][1]
	d.floor_y = spec["floor"]
	d.scenery = spec["scenery"]
	d.is_night = spec.get("night", false)
	for k in spec["mood"]:
		d.set(k, spec["mood"][k])
	d.start_offset = round(c.get_closest_offset(pts[spec["start"]]) * 10.0) / 10.0
	_report(d, c)


## Signed horizontal curvature (1 / radius) of the road at an offset, measured
## over 16 m; positive turns clockwise seen from above (a right turn).
static func _curvature(c: Curve3D, offset: float) -> float:
	var length := c.get_baked_length()
	var p0 := c.sample_baked(fposmod(offset - 8.0, length), true)
	var p1 := c.sample_baked(fposmod(offset, length), true)
	var p2 := c.sample_baked(fposmod(offset + 8.0, length), true)
	var t1 := Vector2(p1.x - p0.x, p1.z - p0.z)
	var t2 := Vector2(p2.x - p1.x, p2.z - p1.z)
	return t1.angle_to(t2) / 8.0


func _report(d, c: Curve3D) -> void:
	var length := c.get_baked_length()
	var samples := PackedVector3Array()
	var step := 2.0
	var m := int(length / step)
	for i in m:
		samples.append(c.sample_baked(i * step, true))
	var min_d := INF
	var at := Vector2i()
	for i in m:
		for j in range(i + 30, m):
			if m - (j - i) < 30:
				continue
			var dd := Vector2(samples[i].x - samples[j].x, samples[i].z - samples[j].z).length()
			if dd < min_d:
				min_d = dd
				at = Vector2i(i, j)
	var lo := INF
	var hi := -INF
	var grade := 0.0
	var min_r := INF
	for i in m:
		lo = minf(lo, samples[i].y)
		hi = maxf(hi, samples[i].y)
		var a := samples[(i - 3 + m) % m]
		var b := samples[i]
		var e := samples[(i + 3) % m]
		grade = maxf(grade, absf(e.y - b.y) / 6.0)
		var t1 := Vector2(b.x - a.x, b.z - a.z).normalized()
		var t2 := Vector2(e.x - b.x, e.z - b.z).normalized()
		var ang := absf(t1.angle_to(t2))
		if ang > 0.0001:
			min_r = minf(min_r, 6.0 / ang)
	# Crests: vertical radius over three heights 16 m apart (convex only).
	var crest_r := INF
	var crest_at := 0
	for i in m:
		var h0 := samples[(i - 8 + m) % m].y
		var h1 := samples[i].y
		var h2 := samples[(i + 8) % m].y
		var bend := atan((h1 - h0) / 16.0) - atan((h2 - h1) / 16.0)
		if bend > 0.0001 and 16.0 / bend < crest_r:
			crest_r = 16.0 / bend
			crest_at = i * 2
	var gates := []
	if not d.is_arena:
		if length < 1500.0 or length > 3000.0:
			gates.append("length")
		if min_d < GATE_OTHER_DIST:
			gates.append("min_other_dist")
		if min_r < GATE_MIN_RADIUS:
			gates.append("min_radius")
		if crest_r < GATE_CREST_RADIUS:
			gates.append("crest_radius")
	print("%s length=%.0f start=%.1f min_other_dist=%.1f at %s elev=%.1f..%.1f max_grade=%.1f%% min_radius=%.1f crest_radius=%.0f at %d gates=%s" % [
		d.id, length, d.start_offset, min_d, str(at * 2), lo, hi, grade * 100.0, min_r, crest_r, crest_at,
		"FAIL " + ",".join(gates) if gates.size() > 0 else "pass"])
	var img := Image.create(800, 800, false, Image.FORMAT_RGB8)
	img.fill(Color(0.1, 0.1, 0.1))
	var lo2 := Vector2(INF, INF)
	var hi2 := -lo2
	for s in samples:
		lo2 = lo2.min(Vector2(s.x, s.z))
		hi2 = hi2.max(Vector2(s.x, s.z))
	var sc := 760.0 / maxf(hi2.x - lo2.x, hi2.y - lo2.y)
	for i in m:
		var s := samples[i]
		var px := int((s.x - lo2.x) * sc) + 20
		var py := int((s.z - lo2.y) * sc) + 20
		var t := clampf((s.y - lo) / maxf(hi - lo, 1.0), 0.0, 1.0)
		var col := Color(0.2 + 0.8 * t, 0.9 - 0.6 * t, 0.3)
		if i * step < 40.0:
			col = Color.WHITE
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				img.set_pixel(clampi(px + dx, 0, 799), clampi(py + dy, 0, 799), col)
	img.save_png(OUT_PLOT % d.id)


func _save(d, spec: Dictionary) -> void:
	var dir := "res://tracks/%s" % spec["id"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var err := ResourceSaver.save(d, dir + "/track_def.tres")
	print("saved ", dir, " err=", err)

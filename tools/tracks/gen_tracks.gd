extends SceneTree
# Generates the four TrackDef .tres files from point lists (smooth handles,
# banking from curvature) and writes a top-down plot per track for checking.

# Run: <godot console> --headless --path game -s ../tools/tracks/gen_tracks.gd
const OUT_PLOT := "user://track_plot_%s.png"


func _init() -> void:
	var TD = load("res://tracks/track_def.gd")
	var specs := [
		{
			"id": "alpine_pass", "name": "Alpine Pass", "start": 2, "scenery": 0, "scale": Vector2(1.0, 0.8),
			"pts": [[-160, 0, 0], [-60, 0, 0], [40, 0, 0], [140, 0, 1], [230, -20, 5], [290, -80, 11],
				[310, -170, 18], [290, -250, 25], [240, -290, 30], [200, -260, 33], [190, -190, 37],
				[150, -140, 41], [80, -150, 45], [30, -120, 47], [-20, -150, 49], [-70, -120, 49],
				[-130, -150, 46], [-200, -190, 40], [-260, -260, 34], [-330, -250, 27], [-360, -180, 19],
				[-340, -100, 11], [-290, -50, 4], [-240, -8, 1]],
			"level": [0, 1, 2, 23],
			"walls": [2, 1], "sides": [1, 2], "floor": -45.0, "width": 11.0, "kerbs": false,
			"mood": {"sky_top": Color(0.1, 0.15, 0.4), "sky_horizon": Color(0.92, 0.62, 0.66),
				"ground_color": Color(0.12, 0.14, 0.2), "sun_elevation": 7.0, "sun_azimuth": 70.0,
				"sun_color": Color(1.0, 0.62, 0.55), "sun_energy": 1.1, "fog_color": Color(0.62, 0.55, 0.7),
				"fog_density": 0.0003, "ambient_color": Color(0.42, 0.44, 0.62), "ambient_energy": 0.55,
				"asphalt_color": Color(0.3, 0.3, 0.34), "shoulder_color": Color(0.34, 0.32, 0.3),
				"land_color": Color(0.24, 0.3, 0.2), "rock_color": Color(0.45, 0.42, 0.44)},
		},
		{
			"id": "riviera_coast", "name": "Riviera Coast", "start": 2, "scenery": 1,
			"pts": [[-200, 0, 2], [-100, 0, 2], [0, 0, 2], [100, 4, 3], [190, 28, 5], [270, 30, 8],
				[340, 0, 12], [380, -60, 18], [370, -140, 24], [320, -190, 28], [250, -200, 30],
				[190, -170, 32], [130, -200, 33], [70, -170, 32], [0, -200, 30], [-80, -190, 26],
				[-160, -220, 22], [-230, -260, 20], [-300, -240, 18], [-310, -170, 14], [-290, -100, 9],
				[-280, -40, 4], [-250, -5, 2]],
			"level": [0, 1, 2, 22],
			"walls": [2, 2], "sides": [1, 2], "floor": -22.0, "width": 11.0, "kerbs": false,
			"mood": {"sky_top": Color(0.32, 0.28, 0.55), "sky_horizon": Color(1.0, 0.58, 0.42),
				"ground_color": Color(0.2, 0.12, 0.15), "sun_elevation": 4.0, "sun_azimuth": 110.0,
				"sun_color": Color(1.0, 0.55, 0.32), "sun_energy": 1.4, "fog_color": Color(0.95, 0.62, 0.55),
				"fog_density": 0.0006, "ambient_color": Color(0.55, 0.42, 0.5), "ambient_energy": 0.55,
				"asphalt_color": Color(0.33, 0.31, 0.31), "shoulder_color": Color(0.55, 0.45, 0.35),
				"land_color": Color(0.4, 0.38, 0.22), "rock_color": Color(0.62, 0.45, 0.32)},
		},
		{
			"id": "old_town", "name": "Old Town", "start": 2, "scenery": 2, "scale": Vector2(1.2, 1.0),
			"pts": [[-150, 0, 0], [-50, 0, 0], [50, 0, 0], [150, 0, 0], [205, -15, 1], [230, -70, 2],
				[232, -150, 4], [235, -250, 6], [215, -315, 7], [175, -322, 7], [160, -275, 7],
				[152, -215, 7], [115, -195, 8], [45, -215, 9], [-20, -195, 10], [-85, -222, 9],
				[-140, -215, 7], [-178, -170, 5], [-190, -95, 3], [-182, -35, 1]],
			"level": [0, 1, 2, 3, 19],
			"walls": [3, 3], "sides": [3, 3], "floor": -2.0, "width": 11.0, "kerbs": true, "night": true,
			"mood": {"sky_top": Color(0.015, 0.02, 0.06), "sky_horizon": Color(0.09, 0.1, 0.18),
				"ground_color": Color(0.02, 0.02, 0.03), "sun_elevation": 35.0, "sun_azimuth": 95.0,
				"sun_color": Color(0.55, 0.65, 1.0), "sun_energy": 0.06, "fog_color": Color(0.05, 0.055, 0.09),
				"fog_density": 0.0035, "ambient_color": Color(0.2, 0.19, 0.24), "ambient_energy": 0.4,
				"asphalt_color": Color(0.22, 0.22, 0.24), "shoulder_color": Color(0.3, 0.3, 0.3),
				"land_color": Color(0.2, 0.2, 0.18), "rock_color": Color(0.45, 0.42, 0.4)},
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
		"mood": {"sky_top": Color(0.25, 0.22, 0.45), "sky_horizon": Color(1.0, 0.6, 0.38),
			"ground_color": Color(0.2, 0.15, 0.14), "sun_elevation": 9.0, "sun_azimuth": 60.0,
			"sun_color": Color(1.0, 0.68, 0.45), "sun_energy": 1.2, "fog_color": Color(0.8, 0.6, 0.5),
			"fog_density": 0.0012, "ambient_color": Color(0.5, 0.45, 0.5), "ambient_energy": 0.6,
			"asphalt_color": Color(0.3, 0.3, 0.31), "shoulder_color": Color(0.42, 0.36, 0.3),
			"land_color": Color(0.45, 0.36, 0.26), "rock_color": Color(0.5, 0.5, 0.5)}}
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
	for i in n:
		var a := pts[i] - pts[(i - 1 + n) % n]
		var b := pts[(i + 1) % n] - pts[i]
		var a2 := Vector2(a.x, a.z)
		var b2 := Vector2(b.x, b.z)
		var turn := a2.angle_to(b2)  # positive = clockwise from above = right turn
		var curv := turn / ((a2.length() + b2.length()) * 0.5)
		var tilt := clampf(curv * 320.0, -6.0, 6.0)
		if i in level:
			tilt = 0.0
		tilts.append(tilt)
	d.tilt_degrees = tilts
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
	var c := Curve3D.new()
	for i in n:
		c.add_point(pts[i], d.handles_in[i], d.handles_out[i])
	c.closed = true
	d.start_offset = round(c.get_closest_offset(pts[spec["start"]]) * 10.0) / 10.0
	_report(d, c)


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
	print("%s length=%.0f start=%.1f min_other_dist=%.1f at %s elev=%.1f..%.1f max_grade=%.1f%% min_radius=%.1f" % [
		d.id, length, d.start_offset, min_d, str(at * 2), lo, hi, grade * 100.0, min_r])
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

extends GutTest

const CIRCUITS := ["alpine_pass", "riviera_coast", "old_town"]
const ARENA := "crash_arena"
const CAR_LENGTH := 4.5


func _def(id: String) -> TrackDef:
	var path := "res://tracks/%s/track_def.tres" % id
	var d = load(path) if ResourceLoader.exists(path) else null
	assert_not_null(d, "track def %s loads" % id)
	return d


func _build(d: TrackDef, at := Vector3.ZERO) -> TrackBuilder:
	var b := TrackBuilder.new()
	b.def = d
	b.position = at
	add_child_autofree(b)
	return b


## Eight Bezier points on a flat circle; handle length 0.5523·R gives a near-perfect circle.
func _circle_def(radius: float) -> TrackDef:
	var d := TrackDef.new()
	d.id = "test_circle"
	d.scenery = TrackDef.Scenery.ARENA
	d.side_left = TrackDef.Roadside.FLAT
	d.side_right = TrackDef.Roadside.FLAT
	var k := radius * 4.0 / 3.0 * tan(PI / 16.0)
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(cos(a), 0.0, sin(a)) * radius
		var t := Vector3(-sin(a), 0.0, cos(a))
		d.points.append(p)
		d.handles_in.append(-t * k)
		d.handles_out.append(t * k)
		d.tilt_degrees.append(0.0)
	return d


func _ray_hit(b: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	q.hit_back_faces = false
	return b.get_world_3d().direct_space_state.intersect_ray(q)


func _hits_group(hit: Dictionary, group: String) -> bool:
	return not hit.is_empty() and (hit.collider as Node).is_in_group(group)


func _circ_diff(a: float, b: float, total: float) -> float:
	return wrapf(a - b, -total * 0.5, total * 0.5)


func test_circle_closes_without_gaps():
	var radius := 100.0
	var b := _build(_circle_def(radius))
	assert_almost_eq(b.length, TAU * radius, TAU * radius * 0.01, "loop length matches the circle")
	var frames := b.get_ring_frames()
	assert_gt(frames.size(), 100, "road has rings")
	if frames.is_empty():
		return
	var max_gap := 0.0
	for i in frames.size():
		var nxt: Transform3D = frames[(i + 1) % frames.size()]
		max_gap = maxf(max_gap, frames[i].origin.distance_to(nxt.origin))
	assert_lt(max_gap, 2.5, "consecutive rings, including last to first, stay close")
	var chunks := b.get_node("Road").get_children()
	var first: PackedVector3Array = chunks[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var last: PackedVector3Array = chunks[chunks.size() - 1].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ring := 7
	var worst := 0.0
	for k in ring:
		worst = maxf(worst, first[k].distance_to(last[last.size() - ring + k]))
	assert_almost_eq(worst, 0.0, 0.001, "the road's last ring lands exactly on its first ring")
	var s0 := b.sample_transform(0.0)
	var s1 := b.sample_transform(b.length - 0.01)
	assert_gt(s0.basis.x.dot(s1.basis.x), 0.999, "no twist at the seam")
	await wait_physics_frames(3)
	var half := b.def.road_width * 0.5 - 1.0
	var misses := 0
	var offsets := [b.length - 0.3, 0.0, 0.3, 1.0]
	for i in 64:
		offsets.append(b.length * i / 64.0)
	for o in offsets:
		var t := b.sample_transform(o)
		for lat in [-half, 0.0, half]:
			var p: Vector3 = t.origin + t.basis.x * lat
			if not _hits_group(_ray_hit(b, p + Vector3.UP * 3.0, p + Vector3.DOWN * 3.0), "Road"):
				misses += 1
	assert_eq(misses, 0, "downward rays all round the loop, including the seam, hit the road")


func test_circuits_are_1500_to_3000_m():
	for id in CIRCUITS:
		var d := _def(id)
		if d == null:
			continue
		var b := _build(d)
		assert_between(b.length, 1500.0, 3000.0, "%s length %.0f m" % [id, b.length])
		var ys := []
		for i in 50:
			ys.append(b.sample_transform(b.length * i / 50.0).origin.y)
		assert_gt(ys.max() - ys.min(), 5.0, "%s has elevation changes" % id)


func test_checkpoints_are_ordered_and_even():
	for id in CIRCUITS:
		var d := _def(id)
		if d == null:
			continue
		var b := _build(d)
		var cps := b.get_checkpoints()
		assert_between(cps.size(), int(b.length / 120.0), int(b.length / 80.0) + 1, "%s checkpoint count" % id)
		if cps.is_empty():
			continue
		var spacing := b.length / cps.size()
		assert_almost_eq(spacing, 100.0, 20.0, "%s spacing about 100 m" % id)
		var first: float = b.closest_offset(cps[0].global_position, -1.0)
		assert_almost_eq(_circ_diff(first, b.get_start_offset(), b.length), 0.0, 1.0,
			"%s first checkpoint is on the start line" % id)
		for i in cps.size():
			var here: float = b.closest_offset(cps[i].global_position, -1.0)
			var nxt: float = b.closest_offset(cps[(i + 1) % cps.size()].global_position, -1.0)
			assert_almost_eq(wrapf(nxt - here, 0.0, b.length), spacing, 1.0,
				"%s checkpoint %d to next" % [id, i])
			assert_eq(int(cps[i].get_meta("index", -1)), i, "%s checkpoint %d index" % [id, i])


func test_arena_has_no_checkpoints():
	var d := _def(ARENA)
	if d == null:
		return
	var b := _build(d)
	assert_true(b.is_arena)
	assert_eq(b.get_checkpoints().size(), 0)


func test_offset_tracking_stays_on_branch_through_crossing():
	var d := _def(ARENA)
	if d == null:
		return
	var b := _build(d)
	var crossings := b.get_crossing_offsets()
	assert_eq(crossings.size(), 2, "figure-8 passes the crossing twice")
	for c in crossings:
		var o: float = c - 50.0
		var last := b.closest_offset(b.sample_transform(o).origin, -1.0)
		var worst := 0.0
		while o < c + 50.0:
			o += 1.5
			var t := b.sample_transform(o)
			var p := t.origin + t.basis.x * (2.0 * sin(o * 0.3))
			var now := b.closest_offset(p, last)
			worst = maxf(worst, absf(_circ_diff(now, wrapf(o, 0.0, b.length), b.length)))
			last = now
		assert_lt(worst, 3.0, "offset follows the branch through the crossing at %.0f m" % c)


func test_offset_tracking_continuous_across_seam():
	var d := _def(CIRCUITS[0])
	if d == null:
		return
	var b := _build(d)
	var o := b.length - 40.0
	var last := b.closest_offset(b.sample_transform(o).origin, -1.0)
	var worst := 0.0
	while o < b.length + 40.0:
		o += 1.0
		var now := b.closest_offset(b.sample_transform(o).origin, last)
		worst = maxf(worst, absf(_circ_diff(now, wrapf(o, 0.0, b.length), b.length)))
		last = now
	assert_lt(worst, 1.0, "offset wraps from the end of the lap to zero smoothly")


func test_grid_slots_on_road_behind_line_apart():
	var venues: Array = CIRCUITS + [ARENA]
	for v in venues.size():
		var id: String = venues[v]
		var d := _def(id)
		if d == null:
			continue
		# Each venue far from the others so rays only meet its own road.
		var b := _build(d, Vector3(8000.0 * (v + 1), 0.0, 0.0))
		var slots := b.get_grid_transforms()
		assert_eq(slots.size(), 6, "%s has six grid slots" % id)
		await wait_physics_frames(3)
		for i in slots.size():
			var s: Transform3D = slots[i]
			var off := b.closest_offset(s.origin, -1.0)
			var behind := _circ_diff(b.get_start_offset(), off, b.length)
			assert_between(behind, 2.0, 80.0, "%s slot %d behind the line" % [id, i])
			var ahead := b.sample_transform(off + 2.0).origin - b.sample_transform(off - 2.0).origin
			assert_gt(-s.basis.z.dot(ahead.normalized()), 0.95, "%s slot %d faces the race direction (-Z)" % [id, i])
			var hit := _ray_hit(b, s.origin + s.basis.y * 2.0, s.origin - s.basis.y * 2.0)
			assert_true(_hits_group(hit, "Road"), "%s slot %d is over the road" % [id, i])
			if not hit.is_empty():
				var gap: float = s.origin.distance_to(hit.position)
				assert_between(gap, 0.01, 0.15, "%s slot %d sits a few cm above the road" % [id, i])
			for j in range(i + 1, slots.size()):
				assert_gt(s.origin.distance_to(slots[j].origin), CAR_LENGTH + 2.0,
					"%s slots %d and %d do not overlap" % [id, i, j])


func test_sample_transform_faces_forward_and_upright():
	var d := _def(CIRCUITS[0])
	if d == null:
		return
	var b := _build(d)
	for i in 20:
		var o := b.length * i / 20.0
		var t := b.sample_transform(o)
		var ahead := (b.sample_transform(o + 1.0).origin - b.sample_transform(o - 1.0).origin).normalized()
		assert_gt(-t.basis.z.dot(ahead), 0.99, "forward is -Z at %.0f m" % o)
		assert_gt(t.basis.y.dot(Vector3.UP), 0.9, "upright at %.0f m" % o)


func test_arena_rays_through_crossing_hit_no_wall():
	var d := _def(ARENA)
	if d == null:
		return
	var b := _build(d)
	await wait_physics_frames(3)
	var half := d.road_width * 0.5 - 0.5
	var crossings := b.get_crossing_offsets()
	assert_eq(crossings.size(), 2)
	for c in crossings:
		for lat in [-half, 0.0, half]:
			var o: float = c - 30.0
			var walls := 0
			while o < c + 30.0:
				var t0 := b.sample_transform(o)
				var t1 := b.sample_transform(o + 2.0)
				var p0: Vector3 = t0.origin + t0.basis.x * lat + t0.basis.y * 0.8
				var p1: Vector3 = t1.origin + t1.basis.x * lat + t1.basis.y * 0.8
				if _hits_group(_ray_hit(b, p0, p1), "track_wall"):
					walls += 1
				o += 2.0
			assert_eq(walls, 0, "lane at %.1f m through crossing %.0f is clear" % [lat, c])
		# The crossing plate is solid from above across the whole width.
		var tc := b.sample_transform(c)
		for lat in [-half, 0.0, half]:
			var p: Vector3 = tc.origin + tc.basis.x * lat
			assert_true(_hits_group(_ray_hit(b, p + Vector3.UP * 3.0, p + Vector3.DOWN * 3.0), "Road"),
				"crossing plate under lane %.1f m" % lat)
		# The arena still has walls: a sideways ray from just before the crossing hits one.
		var t := b.sample_transform(c - 40.0)
		var p := t.origin + t.basis.y * 0.8
		assert_true(_hits_group(_ray_hit(b, p, p + t.basis.x * 30.0), "track_wall"), "walls exist beside the branch")


func test_circuit_lanes_clear_and_walled_all_lap():
	for v in CIRCUITS.size():
		var d := _def(CIRCUITS[v])
		if d == null:
			continue
		var b := _build(d, Vector3(-8000.0 * (v + 1), 0.0, 0.0))
		await wait_physics_frames(3)
		var half := d.road_width * 0.5 - 0.5
		var blocked := 0
		var unwalled := 0
		var early_wall := 0
		var o := 0.0
		while o < b.length:
			var t0 := b.sample_transform(o)
			var t1 := b.sample_transform(o + 2.0)
			for lat in [-half, 0.0, half]:
				var p0: Vector3 = t0.origin + t0.basis.x * lat + t0.basis.y * 0.8
				var p1: Vector3 = t1.origin + t1.basis.x * lat + t1.basis.y * 0.8
				if _hits_group(_ray_hit(b, p0, p1), "track_wall"):
					blocked += 1
			if fmod(o, 50.0) < 1.0:
				var c := t0.origin + t0.basis.y * 0.8
				for side in [-1.0, 1.0]:
					var edge := b.edge_lateral_at(o, int(side))
					var hit := _ray_hit(b, c, c + t0.basis.x * side * (edge + 3.0))
					if not _hits_group(hit, "track_wall"):
						unwalled += 1
					elif (hit.position - c).length() < edge - 0.6:
						early_wall += 1
			o += 2.0
		assert_eq(blocked, 0, "%s: no wall stands in any lane" % CIRCUITS[v])
		assert_eq(unwalled, 0, "%s: walls on both sides all the way round" % CIRCUITS[v])
		assert_eq(early_wall, 0, "%s: walls stand at the outer edge of the run-off" % CIRCUITS[v])


func test_circuits_have_runoff_and_kerb_data_per_point():
	var steepest := 0.0
	for id in CIRCUITS:
		var d := _def(id)
		if d == null:
			continue
		var n := d.points.size()
		assert_eq(d.runoff_left.size(), n, "%s run-off left per point" % id)
		assert_eq(d.runoff_right.size(), n, "%s run-off right per point" % id)
		assert_eq(d.kerb_flags.size(), n, "%s kerb flags per point" % id)
		assert_true(d.runoff_group in ["Grass", "Dirt"], "%s run-off is grass or dirt" % id)
		for w in d.runoff_left + d.runoff_right:
			assert_between(w, 3.0, 8.0, "%s run-off width" % id)
		for t in d.tilt_degrees:
			assert_lt(absf(t), 8.01, "%s camber at most 8 degrees" % id)
			steepest = maxf(steepest, absf(t))
	assert_gt(steepest, 6.5, "fast corners are cambered up to 8 degrees")


func test_rays_down_hit_runoff_and_raised_kerbs():
	for v in CIRCUITS.size():
		var id: String = CIRCUITS[v]
		var d := _def(id)
		if d == null:
			continue
		var b := _build(d, Vector3(-8000.0 * (v + 1), 0.0, 8000.0))
		await wait_physics_frames(3)
		var n := b.ring_frames.size()
		var off_runoff := 0
		var not_coplanar := 0
		var kerb_rings := 0
		var kerb_misses := 0
		var worst_kerb := 0.0
		for i in range(0, n, 5):
			if b.ring_skipped[i] == 1:
				continue
			# A little past the ring, so rays do not graze the edge between two triangles.
			var f: Transform3D = b.sample_transform(b.ring_offsets[i] + 0.6)
			for side: int in [-1, 1]:
				var mid := b.half_total + b.runoff_width(i, side) * 0.5
				var p := f.origin + f.basis.x * side * mid
				var hit := _ray_hit(b, p + f.basis.y * 2.0, p - f.basis.y * 2.0)
				if not _hits_group(hit, d.runoff_group):
					off_runoff += 1
					gut.p("%s ring %d side %d: run-off ray hit %s" % [id, i, side, hit.get("collider")])
				# Either side of the shoulder edge the road and the run-off meet without a step.
				var e_in := f.origin + f.basis.x * side * (b.half_total - 0.05)
				var e_out := f.origin + f.basis.x * side * (b.half_total + 0.05)
				var h_in := _ray_hit(b, e_in + f.basis.y, e_in - f.basis.y)
				var h_out := _ray_hit(b, e_out + f.basis.y, e_out - f.basis.y)
				if h_in.is_empty() or h_out.is_empty() or absf((h_in.position - h_out.position).dot(f.basis.y)) > 0.02:
					not_coplanar += 1
					gut.p("%s ring %d side %d: edge rays hit %s and %s" % [id, i, side, h_in.get("collider"), h_out.get("collider")])
				if b.kerb_height(i, side) < TrackBuilder.KERB_HEIGHT:
					continue
				kerb_rings += 1
				var k := f.origin + f.basis.x * side * (b.half_road + b.half_kerb) * 0.5
				var kh := _ray_hit(b, k + f.basis.y * 2.0, k - f.basis.y * 2.0)
				if not _hits_group(kh, "Kerb"):
					kerb_misses += 1
				else:
					worst_kerb = maxf(worst_kerb, (kh.position - k).dot(f.basis.y))
		assert_eq(off_runoff, 0, "%s: rays down at the run-off midpoint hit %s" % [id, d.runoff_group])
		assert_eq(not_coplanar, 0, "%s: run-off is level with the road edge" % id)
		assert_gt(kerb_rings, 10, "%s has raised kerbs" % id)
		assert_eq(kerb_misses, 0, "%s: rays down at the kerb hit Kerb" % id)
		assert_lt(worst_kerb, 0.06, "%s: kerb top at most 6 cm above the road" % id)


## A frictionless box sent along the wall at 100 km/h and 10 degrees must keep sliding:
## no stop at joints, no launch, and it stays on the track side of the wall.
func test_walls_let_a_car_slide_and_hold_it():
	for v in CIRCUITS.size():
		var id: String = CIRCUITS[v]
		var d := _def(id)
		if d == null:
			continue
		# Near the world origin: far out, single-precision contacts get too coarse to judge sliding.
		var b := _build(d, Vector3(0.0, 0.0, 1500.0 * v))
		await wait_physics_frames(3)
		var probes := []
		# The lap seam plus the straightest stretches spread round the lap, on both sides.
		var spots := [b.length - 12.0]
		for k in 6:
			spots.append(_straightest_near(b, b.length * (k + 0.5) / 6.0))
		for o in spots:
			for side: int in [-1, 1]:
				probes.append(_launch_box(b, o, side, 27.8, 10.0))
		# A steep fast hit must not go through (started clear of the sliding boxes).
		probes.append(_launch_box(b, spots[1] - 30.0, 1, 30.0, 45.0))
		probes.append(_launch_box(b, spots[2] - 30.0, -1, 30.0, 45.0))
		for f in 120:
			await wait_physics_frames(1)
			for pr in probes:
				# Height of the box centre above the road plane under it (0.4 m at rest).
				pr["at"] = b.closest_offset(pr["body"].global_position, pr.get("at", pr["offset"]))
				var road := b.sample_transform(pr["at"])
				pr["rise"] = maxf(pr.get("rise", 0.0), (pr["body"].global_position - road.origin).dot(road.basis.y))
		for pr in probes:
			var body: RigidBody3D = pr["body"]
			var o := b.closest_offset(body.global_position, pr["offset"], 60.0)
			var f: Transform3D = b.sample_transform(o)
			var lateral: float = (body.global_position - f.origin).dot(f.basis.x) * pr["side"]
			var edge: float = b.edge_lateral_at(o, pr["side"])
			assert_lt(lateral, edge + 0.2, "%s: wall at %.0f m side %d holds the box" % [id, pr["offset"], pr["side"]])
			if pr["angle"] < 20.0:
				assert_gt(body.linear_velocity.length(), 0.6 * pr["speed"],
					"%s: box keeps sliding along the wall at %.0f m side %d" % [id, pr["offset"], pr["side"]])
			assert_lt(pr["rise"], 1.0, "%s: box at %.0f m side %d angle %.0f is not launched off the wall" % [
				id, pr["offset"], pr["side"], pr["angle"]])


## Offset within 60 m of around where the road bends least over the next 40 m.
func _straightest_near(b: TrackBuilder, around: float) -> float:
	var best := around
	var best_turn := INF
	var o := around - 60.0
	while o <= around + 60.0:
		var t0 := -b.sample_transform(o).basis.z
		var t1 := -b.sample_transform(o + 40.0).basis.z
		var turn := t0.angle_to(t1)
		if turn < best_turn:
			best_turn = turn
			best = o
		o += 5.0
	return wrapf(best, 0.0, b.length)


func _launch_box(b: TrackBuilder, offset: float, side: int, speed: float, angle_deg: float) -> Dictionary:
	var f := b.sample_transform(offset)
	var edge := b.edge_lateral_at(offset, side)
	var body := RigidBody3D.new()
	body.mass = 1200.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.0
	body.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 0.8, 4.4)
	cs.shape = box
	body.add_child(cs)
	add_child_autofree(body)
	body.global_transform = Transform3D(f.basis, f.origin + f.basis.x * side * (edge - 2.4) + f.basis.y * 0.45)
	var a := deg_to_rad(angle_deg)
	body.linear_velocity = (-f.basis.z * cos(a) + f.basis.x * side * sin(a)) * speed
	return {"body": body, "offset": offset, "side": side, "speed": speed, "angle": angle_deg, "up": f.basis.y}


func test_car_transform_follows_road_camber_and_pitch():
	var d := _circle_def(80.0)
	for i in d.tilt_degrees.size():
		d.tilt_degrees[i] = 6.0
	var b := _build(d)
	for k in 12:
		var o := b.length * k / 12.0
		var xf := RaceUtil.car_transform_at(b.curve, b.length, o, 0.0)
		var road := b.frame_at(o)
		assert_gt(xf.basis.y.dot(road.basis.y), 0.9995, "up matches the 6 degree camber at %.0f m" % o)
		assert_gt(xf.basis.y.dot(Vector3.UP), 0.99, "still near upright at %.0f m" % o)
	var hill := _build(_def(CIRCUITS[0]), Vector3(0, 0, -9000))
	var worst_up := 1.0
	var worst_fwd := 1.0
	for k in 60:
		var o := hill.length * k / 60.0
		var xf := RaceUtil.car_transform_at(hill.curve, hill.length, o, 0.0)
		var road := hill.frame_at(o)
		worst_up = minf(worst_up, xf.basis.y.dot(road.basis.y))
		worst_fwd = minf(worst_fwd, xf.basis.z.dot(road.basis.z))
	assert_gt(worst_up, 0.995, "up follows the road's pitch and tilt all lap")
	assert_gt(worst_fwd, 0.9995, "nose follows the road's pitch all lap")


## Old Town flicker: no two building footprints in the town may overlap.
func test_old_town_building_footprints_do_not_overlap():
	var d := _def("old_town")
	if d == null:
		return
	var b := _build(d, Vector3(0, 0, 9000))
	# The headless renderer keeps no instance data, so place the scenery again
	# (same seed, same result) and read the queued building instances.
	var s := TrackScenery.new()
	s._run(b)
	var boxes := []
	for key in s.batches:
		var batch: Dictionary = s.batches[key]
		if batch["mesh"] != "building":
			continue
		for t: Transform3D in batch["xf"]:
			var c := Vector2(t.origin.x, t.origin.z)
			var ax := Vector2(t.basis.x.x, t.basis.x.z) * 0.5
			var az := Vector2(t.basis.z.x, t.basis.z.z) * 0.5
			boxes.append(PackedVector2Array([c - ax - az, c + ax - az, c + ax + az, c - ax + az]))
	assert_gt(boxes.size(), 150, "the town has its buildings")
	var overlaps := 0
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			if boxes[i][0].distance_to(boxes[j][0]) > 60.0:
				continue
			for poly in Geometry2D.intersect_polygons(boxes[i], boxes[j]):
				var area := 0.0
				for k in poly.size():
					area += poly[k].cross(poly[(k + 1) % poly.size()])
				if absf(area) * 0.5 > 0.01:
					if overlaps == 0:
						gut.p("first overlap: %s and %s" % [boxes[i], boxes[j]])
					overlaps += 1
	assert_eq(overlaps, 0, "building footprints overlap %d times" % overlaps)


func _probe_count(level: int) -> int:
	var settings := get_node("/root/Settings")
	var saved: int = settings.preset
	# Set the field directly: set_preset() would write the renderer override and the user's settings.
	settings.preset = level
	var d := _def("crash_arena")
	var b := _build(d, Vector3(0, 0, -9000))
	settings.preset = saved
	return b.find_children("*", "ReflectionProbe", true, false).size()


func test_low_preset_builds_no_reflection_probe():
	assert_eq(_probe_count(2), 0, "Low makes no probe")
	assert_eq(_probe_count(3), 0, "Medium makes no probe")


func test_high_preset_builds_one_reflection_probe():
	assert_eq(_probe_count(4), 1, "High makes one probe")

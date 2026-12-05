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
					if not _hits_group(_ray_hit(b, c, c + t0.basis.x * side * (b.half_total + 3.0)), "track_wall"):
						unwalled += 1
			o += 2.0
		assert_eq(blocked, 0, "%s: no wall stands in any lane" % CIRCUITS[v])
		assert_eq(unwalled, 0, "%s: walls on both sides all the way round" % CIRCUITS[v])

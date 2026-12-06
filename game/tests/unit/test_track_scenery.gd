extends GutTest
## Roadside scenery, sky and fog of the built venues.

const CIRCUITS := ["alpine_pass", "riviera_coast", "old_town"]
const ARENA := "crash_arena"
## Objects counted as "near the road" stand at most this far beyond the run-off edge, metres.
const NEAR_BAND := 25.0
## Near-road objects per 100 m of track (both sides together): trees, rocks,
## posts, signs, fences and buildings. The reference has a treeline of 20-40
## trees per 100 m per side plus a small prop every 10-30 m.
const MIN_NEAR_PER_100M := 30.0
## Small props alone (posts, signs, fence panels, bollards, rocks) per 100 m: one every 10-30 m per side.
const MIN_PROPS_PER_100M := 8.0
const PROP_KEYS := ["marker", "sign", "board", "fence", "bollard", "rock"]
## Fog colour may differ from the horizon colour by at most this RGB distance.
const FOG_TOLERANCE := 0.15

var _tracks := {}


func before_all():
	for id in CIRCUITS + [ARENA]:
		var d: TrackDef = load("res://tracks/%s/track_def.tres" % id)
		var b := TrackBuilder.new()
		b.def = d
		add_child(b)
		# The headless renderer keeps no instance data, so place the scenery again
		# (same seed, same result) and read the queued instances.
		var s := TrackScenery.new()
		s._run(b)
		_tracks[id] = {"b": b, "s": s}


func after_all():
	for id in _tracks:
		_tracks[id]["b"].free()
	_tracks.clear()


## Lateral distance of p beyond the run-off edge of the nearest road (negative inside the corridor).
func _beyond_edge(b: TrackBuilder, p: Vector3) -> float:
	var o := b.closest_offset(p, -1.0)
	var n := b.ring_frames.size()
	var i := int(round(o / b.length * n)) % n
	var f := b.frame_at(o)
	var d := p - f.origin
	var lat := Vector2(d.x, d.z).dot(Vector2(f.basis.x.x, f.basis.x.z).normalized())
	var side := -1 if lat < 0.0 else 1
	return absf(lat) - b.edge_lateral(i, side)


func _instances(s: TrackScenery) -> Array:
	var out := []
	for key in s.batches:
		var bt: Dictionary = s.batches[key]
		for t: Transform3D in bt["xf"]:
			out.append([bt["mesh"], t.origin])
	return out


func test_scenery_is_dense_near_the_road():
	for id in CIRCUITS:
		var b: TrackBuilder = _tracks[id]["b"]
		var near := 0
		var props := 0
		for inst in _instances(_tracks[id]["s"]):
			if inst[0] in ["mountain", "headland", "skyline"]:
				continue
			var beyond := _beyond_edge(b, inst[1])
			if beyond < 0.0 or beyond > NEAR_BAND:
				continue
			near += 1
			if inst[0] in PROP_KEYS:
				props += 1
		var per := near / (b.length / 100.0)
		var props_per := props / (b.length / 100.0)
		gut.p("%s: %.1f near-road objects and %.1f props per 100 m" % [id, per, props_per])
		assert_gt(per, MIN_NEAR_PER_100M, "%s near-road objects per 100 m" % id)
		assert_gt(props_per, MIN_PROPS_PER_100M, "%s small props per 100 m" % id)


func test_no_scenery_inside_the_road_and_runoff_corridor():
	for id in CIRCUITS + [ARENA]:
		var b: TrackBuilder = _tracks[id]["b"]
		var inside := 0
		var worst := INF
		for inst in _instances(_tracks[id]["s"]):
			if inst[0] in ["mountain", "headland", "skyline"]:
				continue
			var beyond := _beyond_edge(b, inst[1])
			worst = minf(worst, beyond)
			if beyond < 0.0:
				inside += 1
		assert_eq(inside, 0, "%s: %d objects inside the corridor (worst %.2f m)" % [id, inside, worst])


func test_every_instanced_batch_has_a_draw_distance():
	for id in CIRCUITS + [ARENA]:
		var b: TrackBuilder = _tracks[id]["b"]
		var count := 0
		var missing := 0
		for mmi in b.find_children("*", "MultiMeshInstance3D", true, false):
			count += 1
			if mmi.visibility_range_end <= 0.0:
				missing += 1
		assert_gt(count, 0, "%s has instanced scenery" % id)
		assert_eq(missing, 0, "%s: %d of %d batches have no visibility range" % [id, missing, count])


func test_scenery_density_is_tunable():
	var d: TrackDef = load("res://tracks/alpine_pass/track_def.tres")
	var b := TrackBuilder.new()
	b.def = d
	b.scenery_density = 0.5
	b.position = Vector3(0, 0, 12000)
	add_child_autofree(b)
	var s := TrackScenery.new()
	s._run(b)
	var full: int = _instances(_tracks["alpine_pass"]["s"]).size()
	var half: int = _instances(s).size()
	assert_lt(half, full * 0.75, "half density places clearly fewer objects (%d vs %d)" % [half, full])


func test_fog_is_on_and_tinted_to_the_horizon():
	for id in CIRCUITS + [ARENA]:
		var b: TrackBuilder = _tracks[id]["b"]
		var we: WorldEnvironment = b.get_node("WorldEnvironment")
		var env := we.environment
		assert_true(env.fog_enabled, "%s has fog" % id)
		var f := env.fog_light_color
		var h: Color = b.def.sky_horizon
		var dist := Vector3(f.r - h.r, f.g - h.g, f.b - h.b).length()
		assert_lt(dist, FOG_TOLERANCE, "%s fog colour is within %.2f of the horizon (%.3f)" % [id, FOG_TOLERANCE, dist])
		if id != ARENA:
			assert_eq(env.fog_mode, Environment.FOG_MODE_DEPTH, "%s fog grows with distance" % id)
			assert_between(env.fog_depth_begin, 150.0, 250.0, "%s fog starts 150-250 m out" % id)


func test_sun_sits_low_over_the_horizon():
	for id in CIRCUITS + [ARENA]:
		var d: TrackDef = _tracks[id]["b"].def
		assert_between(d.sun_elevation, 0.0, 10.0, "%s sun elevation is golden hour" % id)

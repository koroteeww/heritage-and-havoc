extends GutTest
## Race flow on a 628 m circle with three cars; cars are moved by hand.

const RADIUS := 100.0

var track: FakeTrack
var rm: RaceManager


class FakeTrack extends Node:
	var curve: Curve3D
	var length: float
	func closest_offset(pos: Vector3, _last: float, _window := 30.0) -> float:
		return curve.get_closest_offset(pos)
	func checkpoint_offsets() -> PackedFloat32Array:
		return PackedFloat32Array([0.0, length * 0.25, length * 0.5, length * 0.75])


func before_each():
	track = FakeTrack.new()
	track.curve = Curve3D.new()
	for i in 65:
		var a := TAU * i / 64.0
		track.curve.add_point(Vector3(cos(a) * RADIUS, 0, sin(a) * RADIUS))
	track.length = track.curve.get_baked_length()
	add_child_autofree(track)
	rm = RaceManager.new()
	rm.track = track
	rm.laps = 1
	add_child_autofree(rm)


func _car(start_offset: float) -> RigidBody3D:
	var c := RigidBody3D.new()
	c.freeze = true
	add_child_autofree(c)
	c.global_position = track.curve.sample_baked(fposmod(start_offset, track.length))
	return c


func _move(car: Node3D, offset: float) -> void:
	car.global_position = track.curve.sample_baked(fposmod(offset, track.length))


## Advance the race until state changes away from countdown.
func _start_race() -> void:
	for i in 400:
		rm._physics_process(1.0 / 120.0)
		if rm.state == RaceManager.State.RACING:
			return


## Drive a car forward along the circle from `from` by `meters`.
func _drive(car: Node3D, from: float, meters: float) -> float:
	var off := from
	var steps := int(meters / 5.0)
	for i in steps:
		off += 5.0
		_move(car, off)
		rm._physics_process(0.05)
	return off


func test_countdown_ticks_then_starts():
	var ticks: Array = []
	rm.countdown_tick.connect(func(v): ticks.append(v))
	rm.add_car(_car(-10), "P", true, "x")
	_start_race()
	assert_eq(ticks, [3, 2, 1, 0])
	assert_eq(rm.state, RaceManager.State.RACING)


func test_player_finishing_opens_results_within_ten_seconds():
	var p := _car(-10)
	var a := _car(-20)
	rm.add_car(p, "P", true, "x")
	rm.add_car(a, "AI", false, "x")
	_start_race()
	_drive(p, -10, track.length + 30)
	assert_eq(rm.state, RaceManager.State.ENDING)
	var results: Array = []
	rm.results_ready.connect(func(r): results.append_array(r))
	for i in 1300:
		rm._physics_process(1.0 / 120.0)
	assert_eq(rm.state, RaceManager.State.DONE)
	assert_eq(results.size(), 2)
	assert_true(results[0]["is_player"])
	assert_false(results[1]["finished"], "unfinished AI is ranked by progress, not waited for")


func test_player_wrecked_ends_race_with_player_dnf():
	var p := _car(-10)
	var a := _car(-20)
	rm.add_car(p, "P", true, "x")
	rm.add_car(a, "AI", false, "x")
	_start_race()
	_drive(a, -20, 60)
	rm.mark_dnf(p)
	var results: Array = []
	rm.results_ready.connect(func(r): results.append_array(r))
	for i in 1300:
		rm._physics_process(1.0 / 120.0)
	assert_eq(results.size(), 2)
	assert_true(results[1]["is_player"])
	assert_true(results[1]["dnf"])


func test_wrecked_ai_does_not_hold_race_open():
	var p := _car(-10)
	var a := _car(-20)
	rm.add_car(p, "P", true, "x")
	rm.add_car(a, "AI", false, "x")
	_start_race()
	rm.mark_dnf(a)
	_drive(p, -10, track.length + 30)
	rm._physics_process(0.01)
	assert_eq(rm.state, RaceManager.State.DONE, "everyone else is out, so results come at once")


func test_positions_follow_progress():
	var p := _car(-10)
	var a := _car(-20)
	var ep := rm.add_car(p, "P", true, "x")
	var ea := rm.add_car(a, "AI", false, "x")
	_start_race()
	_drive(a, -20, 200)
	assert_eq(rm.position_of(ea), 1)
	assert_eq(rm.position_of(ep), 2)


func test_wrong_way_flags_after_driving_backwards():
	var p := RigidBody3D.new()
	p.freeze = true
	add_child_autofree(p)
	_move(p, 100)
	rm.add_car(p, "P", true, "x")
	_start_race()
	var a: Vector3 = track.curve.sample_baked(100)
	var b: Vector3 = track.curve.sample_baked(103)
	p.linear_velocity = -(b - a).normalized() * 10.0
	for i in 240:
		rm._update_wrong_way(1.0 / 120.0)
	assert_true(rm.player_wrong_way)


class BuilderLikeTrack extends Node:
	var curve: Curve3D
	var length: float
	var _cps: Array = []
	func closest_offset(pos: Vector3, _last: float, _window := 30.0) -> float:
		return curve.get_closest_offset(pos)
	func get_start_offset() -> float:
		return 100.0
	func get_checkpoints() -> Array:
		return _cps


func test_start_line_comes_from_the_track_builder_checkpoints():
	var t := BuilderLikeTrack.new()
	t.curve = track.curve
	t.length = track.length
	for off in [100.0, 250.0, 400.0]:
		var a := Area3D.new()
		a.set_meta("offset", off)
		t._cps.append(a)
		add_child_autofree(a)
	add_child_autofree(t)
	var m := RaceManager.new()
	m.track = t
	add_child_autofree(m)
	assert_eq(m._checkpoint_offsets(), PackedFloat32Array([100.0, 250.0, 400.0]))


func test_derby_ignores_laps_so_driving_the_loop_never_ends_it():
	rm.derby = true
	var p := _car(-10)
	var a := _car(-20)
	rm.add_car(p, "P", true, "x")
	rm.add_car(a, "AI", false, "x")
	var laps_seen: Array = []
	rm.lap_completed.connect(func(_e, lap, _t): laps_seen.append(lap))
	_start_race()
	_drive(p, -10, track.length * 3 + 30)
	assert_eq(rm.state, RaceManager.State.RACING, "only the derby rules end a derby")
	assert_eq(laps_seen, [], "no LAP notices in a derby")


func test_derby_never_flags_wrong_way():
	rm.derby = true
	var p := RigidBody3D.new()
	p.freeze = true
	add_child_autofree(p)
	_move(p, 100)
	rm.add_car(p, "P", true, "x")
	_start_race()
	var a: Vector3 = track.curve.sample_baked(100)
	var b: Vector3 = track.curve.sample_baked(103)
	p.linear_velocity = -(b - a).normalized() * 10.0
	for i in 240:
		rm._physics_process(1.0 / 120.0)
	assert_false(rm.player_wrong_way, "either direction is fair in a derby")


func test_derby_tracks_a_car_that_jumps_to_another_part_of_the_loop():
	rm.derby = true
	var p := _car(0)
	var e := rm.add_car(p, "P", true, "x")
	_start_race()
	_move(p, 300.0)  # far outside the 30 m search window, like taking the other branch of a figure 8
	rm._physics_process(1.0 / 120.0)
	assert_almost_eq(float(e["offset"]), 300.0, 2.0)

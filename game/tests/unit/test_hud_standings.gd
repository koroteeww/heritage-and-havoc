extends GutTest
## Live standings panel: which rows show, gaps in seconds, derby points.

const Hud := preload("res://race/hud.gd")


func _entry(name: String, distance: float, is_player := false, dnf := false) -> Dictionary:
	var t := LapTracker.new()
	t.setup(1000.0, PackedFloat32Array([0.0]), 3, 0.0)
	t.started = true
	t.race_distance = distance
	t.completed_laps = int(distance / 1000.0)
	return {"name": name, "car_id": "c64_coupe", "is_player": is_player, "dnf": dnf, "tracker": t,
		"car": null, "speed": 30.0}


func _speed(e: Dictionary) -> float:
	return e["speed"]


func test_gap_is_distance_over_follower_speed():
	assert_almost_eq(Hud.gap_seconds(30.0, 30.0), 1.0, 0.001)
	assert_eq(Hud.format_gap(1.0), "+1.0")


func test_a_stopped_follower_gets_a_clamped_gap_not_infinity():
	var g: float = Hud.gap_seconds(30.0, 0.0)
	assert_true(is_finite(g))
	assert_lte(g, Hud.MAX_GAP)


func test_race_rows_show_lap_for_the_leader_and_gap_to_the_car_ahead():
	var standings := [_entry("A", 1530.0), _entry("B", 1500.0, true), _entry("C", 1440.0)]
	var rows: Array = Hud.race_rows(standings, 3, _speed)
	assert_eq(rows[0]["status"], "lap")
	assert_eq(rows[0]["lap"], 2)
	assert_eq(rows[1]["status"], "gap")
	assert_almost_eq(rows[1]["gap"], 1.0, 0.001)
	assert_almost_eq(rows[2]["gap"], 2.0, 0.001, "gap is to the car directly ahead, not the leader")
	assert_true(rows[1]["is_player"])
	assert_eq(rows[1]["car"], "Halden 64 Coupe")


func test_finished_and_wrecked_cars_are_marked():
	var done := _entry("A", 3000.0)
	done["tracker"].is_finished = true
	var standings := [done, _entry("B", 2900.0), _entry("C", 800.0, false, true)]
	var rows: Array = Hud.race_rows(standings, 3, _speed)
	assert_eq(rows[0]["status"], "fin")
	assert_eq(rows[2]["status"], "out")


func test_with_twelve_cars_and_the_player_eleventh_rows_one_to_eight_plus_the_player_show():
	var rows: Array = Hud.visible_rows(12, 10)
	assert_eq(rows, [0, 1, 2, 3, 4, 5, 6, 7, 10])


func test_player_inside_the_top_eight_adds_no_extra_row():
	assert_eq(Hud.visible_rows(6, 5), [0, 1, 2, 3, 4, 5])


class FakeTrack extends Node:
	var curve := Curve3D.new()
	var length := 100.0
	func closest_offset(_p: Vector3, _l: float, _w := 30.0) -> float:
		return 0.0


func test_derby_rows_list_points_descending_and_mark_wrecked_cars():
	var track := FakeTrack.new()
	track.curve.add_point(Vector3.ZERO)
	track.curve.add_point(Vector3(0, 0, 100))
	add_child_autofree(track)
	var rm := RaceManager.new()
	rm.track = track
	rm.derby = true
	add_child_autofree(rm)
	var cars := []
	for i in 3:
		var c := RigidBody3D.new()
		c.freeze = true
		add_child_autofree(c)
		var dm := DamageModel.new()
		dm.name = "DamageModel"
		c.add_child(dm)
		rm.add_car(c, "car%d" % i, i == 0, "c64_coupe")
		cars.append(c)
	var derby := DerbyManager.new()
	add_child_autofree(derby)
	derby.setup(rm, cars, cars[0])
	derby.points[cars[0]] = 1
	derby.points[cars[1]] = 4
	derby.points[cars[2]] = 6
	DamageModel.of(cars[2]).wrecked = true
	derby.wreck_order.append(cars[2])
	var rows: Array = Hud.derby_rows(derby)
	assert_eq(rows.map(func(r): return r["name"]), ["car1", "car0", "car2"])
	assert_eq(rows[0]["points"], 4)
	assert_false(rows[0]["wrecked"])
	assert_true(rows[2]["wrecked"])
	assert_true(rows[1]["is_player"])

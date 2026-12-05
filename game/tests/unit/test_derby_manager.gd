extends GutTest

const DerbyScript := preload("res://race/derby_manager.gd")

var cars: Array = []
var derby
var rm: RaceManager


class FakeTrack extends Node:
	var curve := Curve3D.new()
	var length := 100.0
	func closest_offset(_p: Vector3, _l: float, _w := 30.0) -> float:
		return 0.0


func before_each():
	cars.clear()
	var track := FakeTrack.new()
	track.curve.add_point(Vector3.ZERO)
	track.curve.add_point(Vector3(0, 0, 100))
	add_child_autofree(track)
	rm = RaceManager.new()
	rm.track = track
	add_child_autofree(rm)
	for i in 3:
		var c := RigidBody3D.new()
		c.freeze = true
		add_child_autofree(c)
		var dm := DamageModel.new()
		dm.name = "DamageModel"
		c.add_child(dm)
		rm.add_car(c, "car%d" % i, i == 0, "x")
		cars.append(c)
	derby = DerbyScript.new()
	add_child_autofree(derby)
	derby.setup(rm, cars, cars[0])


func _wreck(c: Node) -> void:
	var dm := DamageModel.of(c)
	for i in 6:
		dm.apply_impact(Vector3.ZERO, Vector3.FORWARD, 25.0)


func test_hit_by_another_car_scores_one_point():
	DamageModel.of(cars[1]).apply_impact(Vector3.ZERO, Vector3.FORWARD, 12.0, cars[0])
	assert_eq(derby.points[cars[0]], 1)


func test_two_alive_one_wrecked_does_not_end():
	_wreck(cars[2])
	assert_false(derby.over)
	assert_eq(derby.alive_count(), 2)


func test_last_car_running_wins():
	_wreck(cars[2])
	_wreck(cars[1])
	assert_true(derby.over)
	var r: Array = derby.ranking()
	assert_eq(r[0], cars[0])
	assert_eq(r[1], cars[1], "the car wrecked last places above the one wrecked first")

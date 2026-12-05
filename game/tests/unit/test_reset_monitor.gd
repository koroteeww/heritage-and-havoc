extends GutTest


func _circle(radius := 100.0) -> Curve3D:
	var c := Curve3D.new()
	for i in 64:
		var a := TAU * i / 64.0
		c.add_point(Vector3(cos(a) * radius, 0, sin(a) * radius))
	c.add_point(Vector3(radius, 0, 0))
	return c


func test_upright_is_not_flipped():
	assert_false(ResetMonitor.is_flipped(Vector3.UP))


func test_on_its_roof_is_flipped():
	assert_true(ResetMonitor.is_flipped(Vector3.DOWN))
	assert_true(ResetMonitor.is_flipped(Vector3.RIGHT))


func test_far_from_road_is_out_of_bounds():
	assert_true(ResetMonitor.is_out_of_bounds(Vector3(0, 0, 100), Vector3.ZERO))
	assert_false(ResetMonitor.is_out_of_bounds(Vector3(0, 0.5, 6), Vector3.ZERO))


func test_fallen_below_road_is_out_of_bounds():
	assert_true(ResetMonitor.is_out_of_bounds(Vector3(0, -20, 0), Vector3.ZERO))


func test_reset_transform_is_on_curve_upright_and_facing_along_it():
	var c := _circle()
	var length := c.get_baked_length()
	var xf := RaceUtil.car_transform_at(c, length, 50.0, 0.8)
	var on_curve := c.sample_baked(50.0, true)
	assert_almost_eq(xf.origin.distance_to(on_curve + Vector3.UP * 0.8), 0.0, 0.01)
	assert_almost_eq(xf.basis.y.dot(Vector3.UP), 1.0, 0.001)
	var tangent := (c.sample_baked(52.0, true) - on_curve).normalized()
	assert_gt((-xf.basis.z).dot(tangent), 0.99, "the car's nose (-Z) points along the race direction")


func test_reset_keeps_lap_state_and_zeroes_velocity():
	var car := RigidBody3D.new()
	add_child_autofree(car)
	car.set("throttle_input", 0.0)
	var tracker := LapTracker.new()
	tracker.completed_laps = 2
	var mon := ResetMonitor.new()
	var track := Node.new()
	track.set_meta("x", 1)
	car.add_child(mon)
	var c := _circle()
	var fake := FakeTrack.new()
	fake.curve = c
	fake.length = c.get_baked_length()
	add_child_autofree(fake)
	mon.track = fake
	mon.offset_source = func(): return 30.0
	car.linear_velocity = Vector3(10, 5, 0)
	mon._do_reset()
	assert_eq(car.linear_velocity, Vector3.ZERO)
	assert_eq(tracker.completed_laps, 2)
	assert_eq(car.collision_layer, RaceUtil.GHOST_LAYER)
	track.free()


class FakeTrack extends Node:
	var curve: Curve3D
	var length: float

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


func test_reset_zeroes_velocity_and_ghosts_the_car():
	var car := RigidBody3D.new()
	add_child_autofree(car)
	car.set("throttle_input", 0.0)
	var mon := ResetMonitor.new()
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
	assert_eq(car.collision_layer, RaceUtil.GHOST_LAYER)


func test_a_wrecked_car_on_its_roof_is_left_where_it_is():
	var car := RigidBody3D.new()
	car.freeze = true
	add_child_autofree(car)
	car.rotation = Vector3(PI, 0, 0)  # upside down
	car.global_position = Vector3(100, 0.5, 0)
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	dm.wrecked = true
	var mon := ResetMonitor.new()
	car.add_child(mon)
	var c := _circle()
	var fake := FakeTrack.new()
	fake.curve = c
	fake.length = c.get_baked_length()
	add_child_autofree(fake)
	mon.track = fake
	mon.offset_source = func(): return 0.0
	mon.active = true
	for i in 360:
		mon._physics_process(1.0 / 120.0)
	assert_lt(car.global_basis.y.dot(Vector3.UP), 0.0, "a wreck stays on its roof")


func test_a_live_car_on_its_roof_is_reset_after_two_seconds():
	var car := FakeCar.new()
	car.freeze = true
	add_child_autofree(car)
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	var mon := ResetMonitor.new()
	car.add_child(mon)
	var c := _circle()
	var fake := FakeTrack.new()
	fake.curve = c
	fake.length = c.get_baked_length()
	add_child_autofree(fake)
	mon.track = fake
	mon.offset_source = func(): return 0.0
	mon.active = true
	car.global_transform = Transform3D(Basis(Vector3.RIGHT, PI), c.sample_baked(0.0, true) + Vector3.UP * 0.5)
	for i in 120 + 60:
		mon._physics_process(1.0 / 120.0)
	assert_lt(car.global_basis.y.dot(Vector3.UP), 0.0, "still on its roof after 1.5 s")
	for i in 120:
		mon._physics_process(1.0 / 120.0)
	assert_gt(car.global_basis.y.dot(Vector3.UP), 0.99, "put back on its wheels after 2 s")


class FakeCar extends RigidBody3D:
	var throttle_input := 0.0


class FakeTrack extends Node:
	var curve: Curve3D
	var length: float

extends GutTest
## Impact strength is measured as velocity change along the contact normal
## (the car's mass is fixed per car, so mass × Δv orders hits the same way).

var car: RigidBody3D
var dm: DamageModel


func before_each():
	car = RigidBody3D.new()
	car.mass = 1200.0
	car.freeze = true
	var body := MeshInstance3D.new()
	body.name = "body"
	body.mesh = BoxMesh.new()
	car.add_child(body)
	var bumper := MeshInstance3D.new()
	bumper.name = "bumper_front"
	bumper.mesh = BoxMesh.new()
	bumper.position = Vector3(0, 0, -2)
	car.add_child(bumper)
	var wheel := MeshInstance3D.new()
	wheel.name = "wheel_fl"
	wheel.mesh = CylinderMesh.new()
	car.add_child(wheel)
	add_child_autofree(car)
	dm = DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)


func test_tap_below_threshold_does_nothing():
	dm.apply_impact(Vector3(0, 0, -2), Vector3.BACK, 2.0)
	assert_eq(dm.damage, 0.0)
	assert_eq(dm.impact_points.size(), 0)


func test_harder_hit_dents_deeper():
	assert_gt(DamageModel.dent_for_dv(15.0).x, DamageModel.dent_for_dv(8.0).x)
	dm.apply_impact(Vector3(0, 0, -2), Vector3.BACK, 15.0)
	assert_eq(dm.impact_points.size(), 1)
	assert_gt(dm.damage, 0.0)


func test_ground_contact_on_road_is_ignored():
	var road := StaticBody3D.new()
	road.add_to_group("Road")
	add_child_autofree(road)
	assert_true(DamageModel.is_ground_contact(Vector3.UP, road))
	var wall := StaticBody3D.new()
	add_child_autofree(wall)
	assert_false(DamageModel.is_ground_contact(Vector3.UP, wall))
	assert_false(DamageModel.is_ground_contact(Vector3.RIGHT, road))


func test_run_off_and_kerbs_count_as_ground():
	for group in ["Grass", "Dirt", "Kerb"]:
		var ground := StaticBody3D.new()
		ground.add_to_group(group)
		add_child_autofree(ground)
		assert_true(DamageModel.is_ground_contact(Vector3.UP, ground), "%s is driveable ground" % group)


func test_landing_on_the_roof_is_an_impact():
	var road := StaticBody3D.new()
	road.add_to_group("Road")
	add_child_autofree(road)
	assert_false(DamageModel.is_ground_contact(Vector3.UP, road, Vector3.DOWN))
	assert_true(DamageModel.is_ground_contact(Vector3.UP, road, Vector3.UP))


func test_immunity_blocks_damage_from_contacts():
	DamageModel.grant_immunity(car, 5000)
	car.linear_velocity = Vector3(0, 0, 20)
	dm._physics_process(1.0 / 120.0)
	car.linear_velocity = Vector3.ZERO
	dm._physics_process(1.0 / 120.0)
	assert_eq(dm.damage, 0.0)


func test_immunity_counts_physics_time_under_slow_motion():
	DamageModel.grant_immunity(car, 1500)
	var step := 0.3 / 60.0  # one physics step at time scale 0.3
	for i in 290:  # 1.45 s of physics time, about 4.8 s of real time
		dm._physics_process(step)
	assert_true(DamageModel.is_immune(car), "still immune after 1.45 s of physics time")
	for i in 20:  # 1.55 s
		dm._physics_process(step)
	assert_false(DamageModel.is_immune(car), "immunity over after 1.55 s of physics time")


func test_two_close_impacts_merge_into_one_deeper_dent():
	dm.apply_impact(Vector3(0, 0, -2), Vector3.BACK, 8.0)
	dm.damage = 0.0
	dm.apply_impact(Vector3(0.2, 0, -2), Vector3.BACK, 8.0)
	assert_eq(dm.impact_points.size(), 1, "a hit within one radius of a dent joins it")
	assert_gt(dm.impact_dirs[0].w, DamageModel.dent_for_dv(8.0).x, "the joined dent is deeper than either hit")
	assert_gt(dm.impact_points[0].w, DamageModel.dent_for_dv(8.0).y, "and wider")


func test_repeated_hits_deepen_up_to_the_body_panel_cap():
	for i in 40:
		dm.damage = 0.0
		dm.apply_impact(Vector3(0, 0, -2), Vector3.BACK, 11.0)
	assert_eq(dm.impact_points.size(), 1)
	assert_almost_eq(dm.impact_dirs[0].w, DamageModel.DENT_MAX_DEPTH, 0.0001)
	assert_almost_eq(DamageModel.DENT_MAX_DEPTH, 0.25, 0.0001)


func test_forty_distinct_impacts_keep_the_deepest_thirty_two():
	var dvs: Array[float] = []
	for i in 40:
		dvs.append(4.0 + i * 0.2)
	var order := range(40)
	seed(7)
	order.shuffle()
	for k in order:
		dm.damage = 0.0
		dm.wrecked = false
		# 1 m apart on a 5 x 8 grid: further than any dent radius.
		dm.apply_impact(Vector3(float(k % 5) - 2.0, 0, float(k / 5) - 4.0), Vector3.BACK, dvs[k])
	assert_eq(dm.impact_points.size(), DamageModel.MAX_IMPACTS)
	var kept: Array[float] = []
	for d in dm.impact_dirs:
		kept.append(d.w)
	kept.sort()
	var want: Array[float] = []
	for i in range(8, 40):
		want.append(DamageModel.dent_for_dv(dvs[i]).x)
	for i in 32:
		assert_almost_eq(kept[i], want[i], 0.0001)


func test_trim_and_glass_dent_less_deep_than_body_panels():
	var lights := MeshInstance3D.new()
	lights.name = "lights_front"
	lights.mesh = BoxMesh.new()
	car.add_child(lights)
	dm._setup_materials()
	var body := car.find_child("body", true, false) as MeshInstance3D
	var body_mat := body.get_surface_override_material(0) as ShaderMaterial
	var lights_mat := lights.get_surface_override_material(0) as ShaderMaterial
	assert_almost_eq(float(body_mat.get_shader_parameter("max_depth")), DamageModel.DENT_MAX_DEPTH, 0.0001)
	assert_almost_eq(float(lights_mat.get_shader_parameter("max_depth")), DamageModel.TRIM_MAX_DEPTH, 0.0001)


func test_full_damage_wrecks_the_car():
	var wrecked := [false]
	dm.wrecked_changed.connect(func(w): wrecked[0] = w)
	for i in 6:
		dm.apply_impact(Vector3(0, 0, 2), Vector3.FORWARD, 25.0)
	assert_eq(dm.damage, 100.0)
	assert_true(dm.wrecked)
	assert_true(wrecked[0])
	assert_true(DamageModel.is_wrecked(car))


func test_power_drops_with_damage_and_never_below_floor():
	var last := 2.0
	for d in [0.0, 25.0, 50.0, 75.0, 100.0, 150.0]:
		var p := DamageModel.power_for(d)
		assert_true(p <= last)
		assert_true(p >= DamageModel.MIN_POWER)
		last = p


func test_bumper_detaches_once():
	var detached: Array = []
	dm.part_detached.connect(func(n): detached.append(n))
	for i in 3:
		dm.apply_impact(Vector3(0, 0, -2), Vector3.BACK, 14.0)
	assert_eq(detached.count("bumper_front"), 1)


func test_wheels_keep_their_material():
	var wheel := car.find_child("wheel_fl", true, false) as MeshInstance3D
	assert_null(wheel.get_surface_override_material(0))
	var body := car.find_child("body", true, false) as MeshInstance3D
	assert_true(body.get_surface_override_material(0) is ShaderMaterial)


## A real car (its wheels and upright assist) with a damage model, frozen in place.
func _real_car() -> Array:
	var real: CarBase = load("res://cars/c64_coupe/car.tscn").instantiate()
	real.freeze = true
	add_child_autofree(real)
	var d := DamageModel.new()
	d.name = "DamageModel"
	real.add_child(d)
	return [real, d]


func test_heavy_hit_at_the_front_left_bends_that_wheel():
	var pair := _real_car()
	var real: CarBase = pair[0]
	var d: DamageModel = pair[1]
	var fl: Wheel = real.front_left_wheel
	var fr: Wheel = real.front_right_wheel
	var toe_fl := fl.toe
	var toe_fr := fr.toe
	d.apply_impact(fl.wheel_node.global_position + Vector3(-0.3, 0, 0), Vector3.RIGHT, DamageModel.HEAVY_DV + 2.0)
	assert_ne(fl.toe, toe_fl, "the front-left wheel is knocked out of line")
	assert_eq(fr.toe, toe_fr, "the far wheel is untouched")
	assert_gt(d.steer_bias, 0.0, "the car pulls to the left, toward the bent wheel")
	assert_ne(fl.wheel_node.rotation.z, 0.0, "the bent wheel leans")


func test_bending_the_same_wheel_twice_does_not_add_up():
	var pair := _real_car()
	var real: CarBase = pair[0]
	var d: DamageModel = pair[1]
	var at: Vector3 = real.front_left_wheel.wheel_node.global_position
	d.apply_impact(at, Vector3.RIGHT, DamageModel.HEAVY_DV + 2.0)
	var toe: float = real.front_left_wheel.toe
	var bias := d.steer_bias
	d.apply_impact(at, Vector3.RIGHT, DamageModel.HEAVY_DV + 2.0)
	assert_eq(real.front_left_wheel.toe, toe)
	assert_eq(d.steer_bias, bias)


func test_light_or_rear_hits_bend_nothing():
	var pair := _real_car()
	var real: CarBase = pair[0]
	var d: DamageModel = pair[1]
	var toes := []
	for w in [real.front_left_wheel, real.front_right_wheel, real.rear_left_wheel, real.rear_right_wheel]:
		toes.append(w.toe)
	d.apply_impact(real.front_left_wheel.wheel_node.global_position, Vector3.RIGHT, DamageModel.HEAVY_DV - 1.0)
	d.apply_impact(real.rear_left_wheel.wheel_node.global_position, Vector3.RIGHT, DamageModel.HEAVY_DV + 4.0)
	var now := []
	for w in [real.front_left_wheel, real.front_right_wheel, real.rear_left_wheel, real.rear_right_wheel]:
		now.append(w.toe)
	assert_eq(now, toes)
	assert_eq(d.steer_bias, 0.0)


func test_heavy_hit_drops_the_upright_assist_for_three_seconds():
	var pair := _real_car()
	var real: CarBase = pair[0]
	var d: DamageModel = pair[1]
	var spring := real.stability_upright_spring
	var damping := real.stability_upright_damping
	assert_gt(spring, 0.0)
	assert_gt(damping, 0.0)
	var rear := real.global_position + Vector3(0, 0.5, 2.0)
	d.apply_impact(rear, Vector3.FORWARD, DamageModel.HEAVY_DV + 1.0)
	assert_eq(real.stability_upright_spring, 0.0)
	assert_eq(real.stability_upright_damping, 0.0)
	for i in 120 * 2:
		d._physics_process(1.0 / 120.0)
	assert_eq(real.stability_upright_spring, 0.0, "still off after 2 s")
	# A second heavy hit inside the window restarts it and keeps the car's own values.
	d.apply_impact(rear, Vector3.FORWARD, DamageModel.HEAVY_DV + 1.0)
	for i in 120 * 2:
		d._physics_process(1.0 / 120.0)
	assert_eq(real.stability_upright_spring, 0.0, "restarted by the second hit")
	for i in 120 * 1 + 2:
		d._physics_process(1.0 / 120.0)
	assert_almost_eq(real.stability_upright_spring, spring, 0.0001, "back to the car's own value")
	assert_almost_eq(real.stability_upright_damping, damping, 0.0001)


func test_a_hit_below_heavy_keeps_the_upright_assist():
	var pair := _real_car()
	var real: CarBase = pair[0]
	var d: DamageModel = pair[1]
	var spring := real.stability_upright_spring
	d.apply_impact(real.global_position + Vector3(0, 0.5, 2.0), Vector3.FORWARD, DamageModel.HEAVY_DV - 0.5)
	assert_eq(real.stability_upright_spring, spring)


func test_a_wreck_never_gets_its_upright_assist_back():
	var pair := _real_car()
	var real: CarBase = pair[0]
	var d: DamageModel = pair[1]
	for i in 6:
		d.apply_impact(real.global_position + Vector3(0, 0.5, 2.0), Vector3.FORWARD, 25.0)
	assert_true(d.wrecked)
	for i in 120 * 5:
		d._physics_process(1.0 / 120.0)
	assert_eq(real.stability_upright_spring, 0.0)
	assert_eq(real.stability_upright_damping, 0.0)

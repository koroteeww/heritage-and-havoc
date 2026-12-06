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
	car.set_meta("damage_immune_until", Time.get_ticks_msec() + 5000)
	car.linear_velocity = Vector3(0, 0, 20)
	dm._physics_process(1.0 / 120.0)
	car.linear_velocity = Vector3.ZERO
	dm._physics_process(1.0 / 120.0)
	assert_eq(dm.damage, 0.0)


func test_thirty_third_impact_overwrites_the_oldest():
	for i in 33:
		dm.damage = 0.0
		dm.apply_impact(Vector3(0, 0, -2), Vector3.BACK, 4.0 + i * 0.01)
	assert_eq(dm.impact_points.size(), DamageModel.MAX_IMPACTS)
	assert_almost_eq(dm.impact_dirs[0].w, DamageModel.dent_for_dv(4.0 + 32 * 0.01).x, 0.0001)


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

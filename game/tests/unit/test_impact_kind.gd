extends GutTest
## Every non-ground contact is reported as one impact with a kind picked from
## the velocity change along the contact normal and the sliding speed.

var car: RigidBody3D
var dm: DamageModel
var impacts: Array = []


func before_each():
	impacts.clear()
	car = RigidBody3D.new()
	car.mass = 1200.0
	car.freeze = true
	var body := MeshInstance3D.new()
	body.name = "body"
	body.mesh = BoxMesh.new()
	car.add_child(body)
	var glass := MeshInstance3D.new()
	glass.name = "glass"
	glass.mesh = BoxMesh.new()
	glass.position = Vector3(0, 1.2, 0)
	car.add_child(glass)
	add_child_autofree(car)
	dm = DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	dm.impact.connect(func(pos, normal, dv, tangential, other, kind): impacts.append(kind))


func _wall() -> StaticBody3D:
	var wall := StaticBody3D.new()
	add_child_autofree(wall)
	return wall


func test_classify_by_normal_and_sliding_speed():
	assert_eq(DamageModel.classify(2.0, 6.0, ""), "scrape")
	assert_eq(DamageModel.classify(4.0, 0.0, ""), "tap")
	assert_eq(DamageModel.classify(9.0, 0.0, ""), "hit")
	assert_eq(DamageModel.classify(16.0, 0.0, ""), "heavy")
	assert_eq(DamageModel.classify(9.0, 0.0, "glass"), "glass")


func test_threshold_edges():
	assert_eq(DamageModel.classify(3.0, 0.0, ""), "tap")
	assert_eq(DamageModel.classify(7.0, 0.0, ""), "hit")
	assert_eq(DamageModel.classify(12.0, 0.0, ""), "heavy")
	assert_eq(DamageModel.classify(2.9, 4.0, ""), "scrape")


func test_resting_contact_is_no_impact():
	assert_eq(DamageModel.classify(1.0, 1.0, ""), "")
	assert_eq(DamageModel.classify(0.0, 3.9, ""), "")


func test_slow_contact_on_glass_is_not_glass():
	assert_eq(DamageModel.classify(1.0, 6.0, "glass"), "scrape")


func test_road_floor_contact_emits_nothing():
	var road := StaticBody3D.new()
	road.add_to_group("Road")
	add_child_autofree(road)
	dm.handle_contact(Vector3.ZERO, Vector3.UP, 15.0, 8.0, road)
	assert_eq(impacts.size(), 0)
	assert_eq(dm.damage, 0.0)


func test_wall_scrape_below_tap_threshold_emits_scrape_without_damage():
	dm.handle_contact(Vector3(1, 0.5, 0), Vector3.LEFT, 1.0, 10.0, _wall())
	assert_eq(impacts, ["scrape"])
	assert_eq(dm.damage, 0.0)


func test_hard_hit_emits_and_damages():
	dm.handle_contact(Vector3(0, 0.5, -2), Vector3.BACK, 9.0, 0.0, _wall())
	assert_eq(impacts, ["hit"])
	assert_gt(dm.damage, 0.0)


func test_scrapes_are_throttled_to_twenty_per_second():
	var wall := _wall()
	for i in 12:  # 0.1 s of physics steps at 120 Hz
		dm.handle_contact(Vector3(1, 0.5, 0), Vector3.LEFT, 1.0, 10.0, wall)
		dm._physics_process(1.0 / 120.0)
	assert_eq(impacts.size(), 2)


func test_stronger_impact_is_not_held_back_by_a_recent_scrape():
	var wall := _wall()
	dm.handle_contact(Vector3(1, 0.5, 0), Vector3.LEFT, 1.0, 10.0, wall)
	dm._physics_process(1.0 / 120.0)
	dm.handle_contact(Vector3(0, 0.5, -2), Vector3.BACK, 16.0, 0.0, wall)
	assert_eq(impacts, ["scrape", "heavy"])


func test_hit_on_intact_glass_is_glass_and_breaks_it_once():
	var wall := _wall()
	dm.handle_contact(Vector3(0, 1.2, 0), Vector3.DOWN, 9.0, 0.0, wall)
	dm._physics_process(1.0)
	dm.handle_contact(Vector3(0, 1.2, 0), Vector3.DOWN, 9.0, 0.0, wall)
	assert_eq(impacts, ["glass", "hit"])
	assert_true(dm.glass_broken)


func test_light_tap_on_glass_leaves_it_intact():
	dm.handle_contact(Vector3(0, 1.2, 0), Vector3.DOWN, 4.0, 0.0, _wall())
	assert_eq(impacts, ["tap"])
	assert_false(dm.glass_broken)


func test_impact_that_breaks_glass_through_total_damage_is_glass():
	dm.damage = DamageModel.GLASS_DAMAGE - 1.0
	dm.handle_contact(Vector3(0, 0.5, -2), Vector3.BACK, 9.0, 0.0, _wall())
	assert_eq(impacts, ["glass"])
	assert_true(dm.glass_broken)


func test_wrecked_car_still_reports_impacts():
	dm.wrecked = true
	dm.handle_contact(Vector3(0, 0.5, -2), Vector3.BACK, 9.0, 0.0, _wall())
	assert_eq(impacts, ["hit"])

extends GutTest
## Floating driver name above a rival car: fades with distance, hides behind the camera.

var car: RigidBody3D
var tag: NameTag


func before_each():
	car = RigidBody3D.new()
	car.freeze = true
	add_child_autofree(car)
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	tag = NameTag.create(car, "Ilse Marrevoort", "NLD", 1.2)


func _camera_at(pos: Vector3, look_at: Vector3) -> Transform3D:
	return Transform3D(Basis(), pos).looking_at(look_at, Vector3.UP)


func test_opacity_is_full_near_and_zero_far():
	assert_eq(NameTag.opacity_for(20.0), 1.0)
	assert_eq(NameTag.opacity_for(90.0), 0.0)
	var mid := NameTag.opacity_for(50.0)
	assert_between(mid, 0.01, 0.99)


func test_point_behind_the_camera_is_detected():
	var cam := _camera_at(Vector3.ZERO, Vector3(0, 0, -10))
	assert_false(NameTag.is_behind(cam, Vector3(0, 0, -20)))
	assert_true(NameTag.is_behind(cam, Vector3(0, 0, 20)))


func test_tag_shows_name_and_country_above_the_roof():
	assert_true(tag.text.contains("Ilse Marrevoort"))
	assert_true(tag.text.contains("NLD"))
	tag.refresh(_camera_at(Vector3(0, 3, 15), Vector3.ZERO))
	assert_almost_eq(tag.global_position.y, 1.2 + NameTag.ROOF_CLEARANCE, 0.01)
	assert_false(tag.no_depth_test, "walls and scenery hide the tag")


func test_tag_is_hidden_behind_the_camera_and_far_away():
	tag.refresh(_camera_at(Vector3(0, 3, 15), Vector3(0, 3, 30)))
	assert_false(tag.visible)
	tag.refresh(_camera_at(Vector3(0, 3, 100), Vector3.ZERO))
	assert_false(tag.visible)
	tag.refresh(_camera_at(Vector3(0, 3, 15), Vector3.ZERO))
	assert_true(tag.visible)
	assert_eq(tag.modulate.a, 1.0)


func test_a_wrecked_car_has_a_grey_tag():
	tag.refresh(_camera_at(Vector3(0, 3, 15), Vector3.ZERO))
	var live := tag.modulate
	DamageModel.of(car).wrecked = true
	tag.refresh(_camera_at(Vector3(0, 3, 15), Vector3.ZERO))
	assert_lt(tag.modulate.r, live.r)
	assert_almost_eq(tag.modulate.r, tag.modulate.b, 0.01)

extends GutTest
## The generated coupe model and the car scene built on it.

const GLB := "res://cars/c64_coupe/car.glb"
const SCENE := "res://cars/c64_coupe/car.tscn"


func _model() -> Node3D:
	var packed: PackedScene = load(GLB)
	assert_not_null(packed, "car.glb imports")
	var model: Node3D = packed.instantiate()
	add_child_autofree(model)
	return model


func _car() -> Node3D:
	var packed: PackedScene = load(SCENE)
	assert_not_null(packed, "car.tscn loads")
	var car: Node3D = packed.instantiate()
	add_child_autofree(car)
	return car


func test_wheel_pivots_sit_at_hub_centre():
	var model := _model()
	for name in ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]:
		var wheel: MeshInstance3D = model.find_child(name, true, false)
		var centre := wheel.mesh.get_aabb().get_center()
		assert_lt(centre.length(), 0.02, "%s mesh centred on its pivot (off by %s)" % [name, centre])


func test_left_wheels_are_on_the_cars_left():
	# Nose faces -Z, so the car's left side is -X.
	var model := _model()
	var fl: Node3D = model.find_child("wheel_fl", true, false)
	var fr: Node3D = model.find_child("wheel_fr", true, false)
	var rl: Node3D = model.find_child("wheel_rl", true, false)
	assert_lt(fl.global_position.x, 0.0)
	assert_lt(rl.global_position.x, 0.0)
	assert_gt(fr.global_position.x, 0.0)
	assert_lt(fl.global_position.z, rl.global_position.z, "front wheels are toward -Z")


func test_car_scene_attaches_wheels_on_correct_sides():
	var car := _car()
	assert_true(car is Vehicle, "car is a vehicle")
	assert_lt(car.front_left_wheel.position.x, 0.0)
	assert_lt(car.rear_left_wheel.position.x, 0.0)
	assert_gt(car.front_right_wheel.position.x, 0.0)
	assert_gt(car.rear_right_wheel.position.x, 0.0)
	assert_lt(car.front_left_wheel.position.z, car.rear_left_wheel.position.z)
	for w in [car.front_left_wheel, car.front_right_wheel, car.rear_left_wheel, car.rear_right_wheel]:
		assert_eq(w.get_parent(), car, "wheel ray is a direct child of the car")
		assert_not_null(w.wheel_node.find_child("wheel_*", false, false), "wheel mesh moved under the spinning node")


func test_car_applies_its_data():
	var car := _car()
	var data: Resource = car.data
	assert_eq(car.vehicle_mass, data.mass)
	assert_eq(car.mass, data.mass)
	assert_true(car.contact_monitor)
	assert_eq(car.max_contacts_reported, 8)
	assert_eq(car.linear_damp_mode, RigidBody3D.DAMP_MODE_REPLACE, "default damping does not cap top speed")
	assert_eq(car.linear_damp, 0.0)
	var body: MeshInstance3D = car.find_child("body", true, false)
	var paint: StandardMaterial3D = body.get_active_material(0)
	assert_eq(paint.albedo_color, data.paint_colors[0])


func test_existing_car_data_gets_the_handling_defaults():
	# The demo car's data file predates the handling fields.
	var data: CarData = load("res://cars/demo_arcade/car_data.tres")
	assert_eq(data.steer_lock_at_speed, 0.06)
	assert_eq(data.upright_assist, 1.0)
	assert_true(data.tuning is Dictionary)


func test_tuning_overrides_vehicle_properties():
	var packed: PackedScene = load(SCENE)
	var car: CarBase = packed.instantiate()
	car.data = car.data.duplicate()
	car.data.tuning = {"inertia_multiplier": 1.7, "rear_toe": 0.03}
	car.data.upright_assist = 0.0
	add_child_autofree(car)
	assert_almost_eq(car.inertia_multiplier, 1.7, 0.0001)
	assert_almost_eq(car.rear_toe, 0.03, 0.0001)
	assert_eq(car.stability_upright_spring, 0.0)
	assert_eq(car.stability_upright_damping, 0.0)


func test_centre_of_mass_is_explicit_and_behind_mid_wheelbase():
	# Rear-engined car: more weight on the rear axle.
	var car := _car()
	assert_eq(car.center_of_mass_mode, RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM)
	var mid_z: float = (car.front_left_wheel.position.z + car.rear_left_wheel.position.z) * 0.5
	assert_gt(car.center_of_mass.z, mid_z)

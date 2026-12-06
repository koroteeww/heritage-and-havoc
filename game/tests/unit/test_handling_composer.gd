extends GutTest
## Everything that scales a car's steering or power goes through one composer,
## so factors from different sources multiply once instead of overwriting each other.

var car: FakeVehicle


## The two vehicle properties the composer writes, without a full vehicle's wheels.
class FakeVehicle extends RigidBody3D:
	var max_steering_angle := deg_to_rad(40.0)
	var max_torque := 300.0


func before_each():
	car = FakeVehicle.new()
	car.freeze = true
	add_child_autofree(car)


func test_factors_multiply_onto_the_base_value():
	var hc := HandlingComposer.of(car)
	hc.set_factor("max_steering_angle", "damage", 0.6)
	hc.set_factor("max_steering_angle", "persona", 0.5)
	assert_almost_eq(rad_to_deg(car.max_steering_angle), 12.0, 0.001)


func test_changing_one_factor_does_not_compound():
	var hc := HandlingComposer.of(car)
	hc.set_factor("max_steering_angle", "damage", 0.6)
	hc.set_factor("max_steering_angle", "persona", 0.5)
	hc.set_factor("max_steering_angle", "damage", 1.0)
	assert_almost_eq(rad_to_deg(car.max_steering_angle), 20.0, 0.001)


func test_same_composer_is_returned_for_a_car():
	assert_same(HandlingComposer.of(car), HandlingComposer.of(car))


func test_base_is_captured_once_even_after_writes():
	HandlingComposer.of(car).set_factor("max_torque", "damage", 0.5)
	assert_almost_eq(car.max_torque, 150.0, 0.001)
	assert_almost_eq(HandlingComposer.of(car).base_value("max_torque"), 300.0, 0.001)


func test_compose_is_base_times_every_factor():
	assert_almost_eq(HandlingComposer.compose(10.0, {"a": 0.5, "b": 2.0, "c": 0.1}), 1.0, 0.0001)
	assert_almost_eq(HandlingComposer.compose(10.0, {}), 10.0, 0.0001)


func test_damage_model_sets_factors_and_keeps_the_base():
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	dm.damage = 50.0
	dm.apply_impact(Vector3(0, 0, -2), Vector3.BACK, 4.0)
	var hc := HandlingComposer.of(car)
	assert_almost_eq(hc.base_value("max_torque"), 300.0, 0.001)
	assert_almost_eq(car.max_torque, 300.0 * DamageModel.power_for(dm.damage), 0.01)
	assert_almost_eq(car.max_steering_angle, deg_to_rad(40.0) * DamageModel.steer_for(dm.damage), 0.0001)

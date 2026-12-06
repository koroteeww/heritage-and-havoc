extends GutTest
## One pooled effects manager per race: sparks, glass shards, engine smoke
## and a capped pool of debris bodies.

var fx: CrashFx


func before_each():
	fx = CrashFx.new()
	add_child_autofree(fx)


func _debris(velocity := Vector3.ZERO) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.gravity_scale = 0.0
	add_child_autofree(b)
	b.linear_velocity = velocity
	fx.add_debris(b)
	return b


func _car_with_damage_model() -> Array:
	var car := RigidBody3D.new()
	car.freeze = true
	var glass := MeshInstance3D.new()
	glass.name = "glass"
	glass.mesh = BoxMesh.new()
	car.add_child(glass)
	add_child_autofree(car)
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	return [car, dm]


func _wall() -> StaticBody3D:
	var wall := StaticBody3D.new()
	add_child_autofree(wall)
	return wall


func test_debris_pool_holds_at_most_24_and_frees_the_oldest_first():
	var first := _debris()
	var second := _debris()
	for i in CrashFx.MAX_DEBRIS - 1:
		_debris()
	assert_eq(fx.debris.size(), CrashFx.MAX_DEBRIS)
	assert_true(first.is_queued_for_deletion())
	assert_false(second.is_queued_for_deletion())


func test_resting_debris_is_frozen_and_stops_blocking_cars():
	var resting := _debris()
	var moving := _debris(Vector3(5, 0, 0))
	fx._physics_process(0.3)
	fx._physics_process(0.3)
	assert_true(resting.freeze)
	assert_eq(resting.collision_layer, 0)
	assert_false(moving.freeze)


func test_debris_is_removed_after_its_lifetime():
	var b := _debris()
	fx._physics_process(CrashFx.DEBRIS_LIFETIME - 1.0)
	assert_false(b.is_queued_for_deletion())
	fx._physics_process(2.0)
	assert_true(b.is_queued_for_deletion())
	assert_eq(fx.debris.size(), 0)


func test_scrape_and_hit_against_a_wall_throw_sparks():
	var c: Array = _car_with_damage_model()
	var dm: DamageModel = c[1]
	dm.impact.emit(Vector3.ZERO, Vector3.LEFT, 1.0, 10.0, _wall(), "scrape")
	var after_scrape: int = fx.emitted["sparks"]
	assert_gt(after_scrape, 0)
	dm.impact.emit(Vector3.ZERO, Vector3.LEFT, 9.0, 0.0, _wall(), "hit")
	assert_gt(fx.emitted["sparks"], after_scrape)


func test_tap_and_contact_with_loose_parts_throw_no_sparks():
	var c: Array = _car_with_damage_model()
	var dm: DamageModel = c[1]
	dm.impact.emit(Vector3.ZERO, Vector3.LEFT, 4.0, 0.0, _wall(), "tap")
	var part := RigidBody3D.new()
	add_child_autofree(part)
	dm.impact.emit(Vector3.ZERO, Vector3.LEFT, 1.0, 10.0, part, "scrape")
	assert_eq(fx.emitted["sparks"], 0)


func test_glass_impact_throws_glass_shards():
	var c: Array = _car_with_damage_model()
	var dm: DamageModel = c[1]
	dm.impact.emit(Vector3.ZERO, Vector3.DOWN, 9.0, 0.0, _wall(), "glass")
	assert_gt(fx.emitted["glass"], 0)
	assert_eq(fx.emitted["sparks"], 0)


func test_badly_damaged_engine_smokes():
	var c: Array = _car_with_damage_model()
	var dm: DamageModel = c[1]
	dm.damage = 50.0
	fx._physics_process(0.5)
	assert_eq(fx.emitted["smoke"], 0)
	dm.damage = CrashFx.SMOKE_DAMAGE + 1.0
	fx._physics_process(0.5)
	assert_gt(fx.emitted["smoke"], 0)


func test_engine_end_follows_weight_distribution():
	assert_gt(CrashFx.engine_end_z(0.41, 2.0), 0.0, "rear-heavy car smokes from the back (+Z)")
	assert_lt(CrashFx.engine_end_z(0.55, 2.0), 0.0, "front-heavy car smokes from the nose (-Z)")


func test_detached_part_joins_the_pool():
	var c: Array = _car_with_damage_model()
	var car: RigidBody3D = c[0]
	var dm: DamageModel = c[1]
	var bumper := MeshInstance3D.new()
	bumper.name = "bumper_front"
	bumper.mesh = BoxMesh.new()
	car.add_child(bumper)
	dm._detach("bumper_front")
	await wait_physics_frames(2)
	assert_eq(fx.debris.size(), 1)
	assert_eq(fx.debris[0].get_meta(DamageModel.DEBRIS_SOURCE_META), car)
	fx.debris[0].queue_free()

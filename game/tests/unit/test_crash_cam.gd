extends GutTest
## The slow-motion crash camera: a heavy hit involving the player slows time to
## 0.3 while the camera circles the impact for about two real seconds, then
## everything eases back. It needs the setting on and 8 s since the last one.

var cam: CrashCam
var rig: CameraRig
var player: RigidBody3D
var rival: RigidBody3D
var bystander: RigidBody3D
var _setting_before: bool


func _car(car_name: String, pos: Vector3) -> RigidBody3D:
	var car := RigidBody3D.new()
	car.name = car_name
	car.freeze = true
	car.position = pos
	add_child_autofree(car)
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	return car


func before_each():
	_setting_before = Settings.crash_camera
	Settings.crash_camera = true
	player = _car("Player", Vector3.ZERO)
	rival = _car("AI1", Vector3(10, 0, 0))
	bystander = _car("AI2", Vector3(-10, 0, 0))
	rig = CameraRig.new()
	add_child_autofree(rig)
	rig.follow(player)
	cam = CrashCam.new()
	add_child_autofree(cam)
	cam.set_physics_process(false)  # the tests drive its real-time clock with step()
	cam.watch([player, rival, bystander], player, rig)


func after_each():
	Engine.time_scale = 1.0
	Settings.crash_camera = _setting_before


## A heavy contact reported by `car`'s damage model against `other`.
func _heavy(car: RigidBody3D, other: Object, dv := 15.0) -> void:
	DamageModel.of(car).impact.emit(car.global_position, Vector3.BACK, dv, 0.0, other, DamageModel.KIND_HEAVY)


func _run(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		cam.step(1.0 / 60.0)
		t += 1.0 / 60.0


func test_heavy_player_impact_starts_slow_motion():
	_heavy(player, rival)
	assert_true(cam.active)
	_run(0.5)
	assert_almost_eq(Engine.time_scale, CrashCam.SLOW_SCALE, 0.01)
	assert_almost_eq(rig.orbit_weight, 1.0, 0.01, "the camera has moved to the orbit")


func test_rival_reporting_a_heavy_hit_on_the_player_counts():
	_heavy(rival, player)
	assert_true(cam.active)


func test_a_glass_breaking_heavy_hit_counts():
	DamageModel.of(player).impact.emit(Vector3.ZERO, Vector3.BACK, 14.0, 0.0, rival, DamageModel.KIND_GLASS)
	assert_true(cam.active)


func test_lighter_hits_do_nothing():
	_heavy(player, rival, DamageModel.HEAVY_DV - 0.5)
	assert_false(cam.active)


func test_setting_off_does_nothing():
	Settings.crash_camera = false
	_heavy(player, rival)
	assert_false(cam.active)
	assert_eq(Engine.time_scale, 1.0)


func test_impact_between_two_rivals_does_nothing():
	_heavy(rival, bystander)
	assert_false(cam.active)
	assert_eq(Engine.time_scale, 1.0)


func test_plays_about_two_real_seconds_then_restores_time():
	_heavy(player, rival)
	_run(1.9)
	assert_true(cam.active)
	_run(0.6)
	assert_false(cam.active)
	assert_eq(Engine.time_scale, 1.0)
	assert_eq(rig.orbit_weight, 0.0)


func test_second_heavy_hit_within_eight_seconds_does_not_retrigger():
	_heavy(player, rival)
	_run(3.0)
	assert_false(cam.active)
	_heavy(player, rival)
	assert_false(cam.active, "3 s after the last one")
	_run(5.5)
	_heavy(player, rival)
	assert_true(cam.active, "8.5 s after the last one")


func test_steering_press_ends_it_early_and_blends_back():
	_heavy(player, rival)
	_run(0.5)
	var press := InputEventAction.new()
	press.action = "Steer Left"
	press.pressed = true
	cam._input(press)
	_run(0.15)
	assert_between(Engine.time_scale, CrashCam.SLOW_SCALE + 0.01, 0.99, "easing back, not cut")
	_run(0.2)
	assert_false(cam.active)
	assert_eq(Engine.time_scale, 1.0)
	assert_eq(rig.orbit_weight, 0.0)


func test_pausing_restores_time_scale():
	_heavy(player, rival)
	_run(0.5)
	get_tree().paused = true
	get_tree().paused = false
	assert_false(cam.active)
	assert_eq(Engine.time_scale, 1.0)


func test_leaving_the_race_scene_mid_slow_motion_restores_time_scale():
	_heavy(player, rival)
	_run(0.5)
	assert_lt(Engine.time_scale, 1.0)
	remove_child(cam)
	assert_eq(Engine.time_scale, 1.0)
	add_child(cam)  # back, so autofree can free it

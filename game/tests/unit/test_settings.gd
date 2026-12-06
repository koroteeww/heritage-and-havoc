extends GutTest

const SettingsScript := preload("res://autoload/settings.gd")


func _tmp(name: String) -> String:
	return OS.get_user_data_dir().path_join(name)


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func test_high_preset_values():
	var v: Dictionary = SettingsScript.preset_values(4)
	assert_eq(v["scale_3d"], 1.0)
	assert_eq(v["msaa"], Viewport.MSAA_2X)
	assert_eq(v["shadow_splits"], 4)
	assert_true(v["shadows"])


func test_very_low_preset_values():
	var v: Dictionary = SettingsScript.preset_values(1)
	assert_eq(v["scale_3d"], 0.67)
	assert_false(v["shadows"])


func test_high_preset_writes_mobile_override():
	var path := _tmp("test_override_high.cfg")
	SettingsScript.write_renderer_override(path, 4)
	assert_string_contains(_read(path), 'renderer/rendering_method="mobile"')


func test_very_low_preset_writes_compatibility_override():
	var path := _tmp("test_override_low.cfg")
	SettingsScript.write_renderer_override(path, 1)
	assert_string_contains(_read(path), 'renderer/rendering_method="gl_compatibility"')


func test_out_of_range_preset_is_clamped():
	assert_eq(SettingsScript.preset_values(9)["name"], "Ultra")
	assert_eq(SettingsScript.preset_values(0)["name"], "Very low")


func test_preset_and_volumes_persist():
	var path := _tmp("test_settings.cfg")
	var a = SettingsScript.new()
	a.preset = 2
	a.music_volume = 0.25
	a.save_settings(path)
	var b = SettingsScript.new()
	b.load_settings(path)
	assert_eq(b.preset, 2)
	assert_almost_eq(b.music_volume, 0.25, 0.001)
	a.free()
	b.free()


func test_driving_assists_are_on_by_default():
	var s = SettingsScript.new()
	assert_true(s.abs_enabled)
	assert_true(s.traction_control)
	assert_true(s.stability_assist)
	s.free()


func test_abs_off_persists_and_reloads():
	var path := _tmp("test_settings_assists.cfg")
	var a = SettingsScript.new()
	a.abs_enabled = false
	a.stability_assist = false
	a.save_settings(path)
	var b = SettingsScript.new()
	b.load_settings(path)
	assert_false(b.abs_enabled)
	assert_true(b.traction_control)
	assert_false(b.stability_assist)
	a.free()
	b.free()


func _flat_ground() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 600)
	shape.shape = box
	shape.position = Vector3(0, -0.5, -250)
	ground.add_child(shape)
	add_child_autofree(ground)


## Rolls a coupe at 100 km/h, brakes fully and reports how much of the stop the front
## wheels sat locked and on how many wheel-frames ABS had released the brake.
## The vehicle sizes its brakes below what the tyres can hold, so with stock brakes the
## wheels never lock and ABS never acts. The brakes are made five times stronger here so the
## switch has something to do.
func _brake_from_100(abs_on: bool) -> Dictionary:
	_flat_ground()
	var car := CarRoster.instantiate("c64_coupe")
	car.position = Vector3(0, 0.3, 0)
	add_child_autofree(car)
	await wait_physics_frames(60)
	SettingsScript.apply_assists(car, abs_on, true, true)
	car.max_brake_force *= 5.0
	car.linear_velocity = Vector3(0, 0, -100.0 / 3.6)
	for w in car.wheel_array:
		w.spin = (100.0 / 3.6) / w.tire_radius
	await wait_physics_frames(6)
	car.brake_input = 1.0
	await wait_physics_frames(12)  # the vehicle ramps brake pressure in over about 0.1 s
	var locked := 0
	var frames := 0
	var abs_frames := 0
	for i in 240:
		await wait_physics_frames(1)
		if car.linear_velocity.length() < 5.0:
			break
		frames += 1
		for w in [car.front_left_wheel, car.front_right_wheel]:
			if absf(w.spin) < 5.0:
				locked += 1
			if w.abs_enable_time > car.delta_time:
				abs_frames += 1
	return {"locked_share": float(locked) / maxf(frames * 2, 1), "abs_frames": abs_frames}


func test_abs_switched_off_lets_strong_brakes_lock_the_front_wheels():
	var r: Dictionary = await _brake_from_100(false)
	assert_gt(r["locked_share"], 0.8, "front wheels locked %.0f%% of the stop" % (r["locked_share"] * 100.0))
	assert_eq(r["abs_frames"], 0)


func test_abs_switched_on_pulses_strong_brakes_and_keeps_the_wheels_turning():
	var r: Dictionary = await _brake_from_100(true)
	assert_gt(r["abs_frames"], 0)
	assert_lt(r["locked_share"], 0.5, "front wheels locked %.0f%% of the stop" % (r["locked_share"] * 100.0))


func test_traction_control_and_stability_switch_off_and_back():
	var car := CarRoster.instantiate("c64_coupe")
	add_child_autofree(car)
	var tcs_base: float = car.traction_control_max_slip
	var yaw_base: float = car.stability_yaw_strength
	SettingsScript.apply_assists(car, true, false, false)
	assert_eq(car.traction_control_max_slip, 0.0)
	assert_eq(car.stability_yaw_strength, 0.0)
	SettingsScript.apply_assists(car, true, true, true)
	assert_eq(car.traction_control_max_slip, tcs_base)
	assert_eq(car.stability_yaw_strength, yaw_base)


func test_player_car_takes_changed_assists_at_once():
	var car := CarRoster.instantiate("c64_coupe")
	add_child_autofree(car)
	car.add_child(PlayerController.new())
	var saved: bool = Settings.abs_enabled
	Settings.abs_enabled = false
	Settings.changed.emit()
	assert_false(car.abs_enabled)
	Settings.abs_enabled = saved
	Settings.changed.emit()
	assert_eq(car.abs_enabled, saved)


func test_pause_menu_opens_settings_over_the_race_and_back_returns():
	var pause = preload("res://ui/pause_menu.gd").new()
	add_child_autofree(pause)
	pause.open_settings()
	var overlay: Control = pause.get_child(pause.get_child_count() - 1)
	assert_true(overlay.overlay)
	assert_false(pause.root.visible)
	overlay._back()
	assert_true(pause.root.visible)


func test_crash_camera_is_on_by_default_and_off_persists():
	var path := _tmp("test_settings_crash_cam.cfg")
	var a = SettingsScript.new()
	assert_true(a.crash_camera)
	a.crash_camera = false
	a.save_settings(path)
	var b = SettingsScript.new()
	b.load_settings(path)
	assert_false(b.crash_camera)
	a.free()
	b.free()

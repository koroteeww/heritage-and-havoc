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

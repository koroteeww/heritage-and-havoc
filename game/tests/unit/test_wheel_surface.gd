extends GutTest

const WheelScript := preload("res://addons/gevp/scripts/wheel.gd")


func test_known_surface_is_kept():
	var w = WheelScript.new()
	assert_eq(w.resolve_surface("Dirt"), "Dirt")
	w.free()


func test_unknown_group_falls_back_to_road():
	var w = WheelScript.new()
	assert_eq(w.resolve_surface("cars"), "Road")
	assert_eq(w.resolve_surface(""), "Road")
	w.free()


func test_apply_surface_sets_road_friction():
	var w = WheelScript.new()
	w.apply_surface(w.resolve_surface("Wall"))
	assert_eq(w.current_cof, w.coefficient_of_friction["Road"])
	w.free()

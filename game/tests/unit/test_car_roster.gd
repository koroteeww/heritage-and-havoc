extends GutTest
## Every Halden car in the roster: named parts, triangle budget, and era tiers.

const PARTS := ["body", "glass", "lights_front", "lights_rear", "bumper_front", "bumper_rear", "trim",
	"interior", "wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]


func _halden() -> Array:
	return CarCatalog.all_data().filter(func(d): return d.id != CarCatalog.DEMO_ID)


func _triangles(n: Node) -> int:
	var total := 0
	if n is MeshInstance3D and n.mesh:
		for s in n.mesh.get_surface_count():
			var arr: Array = n.mesh.surface_get_arrays(s)
			var idx = arr[Mesh.ARRAY_INDEX]
			total += (idx.size() if idx else arr[Mesh.ARRAY_VERTEX].size()) / 3
	for c in n.get_children():
		total += _triangles(c)
	return total


func test_five_cars_with_unique_ids_and_names():
	var cars := _halden()
	assert_eq(cars.size(), 5)
	var ids := {}
	var names := {}
	for d in cars:
		ids[d.id] = true
		names[d.display_name] = true
	assert_eq(ids.size(), 5)
	assert_eq(names.size(), 5)


func test_era_years_ascend_and_top_speeds_rise_with_era():
	var cars := _halden()
	for i in range(1, cars.size()):
		assert_gt(cars[i].era_year, cars[i - 1].era_year)
		assert_gt(cars[i].top_speed_kmh, cars[i - 1].top_speed_kmh, "%s should be faster than %s" % [cars[i].id, cars[i - 1].id])


func test_every_car_model_has_named_parts_and_fits_the_budget():
	for d in _halden():
		var model: Node = (load("res://cars/%s/car.glb" % d.id) as PackedScene).instantiate()
		for p in PARTS:
			assert_not_null(model.find_child(p, true, false), "%s is missing part %s" % [d.id, p])
		var tris := _triangles(model)
		assert_between(tris, 40000, 60000, "%s has %d triangles" % [d.id, tris])
		model.free()


func test_demo_car_is_hidden_from_the_car_list():
	assert_false(CarCatalog.ids().has(CarCatalog.DEMO_ID))

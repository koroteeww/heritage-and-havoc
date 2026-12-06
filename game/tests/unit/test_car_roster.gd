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


func test_at_least_five_cars_with_unique_ids_and_names():
	var cars := _halden()
	assert_between(cars.size(), 5, 12)
	var ids := {}
	var names := {}
	for d in cars:
		ids[d.id] = true
		names[d.display_name] = true
	assert_eq(ids.size(), cars.size())
	assert_eq(names.size(), cars.size())


func test_cars_are_listed_in_era_order_with_plausible_top_speeds():
	var cars := _halden()
	for i in range(1, cars.size()):
		assert_true(cars[i].era_year >= cars[i - 1].era_year, "%s comes after %s" % [cars[i].id, cars[i - 1].id])
	for d in cars:
		assert_between(d.top_speed_kmh, 120.0, 330.0, "%s top speed" % d.id)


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

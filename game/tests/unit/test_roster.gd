extends GutTest
## The roster maps car ids to their data and scenes.

const Roster := preload("res://cars/roster.gd")


func test_roster_lists_demo_and_coupe():
	var ids: Array = Roster.ids()
	assert_has(ids, "demo_arcade")
	assert_has(ids, "c64_coupe")


func test_every_entry_loads_and_spawns_a_vehicle():
	for id in Roster.ids():
		var data: CarData = Roster.data(id)
		assert_not_null(data, "%s data loads" % id)
		assert_eq(data.id, id)
		assert_ne(data.display_name, "")
		var car: Node = Roster.instantiate(id)
		assert_true(car is Vehicle, "%s spawns a vehicle" % id)
		car.free()

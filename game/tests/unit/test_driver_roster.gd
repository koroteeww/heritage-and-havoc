extends GutTest
## The rival driver pool: unique, seeded picks that prefer a driver from the car's era.


func _names(picked: Array) -> Array:
	return picked.map(func(d): return d["name"])


func test_pool_has_at_least_fifteen_unique_drivers_with_valid_traits():
	assert_gte(DriverRoster.DRIVERS.size(), 15)
	var names := {}
	var countries := {}
	for d in DriverRoster.DRIVERS:
		names[d["name"]] = true
		countries[d["country"]] = true
		assert_eq(d["country"].length(), 3, d["name"])
		assert_between(float(d["aggression"]), 0.0, 1.0, d["name"])
		assert_between(float(d["consistency"]), 0.0, 1.0, d["name"])
		assert_between(int(d["era"]), 1950, 2030, d["name"])
		assert_ne(d["name"], "You")
	assert_eq(names.size(), DriverRoster.DRIVERS.size())
	assert_gte(countries.size(), 10, "drivers come from many countries")


func test_five_picks_are_unique_and_the_same_seed_repeats():
	var eras := [1955, 1964, 1973, 1985, 2019]
	var a := DriverRoster.pick(eras, 42)
	var b := DriverRoster.pick(eras, 42)
	assert_eq(a.size(), 5)
	var unique := {}
	for n in _names(a):
		unique[n] = true
	assert_eq(unique.size(), 5)
	assert_eq(_names(a), _names(b))


func test_different_seeds_vary_the_field():
	var seen := {}
	for seed in 10:
		for n in _names(DriverRoster.pick([1985, 1985, 1985], seed)):
			seen[n] = true
	assert_gt(seen.size(), 3)


func test_a_1995_car_gets_a_driver_from_within_fifteen_years():
	for seed in 20:
		var d: Dictionary = DriverRoster.pick([1995], seed)[0]
		assert_lte(absi(int(d["era"]) - 1995), DriverRoster.ERA_WINDOW, d["name"])


func test_names_stay_unique_when_every_car_is_from_one_era():
	var eras := []
	for i in 12:
		eras.append(1964)
	var unique := {}
	for n in _names(DriverRoster.pick(eras, 3)):
		unique[n] = true
	assert_eq(unique.size(), 12)


func test_more_cars_than_drivers_still_names_everyone():
	var eras := []
	for i in DriverRoster.DRIVERS.size() + 2:
		eras.append(1990)
	var picked := DriverRoster.pick(eras, 1)
	assert_eq(picked.size(), eras.size())
	var unique := {}
	for n in _names(picked):
		unique[n] = true
	assert_eq(unique.size(), eras.size(), "results are keyed by name, so names never repeat")

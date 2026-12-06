extends GutTest
## Opponent picking gives a mixed-era grid instead of always the oldest cars.

const POOL: Array[String] = ["a55", "b64", "c73", "d85", "e89", "f95", "g98", "h08", "i16", "j19"]


func test_same_seed_gives_same_opponents():
	var a := CarCatalog.opponent_ids_from(POOL, "b64", 5, 42)
	var b := CarCatalog.opponent_ids_from(POOL, "b64", 5, 42)
	assert_eq(a, b)


func test_opponents_are_not_always_the_oldest():
	var oldest := ["a55", "c73", "d85", "e89", "f95"]  # the five oldest that are not the player's car
	var all_oldest := true
	for seed in 10:
		var picked := CarCatalog.opponent_ids_from(POOL, "b64", 5, seed)
		for id in picked:
			if not oldest.has(id):
				all_oldest = false
	assert_false(all_oldest, "some seed must pick a newer car")


func test_opponents_exclude_the_player_and_have_no_repeats_when_pool_is_big_enough():
	var picked := CarCatalog.opponent_ids_from(POOL, "b64", 5, 7)
	assert_eq(picked.size(), 5)
	assert_false(picked.has("b64"))
	var unique := {}
	for id in picked:
		unique[id] = true
	assert_eq(unique.size(), 5)


func test_small_pool_repeats_cars_to_fill_the_grid():
	var small: Array[String] = ["a55", "b64", "c73"]
	var picked := CarCatalog.opponent_ids_from(small, "a55", 5, 1)
	assert_eq(picked.size(), 5)
	assert_false(picked.has("a55"))


func test_only_the_player_car_fills_the_grid_with_it():
	var solo: Array[String] = ["a55"]
	assert_eq(CarCatalog.opponent_ids_from(solo, "a55", 3, 1), ["a55", "a55", "a55"] as Array[String])

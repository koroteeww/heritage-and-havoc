extends GutTest
## Corner-speed model and crests: the AI caps its speed before the road falls
## away over a rise, so cars stay on the ground.


func test_flat_road_and_dips_set_no_crest_limit():
	assert_eq(AIDriver.crest_speed(0.0, 0.0, 0.0, 15.0, 1.0), INF)
	assert_eq(AIDriver.crest_speed(0.0, 1.5, 3.0, 15.0, 1.0), INF, "steady climb")
	assert_eq(AIDriver.crest_speed(2.0, 0.0, 2.0, 15.0, 1.0), INF, "dip")


func test_sharper_crest_is_slower():
	var gentle := AIDriver.crest_speed(0.0, 0.6, 0.6, 15.0, 1.0)
	var sharp := AIDriver.crest_speed(0.0, 1.5, 1.5, 15.0, 1.0)
	assert_lt(sharp, gentle)
	assert_lt(sharp, 50.0, "a 10% to level crest over 15 m is taken below 180 km/h")


func test_crest_speed_keeps_the_car_loaded():
	# Grade +10% then -10% over 15 m steps: vertical radius about 75 m.
	var v := AIDriver.crest_speed(0.0, 1.5, 0.0, 15.0, 1.0)
	var radius := 15.0 / (2.0 * atan(0.1))
	assert_lt(v * v / radius, 9.81, "the car is never thrown off the crest")
	assert_gt(v * v / radius, 9.81 * 0.5, "but is not crawling over it")


func test_lower_skill_crests_slower():
	assert_lt(AIDriver.crest_speed(0.0, 1.5, 0.0, 15.0, 0.85), AIDriver.crest_speed(0.0, 1.5, 0.0, 15.0, 1.0))

extends GutTest


func test_target_to_the_left_steers_positive():
	assert_gt(AIDriver.steering_for(Vector3(-5, 0, -20)), 0.0)


func test_target_to_the_right_steers_negative():
	assert_lt(AIDriver.steering_for(Vector3(5, 0, -20)), 0.0)


func test_target_straight_ahead_steers_zero():
	assert_almost_eq(AIDriver.steering_for(Vector3(0, 0, -30)), 0.0, 0.001)


func test_target_behind_steers_full_lock():
	assert_almost_eq(absf(AIDriver.steering_for(Vector3(1, 0, 10))), 1.0, 0.001)


func test_straight_is_faster_than_a_20m_hairpin():
	var straight := AIDriver.corner_speed(AIDriver.radius_between(Vector3.FORWARD, Vector3.FORWARD, 25.0), 1.05, 1.0, 70.0)
	var hairpin := AIDriver.corner_speed(20.0, 1.05, 1.0, 70.0)
	assert_gt(straight, hairpin)
	assert_almost_eq(hairpin, sqrt(20.0 * 1.05 * 9.81), 0.01)


func test_lower_skill_corners_slower():
	assert_lt(AIDriver.corner_speed(50.0, 1.05, 0.85, 70.0), AIDriver.corner_speed(50.0, 1.05, 1.0, 70.0))


func test_pedals_brake_when_too_fast_and_throttle_when_slow():
	assert_gt(AIDriver.pedals_for(30.0, 10.0).y, 0.0)
	assert_eq(AIDriver.pedals_for(30.0, 10.0).x, 0.0)
	assert_gt(AIDriver.pedals_for(5.0, 30.0).x, 0.5)


func test_radius_of_quarter_turn():
	var r := AIDriver.radius_between(Vector3(0, 0, 1), Vector3(1, 0, 0), 25.0)
	assert_almost_eq(r, 25.0 / (PI / 2.0), 0.01)


func test_no_blockers_returns_to_racing_line():
	assert_eq(AIDriver.choose_lane([], 0.2, 3.2), 0.0)


func test_car_close_ahead_on_the_left_pulls_out_right():
	assert_eq(AIDriver.choose_lane([Vector2(-0.5, 10.0)], 0.0, 3.2), 3.2)


func test_car_close_ahead_on_the_right_pulls_out_left():
	assert_eq(AIDriver.choose_lane([Vector2(0.8, 10.0)], 0.0, 3.2), -3.2)


func test_car_far_ahead_or_behind_is_ignored():
	assert_eq(AIDriver.choose_lane([Vector2(0.0, 40.0), Vector2(0.0, -5.0)], 0.0, 3.2), 0.0)


func test_part_way_out_with_the_car_still_ahead_keeps_pulling_out():
	# 1.5 m right of the line, the slower car on the line is 1.5 m to our left.
	assert_eq(AIDriver.choose_lane([Vector2(-1.5, 10.0)], 1.5, 3.2), 3.2)


func test_alongside_in_the_passing_lane_holds_the_lane():
	# Fully out at 3.2 m; the car on the racing line is beside us, not in our path.
	assert_eq(AIDriver.choose_lane([Vector2(-3.2, 10.0)], 3.2, 3.2), 3.2)

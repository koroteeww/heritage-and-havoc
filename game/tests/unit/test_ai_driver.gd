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


func test_neutral_aggression_keeps_the_default_overtake_and_derby_knobs():
	assert_almost_eq(AIDriver.overtake_look_ahead(0.5), AIDriver.LOOK_AHEAD, 0.001)
	assert_almost_eq(AIDriver.overtake_gap(0.5), AIDriver.PATH_HALF_WIDTH, 0.001)
	assert_almost_eq(AIDriver.derby_player_bias(0.5), 0.7, 0.001)
	assert_almost_eq(AIDriver.derby_ram_speed(0.5), 17.0, 0.001)


func test_higher_aggression_looks_further_and_accepts_a_tighter_gap():
	assert_gt(AIDriver.overtake_look_ahead(0.9), AIDriver.overtake_look_ahead(0.1))
	assert_lt(AIDriver.overtake_gap(0.9), AIDriver.overtake_gap(0.1))


func test_an_aggressive_driver_pulls_out_for_a_car_further_ahead():
	var far_car := [Vector2(0.0, 25.0)]
	var bold := AIDriver.choose_lane(far_car, 0.0, 3.2, AIDriver.overtake_look_ahead(1.0), AIDriver.overtake_gap(1.0))
	var timid := AIDriver.choose_lane(far_car, 0.0, 3.2, AIDriver.overtake_look_ahead(0.0), AIDriver.overtake_gap(0.0))
	assert_ne(bold, 0.0)
	assert_eq(timid, 0.0)


func test_an_aggressive_driver_squeezes_past_a_car_that_a_timid_one_steers_around():
	var offset_car := [Vector2(2.4, 10.0)]
	var bold := AIDriver.choose_lane(offset_car, 0.0, 3.2, AIDriver.overtake_look_ahead(1.0), AIDriver.overtake_gap(1.0))
	var timid := AIDriver.choose_lane(offset_car, 0.0, 3.2, AIDriver.overtake_look_ahead(0.0), AIDriver.overtake_gap(0.0))
	assert_eq(bold, 0.0)
	assert_eq(timid, -3.2)


func test_aggressive_derby_drivers_hunt_the_player_harder_and_ram_faster():
	assert_lt(AIDriver.derby_player_bias(1.0), AIDriver.derby_player_bias(0.0))
	assert_gt(AIDriver.derby_ram_speed(1.0), AIDriver.derby_ram_speed(0.0))


func test_mistake_chance_is_zero_for_a_perfectly_consistent_driver():
	assert_eq(AIDriver.mistake_chance(1.0), 0.0)
	assert_almost_eq(AIDriver.mistake_chance(0.0), AIDriver.MAX_MISTAKE_CHANCE, 0.0001)
	assert_lt(AIDriver.mistake_chance(0.8), AIDriver.mistake_chance(0.3))


func test_apply_persona_sets_the_driver_knobs():
	var ai := AIDriver.new()
	ai.apply_persona(1.0, 0.0, 5)
	assert_almost_eq(ai.look_ahead, AIDriver.overtake_look_ahead(1.0), 0.001)
	assert_almost_eq(ai.path_half_width, AIDriver.overtake_gap(1.0), 0.001)
	assert_almost_eq(ai.player_bias, AIDriver.derby_player_bias(1.0), 0.001)
	assert_almost_eq(ai.ram_speed, AIDriver.derby_ram_speed(1.0), 0.001)
	assert_almost_eq(ai.mistake_per_corner, AIDriver.MAX_MISTAKE_CHANCE, 0.0001)
	ai.free()


func test_an_inconsistent_driver_makes_one_mistake_on_corner_entry():
	var ai := AIDriver.new()
	ai.apply_persona(0.5, 0.0, 1)
	ai.mistake_per_corner = 1.0
	ai._update_mistakes(0.016, 300.0, 1.0)  # straight
	assert_eq(ai._late_brake_t + ai._wide_t, 0.0)
	ai._update_mistakes(0.016, 60.0, 1.0)  # into a left-hand bend
	assert_gt(ai._late_brake_t + ai._wide_t, 0.0)
	if ai._wide_t > 0.0:
		assert_eq(ai._wide_dir, 1.0, "a wide line in a left-hander drifts right")
	ai._late_brake_t = 0.0
	ai._wide_t = 0.0
	ai._update_mistakes(0.016, 60.0, 1.0)  # still in the same bend
	assert_eq(ai._late_brake_t + ai._wide_t, 0.0, "one roll per corner")
	ai.free()


func test_a_driver_without_a_persona_never_trips_a_mistake():
	var ai := AIDriver.new()
	for i in 20:
		ai._update_mistakes(0.016, 300.0, 1.0)
		ai._update_mistakes(0.016, 60.0, 1.0)
	assert_eq(ai._late_brake_t + ai._wide_t, 0.0)
	ai.free()


func test_a_driver_without_a_persona_makes_no_mistakes():
	var ai := AIDriver.new()
	assert_eq(ai.mistake_per_corner, 0.0)
	assert_almost_eq(ai.player_bias, 0.7, 0.001)
	assert_almost_eq(ai.ram_speed, 17.0, 0.001)
	ai.free()

extends GutTest
## Keyboard steering ramps in, returns faster than it ramps, and its maximum angle
## shrinks with speed. A gamepad stick only gets the speed limit.

const DT := 1.0 / 120.0


## Holds the given keys for `seconds` and returns the shaped steering state.
func _hold(state: float, left: float, right: float, seconds: float) -> float:
	var t := 0.0
	while t < seconds - 0.0001:
		state = InputShaper.step(state, left - right, false, DT)
		t += DT
	return state


func test_holding_left_for_a_tenth_of_a_second_gives_partial_steer():
	var s := _hold(0.0, 1.0, 0.0, 0.1)
	assert_gt(s, 0.0)
	assert_lt(s, 1.0)


func test_holding_left_reaches_full_target_within_the_ramp_time():
	var s := _hold(0.0, 1.0, 0.0, InputShaper.RAMP_TIME)
	assert_almost_eq(s, 1.0, 0.001)


func test_releasing_returns_to_zero_faster_than_it_ramped_in():
	var s := _hold(0.0, 1.0, 0.0, InputShaper.RAMP_TIME)
	var steps_back := 0
	while s > 0.0:
		s = InputShaper.step(s, 0.0, false, DT)
		steps_back += 1
	var steps_in := 0
	s = 0.0
	while s < 1.0:
		s = InputShaper.step(s, 1.0, false, DT)
		steps_in += 1
	assert_lt(steps_back, steps_in)


func test_switching_sides_passes_through_centre_at_return_speed():
	var s := _hold(0.0, 1.0, 0.0, InputShaper.RAMP_TIME)
	var after := InputShaper.step(s, -1.0, false, DT)
	assert_almost_eq(s - after, DT / InputShaper.RETURN_TIME, 0.0001)


func test_left_and_right_together_give_zero():
	assert_eq(_hold(0.0, 1.0, 1.0, 0.5), 0.0)


func test_full_steer_at_200_kmh_is_at_most_35_percent_of_rest():
	var at_rest := InputShaper.output(1.0, 0.0, 0.35)
	var fast := InputShaper.output(1.0, 200.0, 0.35)
	assert_almost_eq(at_rest, 1.0, 0.0001)
	assert_lte(fast, 0.35 * at_rest + 0.0001)


func test_speed_lock_follows_the_cars_value():
	assert_almost_eq(InputShaper.output(1.0, 200.0, 0.5), 0.5, 0.0001)
	assert_almost_eq(InputShaper.output(-1.0, 200.0, 0.5), -0.5, 0.0001)
	assert_gt(InputShaper.output(-1.0, 300.0, 0.5), -0.5, "the limit keeps tightening above 200 km/h")


func test_speed_lock_eases_in_between_rest_and_200_kmh():
	var mid := InputShaper.output(1.0, 100.0, 0.35)
	assert_lt(mid, 1.0)
	assert_gt(mid, 0.35)


func test_analog_input_passes_unshaped_apart_from_speed_lock():
	assert_eq(InputShaper.step(0.0, 0.42, true, DT), 0.42)
	assert_eq(InputShaper.step(0.9, -0.3, true, DT), -0.3)
	assert_almost_eq(InputShaper.output(0.42, 0.0, 0.35), 0.42, 0.0001)

extends GutTest
## A 1000 m loop with the start line at 0 and checkpoints at 250, 500, 750.

const LENGTH := 1000.0


func _tracker(laps := 3, start := 980.0) -> LapTracker:
	var t := LapTracker.new()
	t.setup(LENGTH, PackedFloat32Array([0.0, 250.0, 500.0, 750.0]), laps, start)
	return t


## Drive forward from the tracker's current offset by `meters` in 10 m steps.
func _drive(t: LapTracker, meters: float, time_start: float = 0.0, dt_per_step: float = 0.5) -> float:
	var off := t.last_offset
	var time := time_start
	var steps := int(meters / 10.0)
	for i in steps:
		off = fposmod(off + 10.0, LENGTH)
		time += dt_per_step
		t.update(off, time)
	return time


func test_first_line_crossing_starts_lap_one_without_counting():
	var t := _tracker()
	_drive(t, 40)
	assert_true(t.started)
	assert_eq(t.completed_laps, 0)
	assert_eq(t.display_lap(), 1)


func test_full_lap_in_order_counts_one_lap():
	var t := _tracker()
	_drive(t, 40 + LENGTH)
	assert_eq(t.completed_laps, 1)


func test_three_laps_finish_the_race():
	var t := _tracker(3)
	var finished := [false]
	t.finished.connect(func(_time): finished[0] = true)
	_drive(t, 40 + 3 * LENGTH)
	assert_true(t.is_finished)
	assert_true(finished[0])
	assert_eq(t.display_lap(), 3, "HUD lap never exceeds the total")


func test_reversing_over_the_line_adds_no_lap():
	var t := _tracker()
	_drive(t, 40 + LENGTH - 60)  # almost a full lap, now at offset 960
	assert_eq(t.completed_laps, 0)
	# back up 50 m then drive forward over the line again
	var off := t.last_offset
	for i in 5:
		off = fposmod(off - 10.0, LENGTH)
		t.update(off, 100.0)
	_drive(t, 120, 100.0)
	assert_eq(t.completed_laps, 1, "only the genuine forward crossing counts")


func test_driving_backwards_across_the_line_does_not_count():
	var t := _tracker(3, 30.0)
	t.started = true
	t.next_checkpoint = 1
	var off := 30.0
	for i in 10:
		off = fposmod(off - 10.0, LENGTH)
		t.update(off, 1.0)
	assert_eq(t.completed_laps, 0)


func test_skipping_a_checkpoint_does_not_count_and_signals():
	var t := _tracker()
	_drive(t, 40)  # started, next checkpoint is 250
	var missed := [0]
	t.checkpoint_missed.connect(func(): missed[0] += 1)
	# teleport past 250 and 500 without crossing them forwards in order
	t.last_offset = 600.0
	_drive(t, 500)  # crosses 750 then the line
	assert_eq(t.completed_laps, 0)
	assert_gt(missed[0], 0)


func test_car_on_lap_two_ranks_ahead_of_car_on_lap_one():
	var a := _tracker()
	var b := _tracker()
	_drive(a, 40 + LENGTH + 100)  # lap 2, 100 m in
	_drive(b, 40 + 900)  # lap 1, 900 m in
	assert_gt(a.progress_key(), b.progress_key())


func test_finished_cars_rank_by_finish_time():
	var a := _tracker(1)
	var b := _tracker(1)
	_drive(a, 40 + LENGTH, 0.0, 0.5)
	_drive(b, 40 + LENGTH, 0.0, 0.6)
	assert_true(a.is_finished and b.is_finished)
	assert_gt(a.progress_key(), b.progress_key())


func test_lap_time_is_recorded():
	var t := _tracker()
	_drive(t, 40 + LENGTH, 0.0, 0.5)
	assert_almost_eq(t.best_lap, 50.0, 0.6)


func test_crossing_a_checkpoint_on_the_grid_before_the_start_line_is_silent():
	var t := _tracker(3, 740.0)  # grid just behind the 750 m checkpoint
	var missed := [0]
	t.checkpoint_missed.connect(func(): missed[0] += 1)
	_drive(t, 300)  # crosses 750, then the start line at 0
	assert_eq(missed[0], 0)
	assert_true(t.started)


func test_recrossing_the_last_checkpoint_after_reversing_is_not_a_miss():
	var t := _tracker()
	var missed := [0]
	t.checkpoint_missed.connect(func(): missed[0] += 1)
	_drive(t, 290.0)         # over the start line and the 250 m checkpoint
	t.update(240.0, 20.0)    # back over the 250 m checkpoint
	t.update(260.0, 21.0)    # and forward over it again
	assert_eq(missed[0], 0)

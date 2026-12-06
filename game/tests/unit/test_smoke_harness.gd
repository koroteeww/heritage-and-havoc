extends GutTest
## Frame-rate figures the smoke runs report and gate on.


func test_average_fps_is_frames_over_time():
	var times := PackedFloat32Array()
	for i in 100:
		times.append(0.02)
	assert_almost_eq(SmokeHarness.avg_fps(times), 50.0, 0.01)


func test_one_percent_low_uses_the_slowest_frames():
	var times := PackedFloat32Array()
	for i in 99:
		times.append(0.01)  # 100 fps
	times.append(0.05)  # one 20 fps hitch
	assert_almost_eq(SmokeHarness.low1_fps(times), 20.0, 0.01)


func test_empty_frame_list_reports_zero():
	assert_eq(SmokeHarness.avg_fps(PackedFloat32Array()), 0.0)
	assert_eq(SmokeHarness.low1_fps(PackedFloat32Array()), 0.0)


func test_gate_fails_on_low_average_or_low_one_percent():
	assert_true(SmokeHarness.fps_gate_passes(60.0, 40.0, 50.0, 35.0))
	assert_false(SmokeHarness.fps_gate_passes(45.0, 40.0, 50.0, 35.0))
	assert_false(SmokeHarness.fps_gate_passes(60.0, 30.0, 50.0, 35.0))
	assert_true(SmokeHarness.fps_gate_passes(10.0, 5.0, 0.0, 0.0), "no gate when thresholds are zero")

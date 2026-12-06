extends GutTest
## Chase camera feel: about 1.7 m up and 5.5 m back, a field of view that widens with
## speed, and a soft yaw lag that never lets the car swing more than 20° off the camera axis.


func test_chase_view_sits_low_and_close():
	var chase: Dictionary = CameraRig.VIEWS[CameraRig.View.CHASE]
	assert_almost_eq(float(chase["height"]), 1.7, 0.15)
	assert_almost_eq(float(chase["dist"]), 5.5, 0.25)
	assert_between(float(chase["fov"]), 55.0, 60.0)


func test_fov_widens_with_speed_and_stops_widening():
	var base := 58.0
	assert_eq(CameraRig.fov_at(base, 0.0), base)
	var mid := CameraRig.fov_at(base, 120.0)
	var top := CameraRig.fov_at(base, CameraRig.FOV_FULL_KMH)
	assert_gt(mid, base)
	assert_gt(top, mid)
	assert_almost_eq(top, base + CameraRig.FOV_GAIN, 0.001)
	assert_eq(CameraRig.fov_at(base, 400.0), top)


func test_lag_is_clamped_to_twenty_degrees():
	var fwd := Vector3.FORWARD
	var behind := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(45.0))
	var limited := CameraRig.limit_lag(behind, fwd)
	assert_almost_eq(rad_to_deg(limited.angle_to(fwd)), CameraRig.MAX_LAG_DEG, 0.01)
	var small := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(8.0))
	assert_almost_eq(CameraRig.limit_lag(small, fwd).angle_to(small), 0.0, 0.0001)


func test_steady_turn_lags_ten_to_twenty_degrees():
	# A car turning at 60°/s on a 120 Hz tick: after a second the camera trails it by 10–20°.
	var dt := 1.0 / 120.0
	var smoothed := Vector3.FORWARD
	var heading := 0.0
	for i in 120:
		heading += deg_to_rad(60.0) * dt
		var fwd := Vector3.FORWARD.rotated(Vector3.UP, heading)
		smoothed = CameraRig.follow_dir(smoothed, fwd, dt)
	var fwd_now := Vector3.FORWARD.rotated(Vector3.UP, heading)
	assert_between(rad_to_deg(smoothed.angle_to(fwd_now)), 10.0, 20.0)

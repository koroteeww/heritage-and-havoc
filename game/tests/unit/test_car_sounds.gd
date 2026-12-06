extends GutTest


func test_crash_sound_is_half_a_second_of_16_bit_audio():
	var s := CarSounds.crash_stream()
	assert_eq(s.format, AudioStreamWAV.FORMAT_16_BITS)
	assert_almost_eq(s.data.size() / 2.0 / s.mix_rate, 0.6, 0.01)


func test_bigger_hits_are_louder_up_to_full_volume():
	assert_lt(CarSounds.crash_loudness(1.0), CarSounds.crash_loudness(8.0))
	assert_eq(CarSounds.crash_loudness(100.0), 1.0)


func test_engine_pitch_follows_rpm_within_limits():
	assert_almost_eq(CarSounds.engine_pitch(4000.0), 1.0, 0.001)
	assert_eq(CarSounds.engine_pitch(0.0), 0.2)
	assert_eq(CarSounds.engine_pitch(20000.0), 2.5)


func test_hit_on_the_car_plays_the_crash_sound():
	var car := RigidBody3D.new()
	car.freeze = true
	add_child_autofree(car)
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	var snd := CarSounds.new()
	car.add_child(snd)
	dm.hit.emit(null, 1000.0, 5.0)
	assert_true(snd.crash.playing)


func _car_with_sounds() -> Array:
	var car := RigidBody3D.new()
	car.freeze = true
	add_child_autofree(car)
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	var snd := CarSounds.new()
	car.add_child(snd)
	return [dm, snd]


func test_each_impact_kind_has_its_own_sound():
	var seen := {}
	for kind in ["tap", "hit", "heavy", "glass", "scrape"]:
		var s := CarSounds.stream_for(kind)
		assert_not_null(s, kind)
		seen[s] = kind
	assert_eq(seen.size(), 5)
	assert_eq(CarSounds.stream_for("scrape").loop_mode, AudioStreamWAV.LOOP_FORWARD)


func test_impact_plays_the_sound_of_its_kind():
	var c: Array = _car_with_sounds()
	var dm: DamageModel = c[0]
	var snd: CarSounds = c[1]
	dm.impact.emit(Vector3.ZERO, Vector3.BACK, 16.0, 0.0, null, "heavy")
	assert_true(snd.crash.playing)
	assert_eq(snd.crash.stream, CarSounds.stream_for("heavy"))


func test_one_collision_plays_one_sound():
	var c: Array = _car_with_sounds()
	var dm: DamageModel = c[0]
	var snd: CarSounds = c[1]
	dm.impact.emit(Vector3.ZERO, Vector3.BACK, 4.0, 0.0, null, "tap")
	dm.hit.emit(null, 4800.0, 2.6)
	assert_eq(snd.crash.stream, CarSounds.stream_for("tap"))


func test_scrape_loop_follows_sliding_speed_and_stops_after_contact_ends():
	var c: Array = _car_with_sounds()
	var dm: DamageModel = c[0]
	var snd: CarSounds = c[1]
	dm.impact.emit(Vector3.ZERO, Vector3.LEFT, 1.0, 6.0, null, "scrape")
	snd._physics_process(0.01)
	assert_true(snd.scrape.playing)
	var slow_db := snd.scrape.volume_db
	var slow_pitch := snd.scrape.pitch_scale
	dm.impact.emit(Vector3.ZERO, Vector3.LEFT, 1.0, 20.0, null, "scrape")
	snd._physics_process(0.01)
	assert_gt(snd.scrape.volume_db, slow_db)
	assert_gt(snd.scrape.pitch_scale, slow_pitch)
	snd._physics_process(0.1)
	assert_true(snd.scrape.playing, "still scraping 0.11 s after the last scrape")
	snd._physics_process(0.05)
	assert_false(snd.scrape.playing, "stopped 0.16 s after the last scrape")


func test_scrape_volume_follows_the_effects_setting():
	var saved: float = Settings.sfx_volume
	var c: Array = _car_with_sounds()
	var dm: DamageModel = c[0]
	var snd: CarSounds = c[1]
	Settings.sfx_volume = 1.0
	dm.impact.emit(Vector3.ZERO, Vector3.LEFT, 1.0, 10.0, null, "scrape")
	snd._physics_process(0.01)
	var full := snd.scrape.volume_db
	Settings.sfx_volume = 0.25
	snd._physics_process(0.01)
	assert_almost_eq(snd.scrape.volume_db, full + linear_to_db(0.25), 0.01)
	Settings.sfx_volume = saved


func test_engine_and_crash_pitch_follow_slow_motion():
	var c: Array = _car_with_sounds()
	var dm: DamageModel = c[0]
	var snd: CarSounds = c[1]
	dm.impact.emit(Vector3.ZERO, Vector3.BACK, 16.0, 0.0, null, "heavy")
	snd._physics_process(0.01)
	var engine_full := snd.engine.pitch_scale
	var crash_full := snd.crash.pitch_scale
	Engine.time_scale = 0.3
	snd._physics_process(0.01)
	var engine_slow := snd.engine.pitch_scale
	var crash_slow := snd.crash.pitch_scale
	Engine.time_scale = 1.0
	assert_almost_eq(engine_slow, engine_full * 0.3, 0.001)
	assert_almost_eq(crash_slow, crash_full * 0.3, 0.001)

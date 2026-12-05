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

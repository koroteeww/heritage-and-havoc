extends GutTest
## A reset moves the car back onto the road; it must not repair or add damage,
## and it gives a short grace period against crash damage.


class FakeTrack extends Node:
	var curve := Curve3D.new()
	var length := 0.0


func test_reset_keeps_damage_and_grants_immunity():
	var track := FakeTrack.new()
	for i in 65:
		var a := TAU * i / 64.0
		track.curve.add_point(Vector3(cos(a) * 100.0, 0, sin(a) * 100.0))
	track.length = track.curve.get_baked_length()
	add_child_autofree(track)
	var car := RigidBody3D.new()
	car.freeze = true
	add_child_autofree(car)
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	car.add_child(dm)
	dm.apply_impact(car.global_position, Vector3.FORWARD, 15.0)
	var before := dm.damage
	assert_gt(before, 0.0)
	var mon := ResetMonitor.new()
	car.add_child(mon)
	mon.track = track
	mon.offset_source = func(): return 40.0
	mon._do_reset()
	assert_eq(dm.damage, before, "a reset never repairs or adds damage")
	assert_gt(int(car.get_meta(DamageModel.IMMUNE_META, 0)), Time.get_ticks_msec())

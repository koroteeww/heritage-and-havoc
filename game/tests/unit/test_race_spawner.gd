extends GutTest
## The spawner builds every car on the grid with its race nodes attached.

const RADIUS := 120.0

var track: FakeTrack
var rm: RaceManager
var root: Node3D


class FakeTrack extends Node3D:
	var curve: Curve3D
	var length: float
	func closest_offset(pos: Vector3, _last: float, _window := 30.0) -> float:
		return curve.get_closest_offset(pos)
	func checkpoint_offsets() -> PackedFloat32Array:
		return PackedFloat32Array([0.0, length * 0.5])


func before_each():
	root = Node3D.new()
	add_child_autofree(root)
	track = FakeTrack.new()
	track.curve = Curve3D.new()
	for i in 65:
		var a := TAU * i / 64.0
		track.curve.add_point(Vector3(cos(a) * RADIUS, 0, sin(a) * RADIUS))
	track.length = track.curve.get_baked_length()
	root.add_child(track)
	rm = RaceManager.new()
	rm.track = track
	rm.laps = 1
	root.add_child(rm)


func _grid(n: int) -> Array:
	var out := []
	for i in n:
		out.append(Transform3D(Basis(), track.curve.sample_baked(10.0 + i * 12.0)))
	return out


func _spawn(autopilot := false) -> RaceSpawner:
	var sp := RaceSpawner.new()
	sp.root = root
	sp.track = track
	sp.rm = rm
	sp.autopilot = autopilot
	var ai: Array[String] = []
	for i in 5:
		ai.append(CarCatalog.DEMO_ID)
	sp.spawn(CarCatalog.DEMO_ID, ai, _grid(6))
	return sp


func test_spawns_one_car_per_grid_slot_with_the_player_last():
	var sp := _spawn()
	assert_eq(sp.cars.size(), 6)
	assert_eq(rm.entries.size(), 6)
	assert_same(sp.player, sp.cars[5])
	assert_true(rm.entries[5]["is_player"])


func test_player_gets_the_keyboard_controller_and_ai_get_drivers():
	var sp := _spawn()
	assert_not_null(sp.player.get_node_or_null("PlayerController"))
	assert_null(sp.player.get_node_or_null("AIDriver"))
	for i in 5:
		assert_not_null(sp.cars[i].get_node_or_null("AIDriver"))
	assert_eq(sp.drivers.size(), 5)


func test_autopilot_drives_the_player_with_an_ai_driver():
	var sp := _spawn(true)
	assert_null(sp.player.get_node_or_null("PlayerController"))
	assert_not_null(sp.player.get_node_or_null("AIDriver"))


func test_every_car_has_damage_sounds_and_reset():
	var sp := _spawn()
	for c in sp.cars:
		assert_not_null(DamageModel.of(c))
		assert_not_null(c.get_node_or_null("Sounds"))
		assert_not_null(c.get_node_or_null("ResetMonitor"))


func test_ai_drivers_come_from_the_roster_with_a_name_tag():
	var sp := _spawn()
	var roster_names := DriverRoster.DRIVERS.map(func(d): return d["name"])
	for i in 5:
		assert_has(roster_names, rm.entries[i]["name"])
		var tag := sp.cars[i].get_node_or_null("NameTag") as NameTag
		assert_not_null(tag)
		assert_true(tag.text.contains(rm.entries[i]["name"]))
	assert_null(sp.player.get_node_or_null("NameTag"))


func test_ai_drivers_race_with_their_persona_but_the_autopilot_player_does_not():
	var sp := _spawn(true)
	var reference: AIDriver = sp.player.get_node("AIDriver")
	assert_false(reference.persona_set, "the pace reference drives without a persona")
	assert_eq(reference.mistake_per_corner, 0.0)
	for i in 5:
		assert_true((sp.cars[i].get_node("AIDriver") as AIDriver).persona_set)


func test_a_car_as_quick_as_the_players_keeps_its_skill():
	assert_almost_eq(RaceSpawner.pace_skill(0.95, 120.0, 120.0), 0.95, 0.0001)


func test_a_quicker_car_drives_with_less_skill_but_never_below_the_floor():
	var twice := RaceSpawner.pace_skill(0.95, 120.0, 240.0)
	assert_lt(twice, 0.95)
	assert_gt(twice, 0.95 * RaceSpawner.PACE_FLOOR)
	assert_almost_eq(RaceSpawner.pace_skill(0.95, 120.0, 10000.0), 0.95 * RaceSpawner.PACE_FLOOR, 0.0001)


func test_a_slower_car_is_not_slowed_further():
	assert_almost_eq(RaceSpawner.pace_skill(0.95, 240.0, 120.0), 0.95, 0.0001)


func test_ai_names_are_unique_within_the_race():
	_spawn()
	var names := {}
	for e in rm.entries:
		names[e["name"]] = true
	assert_eq(names.size(), 6)

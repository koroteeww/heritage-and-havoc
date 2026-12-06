class_name RaceSpawner
extends RefCounted
## Puts every car of a race on the grid with its race nodes: damage, sounds,
## resets, and a keyboard controller or an AI driver. Controllers and reset
## monitors stay off until the race starts; they are listed in `to_enable`.
## Each AI car gets a rival from the driver roster, with a persona and a name tag.

const GRID_LIFT := 0.5  ## grid slots sit at road level; cars spawn at ride height
const DERBY_DAMAGE_SCALE := 1.8
const DEFAULT_ROOF := 1.3  ## m, for a car without meshes
const DEFAULT_ERA := 1990  ## for a car without car data

var root: Node
var track: Node
var rm: RaceManager
var autopilot := false
var derby := false
var roster_seed := -1  ## negative picks a new field of rivals every race

var cars: Array = []
var player: RigidBody3D
var drivers: Array[AIDriver] = []
var to_enable: Array = []


## Spawns the player's car in the last grid slot and one AI car per id in front of it.
func spawn(player_car_id: String, ai_ids: Array[String], grid: Array) -> void:
	var count: int = mini(1 + ai_ids.size(), grid.size())
	var player_slot := count - 1  # the player starts at the back of the grid
	var player_speed := CarCatalog.top_speed(player_car_id)
	var eras := []
	for i in player_slot:
		var d := CarCatalog.data_for(ai_ids[i])
		eras.append(d.era_year if d else DEFAULT_ERA)
	var rivals := DriverRoster.pick(eras, roster_seed)
	for i in count:
		var is_player := i == player_slot
		var car_id: String = player_car_id if is_player else ai_ids[i]
		var persona: Dictionary = {} if is_player else rivals[i]
		var name: String = "You" if is_player else persona["name"]
		var car := _place_car(car_id, 0 if is_player else (i % 3) + 1, grid[i], "Player" if is_player else "AI%d" % i)
		var entry := rm.add_car(car, name, is_player, car_id)
		_attach_race_nodes(car, entry, is_player and not autopilot)
		if not is_player:
			NameTag.create(car, name, persona["country"], _roof_height(car))
		if is_player and not autopilot:
			_add_controller(car, PlayerController.new())
		else:
			# Faster drivers start nearer the front so the field spreads out.
			var skill := 1.0 if is_player else lerpf(0.97, 0.84, float(i) / maxf(count - 2, 1))
			var ai := _add_ai(car, skill, player_speed / 3.6, 1.0 if i % 2 == 0 else -1.0)
			# The autopilot player is the pace reference, so it races without a persona.
			if not is_player:
				ai.apply_persona(persona["aggression"], persona["consistency"],
					roster_seed * 31 + i if roster_seed >= 0 else randi())
		if is_player:
			player = car
		cars.append(car)
	for ai in drivers:
		ai.cars = cars
		ai.player_car = player


func _place_car(car_id: String, paint: int, slot: Transform3D, node_name: String) -> RigidBody3D:
	var car: RigidBody3D = CarCatalog.instantiate(car_id, paint)
	var xf := RaceUtil.car_transform_at(track.curve, track.length, track.closest_offset(slot.origin, -1.0), 0.0)
	xf.origin = slot.origin + Vector3.UP * GRID_LIFT
	car.transform = xf
	car.name = node_name
	root.add_child(car)
	RaceUtil.set_car_layers(car)
	car.contact_monitor = true
	car.max_contacts_reported = maxi(car.max_contacts_reported, 8)
	return car


func _attach_race_nodes(car: RigidBody3D, entry: Dictionary, human: bool) -> void:
	DamageModel.grant_immunity(car, -1)  # no damage until the race starts
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	dm.damage_scale = DERBY_DAMAGE_SCALE if derby else 1.0
	car.add_child(dm)
	dm.wrecked_changed.connect(func(w): if w: rm.mark_dnf(car))
	var sounds := CarSounds.new()
	sounds.name = "Sounds"
	car.add_child(sounds)
	var reset := ResetMonitor.new()
	reset.name = "ResetMonitor"
	reset.is_player = human
	reset.track = track
	reset.offset_source = func(): return entry["offset"]
	car.add_child(reset)
	to_enable.append(reset)


func _add_controller(car: RigidBody3D, pc: Node) -> void:
	pc.name = "PlayerController"
	car.add_child(pc)
	to_enable.append(pc)


## Height of the top of the car's meshes above its origin, in the car's frame.
static func _roof_height(car: Node3D) -> float:
	var top := -INF
	var to_car := car.global_transform.affine_inverse()
	for mi in car.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = (to_car * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
		top = maxf(top, box.end.y)
	return top if top > -INF else DEFAULT_ROOF


func _add_ai(car: RigidBody3D, skill: float, speed_cap_ms: float, derby_direction: float) -> AIDriver:
	var ai := AIDriver.new()
	ai.name = "AIDriver"
	ai.track = track
	ai.skill = skill
	# Pace follows the player's car: on straights no AI goes faster than it can.
	ai.speed_cap_ms = speed_cap_ms
	ai.mode = AIDriver.Mode.DERBY if derby else AIDriver.Mode.RACE
	ai.derby_direction = derby_direction
	car.add_child(ai)
	drivers.append(ai)
	to_enable.append(ai)
	return ai

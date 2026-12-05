class_name RaceManager
extends Node
## Runs one race: countdown, per-car lap tracking from curve offsets,
## positions, wrong-way detection, DNF, and when to show results.

signal countdown_tick(value: int)  ## 3, 2, 1, then 0 for GO
signal race_started
signal lap_completed(entry: Dictionary, lap: int, lap_time: float)
signal final_lap(entry: Dictionary)
signal checkpoint_missed(entry: Dictionary)
signal wrong_way_changed(is_wrong: bool)
signal car_finished(entry: Dictionary)
signal player_out(entry: Dictionary)  ## player finished or was wrecked
signal results_ready(results: Array)

enum State { COUNTDOWN, RACING, ENDING, DONE }

const COUNTDOWN_TIME := 3.0
const RESULTS_DELAY := 10.0
const WRONG_WAY_TIME := 1.5
const DERBY_LAPS := 1_000_000

var laps := 3
## Crash Derby: laps, lap notices and wrong-way are off; the DerbyManager ends the event.
var derby := false
var track: Node  ## provides curve, length, closest_offset(); optional checkpoint_offsets()
var entries: Array = []  ## Dictionary: car, name, is_player, car_id, tracker, offset, dnf
var state := State.COUNTDOWN
var race_time := 0.0
var countdown_left := COUNTDOWN_TIME
var ending_left := RESULTS_DELAY
var player_wrong_way := false
var _wrong_t := 0.0
var _last_tick := 4


func add_car(car: Node3D, display_name: String, is_player: bool, car_id: String) -> Dictionary:
	var tracker := LapTracker.new()
	var start_off: float = track.closest_offset(car.global_position, -1.0)
	# In a derby the tracker only measures progress; it can never finish.
	tracker.setup(track.length, _checkpoint_offsets(), DERBY_LAPS if derby else laps, start_off)
	var entry := {"car": car, "name": display_name, "is_player": is_player, "car_id": car_id,
		"tracker": tracker, "offset": start_off, "dnf": false}
	if not derby:
		tracker.lap_completed.connect(func(lap, t): _on_lap(entry, lap, t))
		tracker.checkpoint_missed.connect(func(): checkpoint_missed.emit(entry))
		tracker.finished.connect(func(_t): _on_finished(entry))
	entries.append(entry)
	return entry


func _checkpoint_offsets() -> PackedFloat32Array:
	if track.has_method("checkpoint_offsets"):
		return track.checkpoint_offsets()
	# The track builder's checkpoints carry their curve offset; the first is the start line.
	if track.has_method("get_checkpoints"):
		var cps: Array = track.get_checkpoints()
		if not cps.is_empty():
			var out := PackedFloat32Array()
			for a in cps:
				out.append(float(a.get_meta("offset")))
			return out
	# Fallback (arena): start line at the track's start offset plus one every ~100 m.
	var start: float = track.get_start_offset() if track.has_method("get_start_offset") else 0.0
	var n := maxi(int(track.length / 100.0), 4)
	var out := PackedFloat32Array()
	for i in n:
		out.append(fposmod(start + track.length * i / n, track.length))
	return out


func player_entry() -> Dictionary:
	for e in entries:
		if e["is_player"]:
			return e
	return {}


## The race entry for a car, or an empty dictionary.
func entry_of(car: Node) -> Dictionary:
	for e in entries:
		if e["car"] == car:
			return e
	return {}


func is_racing() -> bool:
	return state == State.RACING or state == State.ENDING


func _physics_process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			countdown_left -= delta
			var tick := int(ceil(countdown_left))
			if tick < _last_tick and tick >= 1:
				_last_tick = tick
				countdown_tick.emit(tick)
			if countdown_left <= 0.0:
				state = State.RACING
				countdown_tick.emit(0)
				race_started.emit()
		State.RACING, State.ENDING:
			race_time += delta
			_update_cars()
			if not derby:
				_update_wrong_way(delta)
			if state == State.ENDING:
				ending_left -= delta
				if ending_left <= 0.0 or _all_done():
					_finish_race()


func _update_cars() -> void:
	for e in entries:
		if e["dnf"]:
			continue
		var car: Node3D = e["car"]
		# A derby car may cross to the other branch of the arena loop, so search the whole loop.
		e["offset"] = track.closest_offset(car.global_position, -1.0 if derby else e["offset"])
		e["tracker"].update(e["offset"], race_time)


func _update_wrong_way(delta: float) -> void:
	var p := player_entry()
	if p.is_empty() or p["dnf"] or p["tracker"].is_finished:
		_set_wrong_way(false)
		return
	var car: RigidBody3D = p["car"]
	var off: float = p["offset"]
	var a: Vector3 = track.curve.sample_baked(off)
	var b: Vector3 = track.curve.sample_baked(fposmod(off + 3.0, track.length))
	var tangent := (b - a).normalized()
	var v := car.linear_velocity
	var wrong := v.length() > 4.0 and v.normalized().dot(tangent) < -0.5
	_wrong_t = _wrong_t + delta if wrong else 0.0
	_set_wrong_way(_wrong_t > WRONG_WAY_TIME)


func _set_wrong_way(value: bool) -> void:
	if value != player_wrong_way:
		player_wrong_way = value
		wrong_way_changed.emit(value)


func _on_lap(entry: Dictionary, lap: int, lap_time: float) -> void:
	lap_completed.emit(entry, lap, lap_time)
	if lap == laps - 1:
		final_lap.emit(entry)


func _on_finished(entry: Dictionary) -> void:
	car_finished.emit(entry)
	if entry["is_player"]:
		_player_out(entry)


## Marks a car out of the race (wrecked).
func mark_dnf(car: Node3D) -> void:
	var e := entry_of(car)
	if not e.is_empty() and not e["dnf"] and not e["tracker"].is_finished:
		e["dnf"] = true
		if e["is_player"]:
			_player_out(e)


func _player_out(entry: Dictionary) -> void:
	if state == State.RACING:
		state = State.ENDING
		ending_left = RESULTS_DELAY
	player_out.emit(entry)


func _all_done() -> bool:
	for e in entries:
		if not e["dnf"] and not e["tracker"].is_finished:
			return false
	return true


## Positions, leader first.
func standings() -> Array:
	var list := entries.duplicate()
	list.sort_custom(func(a, b):
		if a["dnf"] != b["dnf"]:
			return not a["dnf"]
		return a["tracker"].progress_key() > b["tracker"].progress_key())
	return list


func position_of(entry: Dictionary) -> int:
	return standings().find(entry) + 1


## Ends the race now (used by the derby when one car is left).
func finish_now() -> void:
	if state != State.DONE:
		_finish_race()


func _finish_race() -> void:
	state = State.DONE
	var results: Array = []
	var place := 1
	for e in standings():
		var t: LapTracker = e["tracker"]
		results.append({"name": e["name"], "car_id": e["car_id"], "is_player": e["is_player"],
			"place": place, "time": t.finish_time if t.is_finished else -1.0,
			"best_lap": t.best_lap if t.best_lap < INF else -1.0, "dnf": e["dnf"],
			"finished": t.is_finished, "points": 0})
		place += 1
	results_ready.emit(results)

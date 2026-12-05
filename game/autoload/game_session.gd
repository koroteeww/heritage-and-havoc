extends Node
## What the player chose in the menus, carried into the race scene.

enum Mode { RACE, DERBY }

const ARENA_TRACK := "crash_arena"
const DEFAULT_TRACK := "alpine_pass"
const DEFAULT_CAR := "demo_arcade"

var mode: Mode = Mode.RACE
var car_id := DEFAULT_CAR
var track_id := DEFAULT_TRACK
var laps := 3
var opponents := 5
## Last race results: Array of Dictionary {name, car_id, is_player, place, time, dnf, points}
var last_results: Array = []


func start(new_mode: Mode, new_car: String, new_track: String = "") -> void:
	mode = new_mode
	car_id = new_car
	track_id = ARENA_TRACK if mode == Mode.DERBY else (new_track if new_track != "" else DEFAULT_TRACK)


func is_derby() -> bool:
	return mode == Mode.DERBY

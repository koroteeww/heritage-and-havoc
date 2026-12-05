class_name ResetMonitor
extends Node
## One reset routine for player and AI cars: on the reset key, when flipped,
## stuck or out of bounds. Puts the car back on the road at its tracked
## offset, facing forward, stopped, and lets other cars pass through it for
## a moment. Never touches lap state or damage.

signal car_reset

const FLIP_TIME := 2.0
const STUCK_TIME := 3.0
const STUCK_SPEED := 1.5
const GHOST_TIME := 1.5
const OUT_OF_BOUNDS_DIST := 40.0

@export var is_player := false
var track: Node
var offset_source: Callable  ## returns the car's tracked curve offset
var active := false  ## false during countdown and after finishing

var _flip_t := 0.0
var _stuck_t := 0.0
var _ghost_t := 0.0
var _pending := false

@onready var car: RigidBody3D = get_parent()


## Pure checks, kept separate for tests.
static func is_flipped(up: Vector3) -> bool:
	return up.dot(Vector3.UP) < 0.3


static func is_out_of_bounds(car_pos: Vector3, road_pos: Vector3) -> bool:
	return car_pos.distance_to(road_pos) > OUT_OF_BOUNDS_DIST or car_pos.y < road_pos.y - 15.0


func request_reset() -> void:
	_pending = true


func _physics_process(delta: float) -> void:
	if car == null or track == null:
		return
	if _ghost_t > 0.0:
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			RaceUtil.set_car_layers(car)
	if is_player and Input.is_action_just_pressed("reset_car"):
		_pending = true
	if active and not _pending:
		_flip_t = _flip_t + delta if is_flipped(car.global_basis.y) else 0.0
		var wants_to_move: bool = float(car.get("throttle_input")) > 0.3
		var slow := car.linear_velocity.length() < STUCK_SPEED
		_stuck_t = _stuck_t + delta if (slow and wants_to_move and not is_player) else 0.0
		var off: float = offset_source.call()
		var road_pos: Vector3 = track.curve.sample_baked(fposmod(off, track.length), true)
		if _flip_t > FLIP_TIME or _stuck_t > STUCK_TIME or is_out_of_bounds(car.global_position, road_pos):
			_pending = true
	if _pending:
		_do_reset()


func _do_reset() -> void:
	_pending = false
	_flip_t = 0.0
	_stuck_t = 0.0
	var off: float = offset_source.call()
	var xf := RaceUtil.car_transform_at(track.curve, track.length, off, 0.8)
	PhysicsServer3D.body_set_state(car.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, xf)
	car.global_transform = xf
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.collision_layer = RaceUtil.GHOST_LAYER
	car.collision_mask = RaceUtil.WORLD_LAYER
	_ghost_t = GHOST_TIME
	car.set_meta("damage_immune_until", Time.get_ticks_msec() + 2000)
	car_reset.emit()

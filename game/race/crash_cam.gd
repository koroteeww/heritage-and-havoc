class_name CrashCam
extends Node
## Live slow motion on big crashes involving the player (no rewind replay).
##
## A heavy impact (normal velocity change of DamageModel.HEAVY_DV or more, glass-breaking
## heavy hits included) reported by any car, where the player's car is one of the two in
## the contact, eases Engine.time_scale down to SLOW_SCALE while the camera circles the
## impact point for ORBIT_TIME seconds of real time, then eases both back. It needs the
## crash camera setting on and COOLDOWN real seconds since the last one, so derby pile-ups
## do not chain it.
##
## The player keeps control and the HUD stays up. A steering or throttle key press ends it
## early, blending back to the chase camera over BLEND_TIME. Pausing ends it at once, and
## leaving the scene always puts the time scale back to 1.
##
## All timing here is real time: the physics delta is divided by the time scale.

signal started
signal finished

const SLOW_SCALE := 0.3
const ORBIT_TIME := 2.0  ## real seconds from the trigger until the ease back starts
const BLEND_TIME := 0.3  ## real seconds for the ease into and out of slow motion
const ORBIT_SPEED := deg_to_rad(50.0)  ## radians per real second around the impact
const COOLDOWN := 8.0  ## real seconds from one start to the next
const END_ACTIONS := ["Throttle", "Steer Left", "Steer Right"]

enum Phase { IDLE, ORBIT, OUT }

var active := false
var player: Node3D
var rig: CameraRig
var _phase := Phase.IDLE
var _t := 0.0  ## real seconds into the current phase
var _since_start := INF  ## real seconds since the last start
var _offset := Vector3.ZERO  ## impact point relative to the player's car
var _out_from_scale := 1.0
var _out_from_weight := 0.0
var _last_usec := 0


## Listens to every car's impacts; `player` is the car whose crashes count.
func watch(cars: Array, player_car: Node3D, camera: CameraRig) -> void:
	player = player_car
	rig = camera
	for car in cars:
		var dm := DamageModel.of(car)
		if dm:
			dm.impact.connect(_on_impact.bind(car))


func _ready() -> void:
	process_physics_priority = -1  # before the camera rig reads the orbit
	_last_usec = Time.get_ticks_usec()


func _on_impact(pos: Vector3, _normal: Vector3, dv: float, _tangential: float, other: Object, _kind: String, car: Node) -> void:
	if dv < DamageModel.HEAVY_DV or active or not Settings.crash_camera:
		return
	if car != player and other != player:
		return
	if _since_start < COOLDOWN or player == null or not is_instance_valid(player):
		return
	if is_inside_tree() and get_tree().paused:
		return
	_start(pos)


func _start(pos: Vector3) -> void:
	active = true
	_phase = Phase.ORBIT
	_t = 0.0
	_since_start = 0.0
	_offset = pos - player.global_position
	if rig:
		rig.orbit_center = pos
		rig.orbit_angle = CameraRig.angle_towards(pos, rig.global_position)
		rig.orbit_weight = 0.0
	started.emit()


## Advances the camera and time scale by `real_dt` seconds of real time.
func step(real_dt: float) -> void:
	_since_start += real_dt
	if not active:
		return
	_t += real_dt
	var scale := 1.0
	var weight := 0.0
	match _phase:
		Phase.ORBIT:
			var k := smoothstep(0.0, BLEND_TIME, _t)
			scale = lerpf(1.0, SLOW_SCALE, k)
			weight = k
			if _t >= ORBIT_TIME:
				_begin_out(scale, weight)
		Phase.OUT:
			var k := smoothstep(0.0, BLEND_TIME, _t)
			scale = lerpf(_out_from_scale, 1.0, k)
			weight = lerpf(_out_from_weight, 0.0, k)
			if _t >= BLEND_TIME:
				_finish()
				return
	Engine.time_scale = scale
	if rig:
		rig.orbit_weight = weight
		rig.orbit_angle += ORBIT_SPEED * real_dt
		if is_instance_valid(player):
			rig.orbit_center = player.global_position + _offset


func _begin_out(from_scale: float, from_weight: float) -> void:
	_phase = Phase.OUT
	_t = 0.0
	_out_from_scale = from_scale
	_out_from_weight = from_weight


func _finish() -> void:
	var was_active := active
	active = false
	_phase = Phase.IDLE
	Engine.time_scale = 1.0
	if rig and is_instance_valid(rig):
		rig.orbit_weight = 0.0
	if was_active:
		finished.emit()


func _physics_process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := minf((now - _last_usec) / 1000000.0, 0.1)
	_last_usec = now
	step(real_dt)


func _input(event: InputEvent) -> void:
	if _phase != Phase.ORBIT or event.is_echo():
		return
	for action in END_ACTIONS:
		if event.is_action_pressed(action):
			_begin_out(Engine.time_scale, rig.orbit_weight if rig else 0.0)
			return


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_finish()


func _exit_tree() -> void:
	_finish()
	Engine.time_scale = 1.0

class_name ScriptedDriver
extends Node
## Drives the parent vehicle through a named input script for handling tests.
##
## Steering is pressed like a key (-1, 0 or 1) and goes through the same InputShaper as the
## keyboard, so telemetry shows what a player would get. Scripts:
## - straight_full: full throttle, no steering, for STRAIGHT_TIME.
## - step_steer_150: accelerate to 150 km/h, hold the left key for STEP_HOLD while holding speed,
##   then release for STEP_AFTER.
## - brake_100_to_0: accelerate to 100 km/h, then full brake until stopped.
## - slalom: hold 80 km/h and swap left and right every SLALOM_HALF seconds for SLALOM_TIME.
## `phase` names the current part ("accelerate", "hold", "steer", "release", "brake", "done") and
## `phase_time` counts seconds in it.

const STRAIGHT_TIME := 35.0
const STEP_SPEED := 150.0
const STEP_HOLD := 4.0
const STEP_AFTER := 2.0
const BRAKE_SPEED := 100.0
const SLALOM_SPEED := 80.0
const SLALOM_HALF := 1.0
const SLALOM_TIME := 10.0
const STOPPED_KMH := 1.0

var script_name := "straight_full"
var phase := "accelerate"
var phase_time := 0.0
var steer_state := 0.0

@onready var car: Vehicle = get_parent()


func done() -> bool:
	return phase == "done"


func _physics_process(delta: float) -> void:
	if car == null or done():
		return
	phase_time += delta
	var kmh := car.linear_velocity.length() * 3.6
	var keys := 0.0
	var throttle := 0.0
	var brake := 0.0
	match script_name:
		"straight_full":
			throttle = 1.0
			if phase_time >= STRAIGHT_TIME:
				_next("done")
		"step_steer_150":
			if phase == "accelerate":
				throttle = 1.0
				if kmh >= STEP_SPEED:
					_next("steer")
			elif phase == "steer":
				keys = 1.0
				throttle = _hold_speed(kmh, STEP_SPEED)
				if phase_time >= STEP_HOLD:
					_next("release")
			elif phase == "release":
				throttle = _hold_speed(kmh, STEP_SPEED)
				if phase_time >= STEP_AFTER:
					_next("done")
		"brake_100_to_0":
			if phase == "accelerate":
				throttle = 1.0
				if kmh >= BRAKE_SPEED:
					_next("brake")
			elif phase == "brake":
				brake = 1.0
				if kmh < STOPPED_KMH:
					_next("done")
		"slalom":
			if phase == "accelerate":
				throttle = 1.0
				if kmh >= SLALOM_SPEED:
					_next("steer")
			elif phase == "steer":
				keys = 1.0 if int(phase_time / SLALOM_HALF) % 2 == 0 else -1.0
				throttle = _hold_speed(kmh, SLALOM_SPEED)
				if phase_time >= SLALOM_TIME:
					_next("done")
	steer_state = InputShaper.step(steer_state, keys, false, delta)
	car.steering_input = InputShaper.output(steer_state, kmh, InputShaper.lock_for(car), car.steering_exponent)
	car.throttle_input = throttle
	car.brake_input = brake
	if done():
		car.throttle_input = 0.0
		car.steering_input = 0.0


func _next(p: String) -> void:
	phase = p
	phase_time = 0.0


## Part throttle that holds a target speed.
static func _hold_speed(kmh: float, target: float) -> float:
	return clampf((target - kmh) * 0.15 + 0.3, 0.0, 1.0)

class_name PlayerController
extends Node
## Feeds keyboard/gamepad input to the parent GEVP Vehicle while enabled.
## Steering goes through InputShaper: keys ramp in and are limited with speed, a stick only
## gets the speed limit. The driving assists from Settings are applied on spawn and whenever
## they change.

const STICK_DEADZONE := 0.3

var enabled := false
var steer_state := 0.0
var _analog_steer := false

@onready var car: RigidBody3D = get_parent()


func _ready() -> void:
	Settings.changed.connect(_apply_assists)
	_apply_assists()


func _apply_assists() -> void:
	if car is Vehicle:
		Settings.apply_assists(car, Settings.abs_enabled, Settings.traction_control, Settings.stability_assist)


func _input(event: InputEvent) -> void:
	# The last device that steered decides whether steering is shaped. Stick noise inside the
	# deadzone does not count, so it cannot switch off shaping while a key is held.
	if not (event.is_action("Steer Left") or event.is_action("Steer Right")):
		return
	if event is InputEventJoypadMotion:
		if absf(event.axis_value) > STICK_DEADZONE:
			_analog_steer = true
	else:
		_analog_steer = false


func _physics_process(delta: float) -> void:
	if car == null:
		return
	if not enabled or DamageModel.is_wrecked(car):
		car.throttle_input = 0.0
		car.brake_input = 1.0 if not enabled else 0.0
		car.steering_input = 0.0
		steer_state = 0.0
		return
	var brake := Input.get_action_strength("Brakes")
	var throttle := pow(Input.get_action_strength("Throttle"), 2.0)
	var steer := Input.get_action_strength("Steer Left") - Input.get_action_strength("Steer Right")
	steer_state = InputShaper.step(steer_state, steer, _analog_steer, delta)
	car.steering_input = InputShaper.output(steer_state, car.linear_velocity.length() * 3.6,
			InputShaper.lock_for(car), car.steering_exponent)
	car.handbrake_input = Input.get_action_strength("Handbrake")
	car.clutch_input = clampf(Input.get_action_strength("Clutch") + car.handbrake_input, 0.0, 1.0)
	if Input.is_action_just_pressed("Toggle Transmission"):
		car.automatic_transmission = not car.automatic_transmission
	if Input.is_action_just_pressed("Shift Up"):
		car.manual_shift(1)
	if Input.is_action_just_pressed("Shift Down"):
		car.manual_shift(-1)
	# In reverse gear the pedals swap, as in the vehicle addon's controller.
	if car.current_gear == -1:
		car.throttle_input = brake
		car.brake_input = throttle
	else:
		car.throttle_input = throttle
		car.brake_input = brake

class_name PlayerController
extends Node
## Feeds keyboard/gamepad input to the parent GEVP Vehicle while enabled.

var enabled := false

@onready var car: RigidBody3D = get_parent()


func _physics_process(_delta: float) -> void:
	if car == null:
		return
	if not enabled or DamageModel.is_wrecked(car):
		car.throttle_input = 0.0
		car.brake_input = 1.0 if not enabled else 0.0
		car.steering_input = 0.0
		return
	var brake := Input.get_action_strength("Brakes")
	var throttle := pow(Input.get_action_strength("Throttle"), 2.0)
	car.steering_input = Input.get_action_strength("Steer Left") - Input.get_action_strength("Steer Right")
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

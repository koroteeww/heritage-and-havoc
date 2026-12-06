class_name Telemetry
extends Node
## Handling telemetry for the parent vehicle, for smoke runs and tuning.
##
## Each physics tick it takes a sample; with `print_lines` on it prints one line at 20 Hz:
## TELEMETRY t speed steer_in steer_out yaw_rate slip_f slip_r tcs abs stab
## speed in km/h, steer_in the steering input sent to the vehicle (-1..1, left positive),
## steer_out the front wheels' mean steer angle in degrees, yaw_rate in deg/s (left positive),
## slip_f and slip_r the largest tyre slip angle on each axle in degrees, and the three assists
## as 0 or 1.

const PRINT_HZ := 20.0

var print_lines := true
var elapsed := 0.0
var last := {}
var _since_print := 0.0

@onready var car: Vehicle = get_parent()


## True while any wheel has its brake released by ABS.
static func abs_active(v: Vehicle) -> bool:
	for w in v.wheel_array:
		if w.abs_enable_time > v.delta_time:
			return true
	return false


## The car's heading on the ground plane in degrees (cars face -Z).
static func heading_deg(v: Node3D) -> float:
	var fwd := -v.global_basis.z
	return rad_to_deg(atan2(-fwd.x, -fwd.z))


static func _max_slip_deg(wheels: Array) -> float:
	var m := 0.0
	for w in wheels:
		if w and absf(w.slip_vector.x) > absf(m):
			m = w.slip_vector.x
	return rad_to_deg(m)


static func sample(v: Vehicle) -> Dictionary:
	return {
		"speed": v.linear_velocity.length() * 3.6,
		"steer_in": v.steering_input,
		"steer_out": rad_to_deg((v.front_left_wheel.rotation.y + v.front_right_wheel.rotation.y) * 0.5),
		"yaw_rate": rad_to_deg(v.angular_velocity.y),
		"slip_f": _max_slip_deg([v.front_left_wheel, v.front_right_wheel]),
		"slip_r": _max_slip_deg([v.rear_left_wheel, v.rear_right_wheel]),
		"tcs": v.tcs_active,
		"abs": abs_active(v),
		"stab": v.stability_active,
	}


func _physics_process(delta: float) -> void:
	if car == null or not car.is_ready:
		return
	elapsed += delta
	last = sample(car)
	_since_print += delta
	if print_lines and _since_print >= 1.0 / PRINT_HZ - 0.0001:
		_since_print = 0.0
		print("TELEMETRY %.2f %.1f %.3f %.2f %.1f %.2f %.2f %d %d %d" % [elapsed, last["speed"], last["steer_in"],
				last["steer_out"], last["yaw_rate"], last["slip_f"], last["slip_r"],
				int(last["tcs"]), int(last["abs"]), int(last["stab"])])

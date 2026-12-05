class_name CameraRig
extends Camera3D
## Chase, far chase and bumper views. Keeps world-up when the car flips.

enum View { CHASE, FAR, BUMPER }

const VIEWS := {
	View.CHASE: {"dist": 6.0, "height": 2.0, "look_ahead": 4.0, "fov": 70.0},
	View.FAR: {"dist": 9.5, "height": 3.2, "look_ahead": 5.0, "fov": 65.0},
	View.BUMPER: {"dist": -1.2, "height": 1.05, "look_ahead": 30.0, "fov": 80.0},
}

var target: Node3D
var view := View.CHASE
var _smoothed_dir := Vector3.FORWARD
var _snap := true


func follow(car: Node3D) -> void:
	target = car
	_snap = true


func next_view() -> void:
	view = (view + 1) % VIEWS.size()
	_snap = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_next"):
		next_view()


func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var cfg: Dictionary = VIEWS[view]
	fov = cfg["fov"]
	# Direction from the car's heading on the ground plane, ignoring roll/pitch.
	var fwd := -target.global_basis.z  # cars face -Z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = _smoothed_dir
	fwd = fwd.normalized()
	var vel: Vector3 = target.linear_velocity if target is RigidBody3D else Vector3.ZERO
	if vel.length() > 3.0 and view != View.BUMPER:
		var vflat := Vector3(vel.x, 0, vel.z).normalized()
		if vflat.dot(fwd) > 0.0:
			fwd = fwd.lerp(vflat, 0.35).normalized()
	var k := 1.0 if _snap else clampf(delta * 6.0, 0.0, 1.0)
	_smoothed_dir = _smoothed_dir.slerp(fwd, k).normalized() if _smoothed_dir.length() > 0.5 else fwd
	_snap = false
	var desired: Vector3 = target.global_position - _smoothed_dir * float(cfg["dist"]) + Vector3.UP * float(cfg["height"])
	if view == View.BUMPER:
		global_position = desired
	else:
		global_position = global_position.lerp(desired, 1.0 if k >= 1.0 else clampf(delta * 10.0, 0.0, 1.0))
	var look: Vector3 = target.global_position + _smoothed_dir * float(cfg["look_ahead"]) + Vector3.UP * 0.8
	if global_position.distance_to(look) > 0.1:
		look_at(look, Vector3.UP)

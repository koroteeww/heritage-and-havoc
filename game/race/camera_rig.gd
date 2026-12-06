class_name CameraRig
extends Camera3D
## Chase, far chase and bumper views. Keeps world-up when the car flips.
##
## The chase view follows docs/research/look-and-feel.md: about 1.7 m up and 5.5 m back,
## looking slightly down at a point ahead of the car, a vertical field of view near 56° that
## widens a little with speed, and a soft yaw lag so the car swings 10–20° off the camera axis
## in corners before the camera catches up.
##
## The crash camera can pull it away to circle a point: it sets `orbit_center`, `orbit_angle`
## and `orbit_weight` (0 = chase view, 1 = fully on the orbit), and the rig blends between them.

enum View { CHASE, FAR, BUMPER }

const VIEWS := {
	View.CHASE: {"dist": 5.5, "height": 1.7, "look_ahead": 10.0, "look_height": 1.2, "fov": 56.0},
	View.FAR: {"dist": 9.5, "height": 3.2, "look_ahead": 5.0, "look_height": 0.8, "fov": 60.0},
	View.BUMPER: {"dist": -1.2, "height": 1.05, "look_ahead": 30.0, "look_height": 0.8, "fov": 75.0},
}
## Seconds for the camera to close most of the gap to the car's heading.
const LAG_TIME := 0.28
## The car never swings further than this off the camera axis.
const MAX_LAG_DEG := 20.0
## Degrees the field of view opens by at FOV_FULL_KMH and above.
const FOV_GAIN := 8.0
const FOV_FULL_KMH := 250.0
const ORBIT_RADIUS := 6.5  ## m from the orbit centre on the ground plane
const ORBIT_HEIGHT := 2.2  ## m above the orbit centre
const ORBIT_LOOK_HEIGHT := 0.6  ## m above the orbit centre the camera looks at

var target: Node3D
var view := View.CHASE
var orbit_weight := 0.0
var orbit_center := Vector3.ZERO
var orbit_angle := 0.0  ## radians around world up; 0 puts the camera on the +Z side
var _smoothed_dir := Vector3.FORWARD
var _snap := true


## Field of view for a view's base value at this speed.
static func fov_at(base: float, speed_kmh: float) -> float:
	var t := clampf(speed_kmh / FOV_FULL_KMH, 0.0, 1.0)
	return base + FOV_GAIN * t * t


## Keeps a lagging camera direction within MAX_LAG_DEG of the car's direction.
static func limit_lag(dir: Vector3, fwd: Vector3) -> Vector3:
	var angle := dir.angle_to(fwd)
	var max_angle := deg_to_rad(MAX_LAG_DEG)
	if angle <= max_angle:
		return dir
	return fwd.slerp(dir, max_angle / angle).normalized()


## One step of the camera direction easing towards the car's direction.
static func follow_dir(dir: Vector3, fwd: Vector3, delta: float) -> Vector3:
	var k := 1.0 - exp(-delta / LAG_TIME)
	return limit_lag(dir.slerp(fwd, k).normalized(), fwd)


## Camera placement on the orbit around `center` at `angle`, looking at the centre.
static func orbit_transform(center: Vector3, angle: float) -> Transform3D:
	var pos := center + Vector3(sin(angle), 0.0, cos(angle)) * ORBIT_RADIUS + Vector3.UP * ORBIT_HEIGHT
	return Transform3D(Basis(), pos).looking_at(center + Vector3.UP * ORBIT_LOOK_HEIGHT, Vector3.UP)


## Orbit angle that puts the camera on the same side of `center` as `pos`.
static func angle_towards(center: Vector3, pos: Vector3) -> float:
	return atan2(pos.x - center.x, pos.z - center.z)


func follow(car: Node3D) -> void:
	target = car
	_snap = true
	fov = VIEWS[view]["fov"]


func next_view() -> void:
	view = (view + 1) % VIEWS.size()
	_snap = true
	fov = VIEWS[view]["fov"]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_next"):
		next_view()


func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var cfg: Dictionary = VIEWS[view]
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
	if _snap or view == View.BUMPER or _smoothed_dir.length() < 0.5:
		_smoothed_dir = fwd
	else:
		_smoothed_dir = follow_dir(_smoothed_dir, fwd, delta)
	_snap = false
	var desired: Vector3 = target.global_position - _smoothed_dir * float(cfg["dist"]) + Vector3.UP * float(cfg["height"])
	# Position follows the car exactly; the smoothed direction gives the softness.
	global_position = desired
	var look: Vector3 = target.global_position + _smoothed_dir * float(cfg["look_ahead"]) + Vector3.UP * float(cfg["look_height"])
	if global_position.distance_to(look) > 0.1:
		look_at(look, Vector3.UP)
	var target_fov := fov_at(float(cfg["fov"]), vel.length() * 3.6)
	fov = lerpf(fov, target_fov, clampf(delta * 3.0, 0.0, 1.0))
	if orbit_weight > 0.0:
		global_transform = global_transform.interpolate_with(orbit_transform(orbit_center, orbit_angle), orbit_weight)

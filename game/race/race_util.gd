class_name RaceUtil
extends RefCounted
## Shared helpers for placing cars on a track curve.

const CAR_LAYER := 2
const WORLD_LAYER := 1
const GHOST_LAYER := 4
## Collider groups a car can drive on; contacts with these from below are not crashes.
const GROUND_GROUPS := ["Road", "Kerb", "Grass", "Dirt"]


## Transform on the curve at an offset: the car's nose (-Z, Godot's forward)
## along the race direction, pitched and banked with the road surface, lifted
## a little above it.
static func car_transform_at(curve: Curve3D, length: float, offset: float, lift: float = 0.6, lateral: float = 0.0) -> Transform3D:
	var o := fposmod(offset, length)
	var p := curve.sample_baked(o, true)
	var fwd := curve.sample_baked(fposmod(o + 0.75, length), true) - curve.sample_baked(fposmod(o - 0.75, length), true)
	if fwd.length() < 0.001:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd)
	# The curve's own banking: the angle its tilted frame turns about the
	# direction of travel, measured so it holds whatever the curve's axis convention.
	var plain := curve.sample_baked_with_rotation(o, true, false).basis.y
	var tilted := curve.sample_baked_with_rotation(o, true, true).basis.y
	var tilt := plain.signed_angle_to(tilted, fwd)
	if absf(tilt) > 0.0001:
		right = right.rotated(fwd, tilt)
		up = up.rotated(fwd, tilt)
	var basis := Basis(right, up, -fwd)  # columns: x=right, y=up, z=back
	return Transform3D(basis, p + up * lift + right * lateral)


## Puts cars on the car layer so ghosting after a reset can exclude them.
static func set_car_layers(car: CollisionObject3D) -> void:
	car.collision_layer = CAR_LAYER
	car.collision_mask = WORLD_LAYER | CAR_LAYER


## Value of a "key=value" argument given after "--" on the command line.
static func cmdline_arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return default


## Race time as m:ss.cc; negative or infinite times show the placeholder.
static func format_time(t: float, placeholder: String = "--") -> String:
	if t < 0.0 or t == INF:
		return placeholder
	var cs := int(round(t * 100.0))  # whole hundredths, so 59.999 s shows as 1:00.00
	return "%d:%02d.%02d" % [cs / 6000, (cs / 100) % 60, cs % 100]


## Saves what the viewport shows after the next frame is drawn.
static func save_screenshot(vp: Viewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)

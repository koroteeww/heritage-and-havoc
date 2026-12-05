class_name RaceUtil
extends RefCounted
## Shared helpers for placing cars on a track curve.

const CAR_LAYER := 2
const WORLD_LAYER := 1
const GHOST_LAYER := 4


## Transform on the curve at an offset: car +Z along the race direction,
## lifted a little above the road.
static func car_transform_at(curve: Curve3D, length: float, offset: float, lift: float = 0.6, lateral: float = 0.0) -> Transform3D:
	var o := fposmod(offset, length)
	var p := curve.sample_baked(o, true)
	var ahead := curve.sample_baked(fposmod(o + 2.0, length), true)
	var fwd := ahead - p
	fwd.y = 0.0
	if fwd.length() < 0.001:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var right := Vector3.UP.cross(fwd).normalized()  # car's local -X side
	var basis := Basis(-right, Vector3.UP, fwd)  # columns: x=left, y=up, z=forward
	return Transform3D(basis, p + Vector3.UP * lift - right * lateral)


## Puts cars on the car layer so ghosting after a reset can exclude them.
static func set_car_layers(car: CollisionObject3D) -> void:
	car.collision_layer = CAR_LAYER
	car.collision_mask = WORLD_LAYER | CAR_LAYER

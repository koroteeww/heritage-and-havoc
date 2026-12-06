class_name NameTag
extends Label3D
## A rival's name and country floating above their car. It always faces the
## camera at a fixed screen size, fades out between FADE_NEAR and FADE_FAR
## metres, hides when the car is behind the camera, and greys out once the car
## is wrecked. Walls and scenery in front of it hide it (depth tested).
## The fade is done here rather than with visibility ranges, which the Mobile
## renderer may not fade.

const ROOF_CLEARANCE := 1.6  ## m above the roof
const FADE_NEAR := 25.0
const FADE_FAR := 80.0
const LIVE_COLOR := Color(1.0, 1.0, 1.0)
const WRECKED_COLOR := Color(0.55, 0.55, 0.55)

var car: Node3D
var height := 1.2  ## roof height above the car's origin, m


## Makes a tag for `car` and adds it as the car's child.
static func create(target: Node3D, driver_name: String, country: String, roof_height: float) -> NameTag:
	var tag := NameTag.new()
	tag.name = "NameTag"
	tag.car = target
	tag.height = roof_height
	tag.text = "%s  %s" % [driver_name, country]
	target.add_child(tag)
	return tag


## Tag opacity for a camera distance: 1 up to FADE_NEAR, 0 from FADE_FAR.
static func opacity_for(distance: float) -> float:
	return clampf((FADE_FAR - distance) / (FADE_FAR - FADE_NEAR), 0.0, 1.0)


## True when `point` is behind the camera (cameras look down their -Z).
static func is_behind(camera: Transform3D, point: Vector3) -> bool:
	return (point - camera.origin).dot(-camera.basis.z) <= 0.0


func _init() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fixed_size = true
	pixel_size = 0.0007
	font_size = 32
	outline_size = 10
	no_depth_test = false
	shaded = false
	double_sided = true
	# Above the car whichever way up it is, so a rolled wreck's tag stays on top.
	top_level = true


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		refresh(cam.global_transform)


## Places the tag above the car and sets its visibility and colour for a camera.
func refresh(camera: Transform3D) -> void:
	if car == null or not is_instance_valid(car):
		visible = false
		return
	global_position = car.global_position + Vector3.UP * (height + ROOF_CLEARANCE)
	var alpha := opacity_for(camera.origin.distance_to(global_position))
	visible = alpha > 0.0 and not is_behind(camera, global_position)
	if not visible:
		return
	var c := WRECKED_COLOR if DamageModel.is_wrecked(car) else LIVE_COLOR
	modulate = Color(c, alpha)
	outline_modulate = Color(0.0, 0.0, 0.0, alpha)

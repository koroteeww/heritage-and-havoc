extends Node3D
## Smoke run for one roster car on a long flat straight.
## 1. Drops the car and checks after 2 s that it rests level on all four wheels at its modelled
##    ride height.
## 2. Holds full throttle for `seconds` and checks the plateau speed against the car's
##    top_speed_kmh within 15 %.
## Args after "--": car=<id> seconds=S shot=path.png
## With shot= (windowed runs) it saves a 3/4 screenshot after the rest check and exits there.
## Prints SMOKE_RESULT lines and exits non-zero on failure.

const REST_TIME := 2.0
const SPEED_TOLERANCE := 0.15
const PLATEAU_WINDOW := 5.0

var car: Vehicle
var data: CarData
var drive_seconds := 90.0
var shot := ""
var elapsed := 0.0
var ok := true
var phase := "rest"
var speed_log: Array[float] = []
var cam: Camera3D


func arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return default


func _ready() -> void:
	var id := arg("car", "c64_coupe")
	drive_seconds = float(arg("seconds", "90"))
	shot = arg("shot", "")
	data = CarRoster.data(id)
	_build_world()
	car = CarRoster.instantiate(id)
	car.position = Vector3(0, 0.3, 0)
	add_child(car)
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 30.0
	cam.position = Vector3(-6.0, 2.0, -7.2)
	cam.look_at(Vector3(0, 0.6, 0.1))


func _build_world() -> void:
	var ground := StaticBody3D.new()
	ground.add_to_group("Road")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 8000)
	shape.shape = box
	shape.position = Vector3(0, -0.5, -3950)
	ground.add_child(shape)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 8000)
	mesh.mesh = plane
	mesh.position = Vector3(0, 0, -3950)
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.22, 0.22, 0.23)
	mesh.material_override = asphalt
	ground.add_child(mesh)
	add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)


func _physics_process(delta: float) -> void:
	elapsed += delta
	if phase == "rest" and elapsed >= REST_TIME:
		_check_rest()
		phase = "shot" if shot != "" else "drive"
		if phase == "shot":
			_take_shot()
		elapsed = 0.0
	elif phase == "drive":
		car.throttle_input = 1.0
		car.brake_input = 0.0
		car.steering_input = 0.0
		var kmh := car.linear_velocity.length() * 3.6
		speed_log.append(kmh)
		if elapsed >= drive_seconds:
			_check_speed(delta)
			_finish()


func _check_rest() -> void:
	var contacts := 0
	for w in [car.front_left_wheel, car.front_right_wheel, car.rear_left_wheel, car.rear_right_wheel]:
		if w.is_colliding():
			contacts += 1
	var tilt := rad_to_deg(car.global_transform.basis.y.angle_to(Vector3.UP))
	var height := car.global_position.y
	print("SMOKE_RESULT phase=rest car=%s wheels_on_ground=%d tilt_deg=%.2f ride_height_offset_m=%.3f speed_ms=%.3f" % [
			data.id, contacts, tilt, height, car.linear_velocity.length()])
	if contacts != 4 or tilt > 1.5 or absf(height) > 0.05 or car.linear_velocity.length() > 0.1:
		print("SMOKE_FAIL car is not resting level on four wheels")
		ok = false


func _check_speed(delta: float) -> void:
	var window := mini(speed_log.size(), int(PLATEAU_WINDOW / delta))
	var tail := speed_log.slice(speed_log.size() - window)
	var plateau: float = tail.max()
	var gain: float = tail.back() - tail.front()
	var error := (plateau - data.top_speed_kmh) / data.top_speed_kmh
	print("SMOKE_RESULT phase=speed car=%s seconds=%.0f plateau_kmh=%.1f gain_last_%ds_kmh=%.2f spec_kmh=%.0f error=%+.1f%% distance_m=%.0f" % [
			data.id, drive_seconds, plateau, int(PLATEAU_WINDOW), gain, data.top_speed_kmh, error * 100.0,
			-car.global_position.z])
	if absf(error) > SPEED_TOLERANCE:
		print("SMOKE_FAIL plateau speed is more than 15% off the spec top speed")
		ok = false


func _take_shot() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot)
	print("SMOKE_RESULT phase=shot path=%s" % shot)
	_finish()


func _finish() -> void:
	set_physics_process(false)
	get_tree().quit(0 if ok else 1)

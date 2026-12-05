extends Node3D
## Smoke run: demo cars on flat ground under scripted throttle.
## Args after "--": cars=N seconds=S shot=path.png
## Prints SMOKE_RESULT lines and exits non-zero on failure.

const CAR_SCENE := preload("res://addons/gevp/scenes/arcade_car.tscn")

var cars: Array = []
var starts: Array = []
var elapsed := 0.0
var frames := 0
var physics_usec := 0
var physics_frames := 0
var duration := 5.0
var shot := ""


func arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return default


func _ready() -> void:
	duration = float(arg("seconds", "5"))
	shot = arg("shot", "")
	var count := int(arg("cars", "1"))
	_build_ground()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	add_child(env)
	Settings.apply_to_world(sun, env.environment)
	for i in count:
		var car: RigidBody3D = CAR_SCENE.instantiate()
		car.position = Vector3((i % 3) * 5.0 - 5.0, 0.6, -float(i / 3) * 9.0)
		car.contact_monitor = true
		car.max_contacts_reported = 4
		add_child(car)
		cars.append(car)
		starts.append(car.position)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 6, 14)
	add_child(cam)
	cam.look_at(Vector3(0, 0, -20))


func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.add_to_group("Road")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 2000)
	shape.shape = box
	shape.position = Vector3(0, -0.5, -900)
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 2000)
	mesh.mesh = pm
	mesh.position = Vector3(0, 0, -900)
	body.add_child(mesh)
	add_child(body)


func _physics_process(_delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	if elapsed > 0.5:
		for car in cars:
			car.throttle_input = 1.0
			car.brake_input = 0.0
	physics_usec += Time.get_ticks_usec() - t0
	physics_frames += 1


var phys_sum := 0.0
var proc_sum := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	frames += 1
	phys_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	proc_sum += Performance.get_monitor(Performance.TIME_PROCESS)
	if elapsed < duration:
		return
	set_process(false)
	var ok := true
	var min_dist := INF
	for i in cars.size():
		var d: float = (cars[i].position - starts[i]).length()
		min_dist = minf(min_dist, d)
	var fps := frames / elapsed
	var phys_ms := phys_sum / frames * 1000.0
	var proc_ms := proc_sum / frames * 1000.0
	print("SMOKE_RESULT cars=%d seconds=%.1f min_distance_m=%.1f avg_fps=%.1f physics_ms=%.2f process_ms=%.2f res=%s renderer=%s" % [
		cars.size(), elapsed, min_dist, fps, phys_ms, proc_ms, get_viewport().get_visible_rect().size,
		RenderingServer.get_current_rendering_method()])
	if min_dist < 30.0:
		print("SMOKE_FAIL a car covered less than 30 m")
		ok = false
	if shot != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
	get_tree().quit(0 if ok else 1)

extends Node3D
## Crash smoke: two cars meet nose to nose at about 60 km/h on flat ground.
## Checks for a dent, a detached front bumper and no physics explosion, and
## saves screenshots before and after. Args after "--": car=<id> shot=<prefix>

var a: RigidBody3D
var b: RigidBody3D
var cam: Camera3D
var t := 0.0
var shot := ""
var max_part_speed := 0.0
var _shot_before := false


func arg(key: String, default: String) -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with(key + "="):
			return x.substr(key.length() + 1)
	return default


func _ready() -> void:
	shot = arg("shot", "")
	var car_id := arg("car", "c64_coupe")
	var ground := StaticBody3D.new()
	ground.add_to_group("Road")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	cs.shape = box
	cs.position.y = -0.5
	ground.add_child(cs)
	var mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	mesh.mesh = pm
	ground.add_child(mesh)
	add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	add_child(env)
	a = _spawn(car_id, Vector3(0, 0.5, 20), 0.0, 0)  # faces -Z, toward b
	b = _spawn(car_id, Vector3(0.4, 0.5, -20), PI, 1)
	cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(-7, 2.2, 2.5)
	cam.look_at(Vector3(0, 0.7, 0))


func _spawn(id: String, pos: Vector3, yaw: float, paint: int) -> RigidBody3D:
	var c := CarCatalog.instantiate(id, paint)
	c.position = pos
	c.rotation.y = yaw
	add_child(c)
	RaceUtil.set_car_layers(c)
	var dm := DamageModel.new()
	dm.name = "DamageModel"
	c.add_child(dm)
	c.set_meta("damage_immune_until", 0)
	return c


func _physics_process(delta: float) -> void:
	t += delta
	if t < 1.0:
		return
	# Drive both cars straight at each other, then hold their speed near 60 km/h.
	for c: RigidBody3D in [a, b]:
		var speed := c.linear_velocity.length()
		c.steering_input = 0.0
		c.throttle_input = 1.0 if speed < 16.5 and t < 6.0 else 0.0
		c.brake_input = 0.0
	for n in get_children():
		if n is RigidBody3D and n != a and n != b:
			max_part_speed = maxf(max_part_speed, n.linear_velocity.length())
	max_part_speed = maxf(max_part_speed, maxf(a.linear_velocity.length(), b.linear_velocity.length()))


func _process(_delta: float) -> void:
	if shot != "" and not _shot_before and a.global_position.distance_to(b.global_position) < 9.0:
		_shot_before = true
		_save(shot + "_before.png")
	if t < 8.0:
		return
	set_process(false)
	var da := DamageModel.of(a)
	var db := DamageModel.of(b)
	var debris := 0
	for n in get_children():
		if n is RigidBody3D and n != a and n != b:
			debris += 1
	print("SMOKE_RESULT crash damage_a=%.0f damage_b=%.0f impacts_a=%d impacts_b=%d debris=%d max_speed_ms=%.1f" % [
		da.damage, db.damage, da.impact_points.size(), db.impact_points.size(), debris, max_part_speed])
	var ok := da.impact_points.size() > 0 and db.impact_points.size() > 0 and debris >= 1 and max_part_speed < 100.0
	if not ok:
		print("SMOKE_FAIL crash did not dent, detach a bumper, or exploded")
	cam.position = Vector3(-5.5, 1.8, (a.global_position.z + b.global_position.z) * 0.5 + 3.0)
	cam.look_at((a.global_position + b.global_position) * 0.5 + Vector3.UP * 0.5)
	if shot != "":
		await get_tree().process_frame
		await _save(shot + "_after.png")
	get_tree().quit(0 if ok else 1)


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

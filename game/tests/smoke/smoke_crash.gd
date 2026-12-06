extends Node3D
## Crash smoke in three scenarios on flat ground, run one after the other.
## Head-on: two cars meet nose to nose at about 60 km/h. Checks for dents, a
## detached front bumper, and that no detached part moves faster than
## MAX_PART_SPEED relative to the car it came from (no physics explosion).
## Scrape: a third car slides along a wall at about 60 km/h, pressed into it.
## Checks for at least one scrape impact and spark emission.
## Rollover: a fourth car is struck side-on at 100 km/h by a fifth; the
## heavy hit drops its upright assist, and it must roll at least ROLL_MIN_DEG.
## Head-on and scrape: driving on the road alone reports no impacts.
## Saves screenshots before and after the head-on, during the scrape and of the roll.
## Args after "--": car=<id> shot=<prefix>

const MAX_PART_SPEED := 30.0
const HEAD_ON_END := 8.0
const SCRAPE_END := 16.0
const WALL_X := 50.0  ## inner face of the scrape wall
const SCRAPE_PUSH := 2.5  ## m/s² pressing the scraping car into the wall
const ROLL_END := 23.0
const ROLL_X := -60.0  ## the rollover happens here, in open ground away from the other cars
const ROLL_GAP := 5.0  ## m between the striker's nose and the struck car's side at launch
const STRIKE_SPEED := 100.0 / 3.6
const ROLL_MIN_DEG := 90.0

var a: RigidBody3D
var b: RigidBody3D
var s: RigidBody3D
var r: RigidBody3D  ## struck side-on and expected to roll
var k: RigidBody3D  ## the striker
var max_roll_deg := 0.0
var max_struck_dv := 0.0  ## largest one-step velocity change of the struck car
var _struck_prev_v := Vector3.ZERO
var min_upright_spring := INF  ## lowest upright spring of the struck car during the roll
var _launched := false
var _roll_shot := false
var _scrape_ok := false
var _scrape_done := false
var fx: CrashFx
var cam: Camera3D
var t := 0.0
var shot := ""
var max_part_speed := 0.0
var scrape_kinds := {}
var first_scrape_t := -1.0
var max_slide := 0.0
var last_scrape_t := -1.0
var max_scrape_gap := 0.0
var road_impacts := 0  ## impacts reported by the head-on cars while still far apart
var sparks_at_scrape_start := 0
var _shot_before := false
var _head_on_done := false
var _scrape_shot := false
var _finished := false
var _head_on_ok := false
var _holding_camera := false  ## the head-on "after" shot is being saved


func arg(key: String, default: String) -> String:
	return RaceUtil.cmdline_arg(key, default)


func _ready() -> void:
	shot = arg("shot", "")
	var car_id := arg("car", "c64_coupe")
	fx = CrashFx.new()
	add_child(fx)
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
	_add_wall()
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
	s = _spawn(car_id, Vector3(WALL_X - _half_width(car_id) - 0.15, 0.5, 30), 0.0, 2)
	DamageModel.of(s).impact.connect(_on_scrape_car_impact)
	r = _spawn(car_id, Vector3(ROLL_X, 0.5, 0.0), 0.0, 3)  # faces -Z, its left side toward the striker
	var reach := _half_length(car_id)
	k = _spawn(car_id, Vector3(ROLL_X - _half_width(car_id) - ROLL_GAP - reach, 0.5, 0.0), -PI / 2.0, 4)  # faces +X
	for c in [a, b]:
		DamageModel.of(c).impact.connect(func(_p, _n, _dv, _tg, _o, _k):
			if a.global_position.distance_to(b.global_position) > 8.0:
				road_impacts += 1)
	cam = Camera3D.new()
	add_child(cam)
	cam.position = Vector3(-7, 2.2, 2.5)
	cam.look_at(Vector3(0, 0.7, 0))


func _add_wall() -> void:
	var wall := StaticBody3D.new()
	wall.add_to_group("track_wall")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1, 1.4, 130)
	cs.shape = box
	wall.add_child(cs)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mesh.mesh = bm
	wall.add_child(mesh)
	wall.position = Vector3(WALL_X + 0.5, 0.7, -25)
	add_child(wall)


func _half_width(id: String) -> float:
	var probe := CarCatalog.instantiate(id, 0)
	var w := 0.9
	for c in probe.get_children():
		if c is CollisionShape3D and c.shape is BoxShape3D:
			w = maxf(w, c.shape.size.x * 0.5)
	probe.free()
	return w


func _half_length(id: String) -> float:
	var probe := CarCatalog.instantiate(id, 0)
	var l := 2.0
	for c in probe.get_children():
		if c is CollisionShape3D and c.shape is BoxShape3D:
			l = maxf(l, c.shape.size.z * 0.5 - c.position.z)
	probe.free()
	return l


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


func _on_scrape_car_impact(_pos: Vector3, _normal: Vector3, _dv: float, tangential: float, _other: Object, kind: String) -> void:
	if t < HEAD_ON_END:
		return
	scrape_kinds[kind] = scrape_kinds.get(kind, 0) + 1
	if kind == DamageModel.KIND_SCRAPE:
		max_slide = maxf(max_slide, tangential)
		if first_scrape_t < 0.0:
			first_scrape_t = t
		else:
			max_scrape_gap = maxf(max_scrape_gap, t - last_scrape_t)
		last_scrape_t = t


func _physics_process(delta: float) -> void:
	t += delta
	if t < 1.0:
		return
	# Drive both head-on cars straight at each other, then hold their speed near 60 km/h.
	for c: RigidBody3D in [a, b]:
		_drive(c, t < 6.0)
	# The scrape car waits for the head-on to finish, then slides along the wall.
	if t < HEAD_ON_END:
		s.brake_input = 1.0
	else:
		_drive(s, t < SCRAPE_END)
		if t < SCRAPE_END:
			s.apply_central_force(Vector3.RIGHT * s.mass * SCRAPE_PUSH)
	# The rollover cars wait for the scrape, then the striker is sent into the struck car's side.
	for c: RigidBody3D in [r, k]:
		c.steering_input = 0.0
		c.throttle_input = 0.0
		c.brake_input = 0.0 if t >= SCRAPE_END else 1.0
	if t >= SCRAPE_END and not _launched:
		_launched = true
		k.linear_velocity = -k.global_basis.z * STRIKE_SPEED
		_struck_prev_v = r.linear_velocity
	if _launched and t < ROLL_END:
		var up_dot := clampf(r.global_basis.y.dot(Vector3.UP), -1.0, 1.0)
		max_roll_deg = maxf(max_roll_deg, rad_to_deg(acos(up_dot)))
		max_struck_dv = maxf(max_struck_dv, (r.linear_velocity - _struck_prev_v).length())
		_struck_prev_v = r.linear_velocity
		min_upright_spring = minf(min_upright_spring, float(r.get("stability_upright_spring")))
	for part in fx.debris:
		if not is_instance_valid(part):
			continue
		var src = part.get_meta(DamageModel.DEBRIS_SOURCE_META, null)
		if src is RigidBody3D:
			max_part_speed = maxf(max_part_speed, (part.linear_velocity - src.linear_velocity).length())


func _drive(c: RigidBody3D, go: bool) -> void:
	var speed := c.linear_velocity.length()
	c.steering_input = 0.0
	c.throttle_input = 1.0 if speed < 16.5 and go else 0.0
	c.brake_input = 0.0


func _process(_delta: float) -> void:
	if _finished:
		return
	if shot != "" and not _shot_before and a.global_position.distance_to(b.global_position) < 9.0:
		_shot_before = true
		_save(shot + "_before.png")
	if t >= HEAD_ON_END and not _head_on_done:
		_head_on_done = true
		_report_head_on()
		cam.position = Vector3(-5.5, 1.8, (a.global_position.z + b.global_position.z) * 0.5 + 3.0)
		cam.look_at((a.global_position + b.global_position) * 0.5 + Vector3.UP * 0.5)
		sparks_at_scrape_start = fx.emitted["sparks"]
		if shot != "":
			_holding_camera = true
			await get_tree().process_frame
			await _save(shot + "_after.png")
			_holding_camera = false
		return
	if not _head_on_done or _holding_camera:
		return
	# Follow the scraping car from ahead and beside it, looking back at the wall contact.
	var contact := s.global_position + Vector3(0.9, 0.3, 0.0)
	cam.position = s.global_position + Vector3(-1.8, 1.6, -5.0)
	cam.look_at(contact)
	if shot != "" and not _scrape_shot and first_scrape_t > 0.0 and t > first_scrape_t + 1.0:
		_scrape_shot = true
		_save(shot + "_scrape.png")
	if t < SCRAPE_END:
		return
	if not _scrape_done:
		_scrape_done = true
		_report_scrape()
	# Watch the struck car from ahead of it, across the line of the strike.
	cam.position = Vector3(ROLL_X - 3.0, 2.5, -10.0) + Vector3(r.global_position.x - ROLL_X, 0.0, 0.0)
	cam.look_at(r.global_position + Vector3.UP * 0.5)
	if shot != "" and not _roll_shot and max_roll_deg >= ROLL_MIN_DEG:
		_roll_shot = true
		_save(shot + "_roll.png")
	if t < ROLL_END:
		return
	_finished = true
	var rd := DamageModel.of(r)
	print("SMOKE_RESULT rollover max_roll_deg=%.0f max_struck_dv_ms=%.1f struck_damage=%.0f dents=%d min_upright_spring=%.2f upright_spring_now=%.2f wrecked=%s" % [
		max_roll_deg, max_struck_dv, rd.damage, rd.impact_points.size(), min_upright_spring,
		r.get("stability_upright_spring"), str(rd.wrecked)])
	var roll_ok := max_roll_deg >= ROLL_MIN_DEG
	if not roll_ok:
		print("SMOKE_FAIL rollover: the struck car tilted only %.0f degrees, under %.0f" % [max_roll_deg, ROLL_MIN_DEG])
	get_tree().quit(0 if _head_on_ok and _scrape_ok and roll_ok else 1)


func _report_scrape() -> void:
	var sparks: int = fx.emitted["sparks"] - sparks_at_scrape_start
	var scrapes: int = scrape_kinds.get(DamageModel.KIND_SCRAPE, 0)
	print("SMOKE_RESULT scrape impacts=%s scrapes=%d sparks=%d max_slide_ms=%.1f longest_gap_s=%.2f damage=%.0f" % [
		str(scrape_kinds), scrapes, sparks, max_slide, max_scrape_gap, DamageModel.of(s).damage])
	_scrape_ok = scrapes >= 1 and sparks >= 1
	if not _scrape_ok:
		print("SMOKE_FAIL scrape produced no scrape impact or no sparks")


func _report_head_on() -> void:
	var da := DamageModel.of(a)
	var db := DamageModel.of(b)
	print("SMOKE_RESULT crash damage_a=%.0f damage_b=%.0f impacts_a=%d impacts_b=%d debris=%d max_part_speed_rel_ms=%.1f road_impacts=%d" % [
		da.damage, db.damage, da.impact_points.size(), db.impact_points.size(), fx.debris.size(), max_part_speed, road_impacts])
	_head_on_ok = da.impact_points.size() > 0 and db.impact_points.size() > 0 and fx.debris.size() >= 1 \
		and max_part_speed <= MAX_PART_SPEED and road_impacts == 0
	if not _head_on_ok:
		print("SMOKE_FAIL crash did not dent, detach a bumper, the road reported impacts, or a part flew faster than %.0f m/s" % MAX_PART_SPEED)


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

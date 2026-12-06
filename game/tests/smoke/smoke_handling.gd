extends Node3D
## Handling smoke run for one roster car on a wide flat test strip.
##
## Each check drives a fresh car with the ScriptedDriver (keys through the same InputShaper as
## the player), with ABS, traction control and stability on:
## 1. straight_full: full throttle with no steering; the heading may change less than 5°.
## 2. step_steer_150: the left key held at 150 km/h. The yaw rate must stay within 10 % of its
##    steady state (the mean of the last second of the hold) from 1.5 s on, and the heading may
##    swing at most 20° past the direction of travel (peak body slip angle).
## 3. brake_100_to_0: full brake from 100 km/h; the stopping distance must be under the era band:
##    50 m before 1975, 42 m for 1975–1999, 37 m from 2000.
## Args after "--": car=<id> check=<script name, default all> telemetry=1 (prints TELEMETRY lines)
## shot=<png> (saves the chase camera view 2 s into the step steer). check=slalom drives the
## slalom script for telemetry only and has no pass/fail check.
## Prints SMOKE_RESULT lines and exits non-zero on failure.

const REST_TIME := 1.0
const MAX_STRAIGHT_HEADING := 5.0
const SETTLE_AFTER := 1.5
const SETTLE_TOLERANCE := 0.10
const MAX_SLIP_ANGLE := 20.0
const CHECKS := ["straight_full", "step_steer_150", "brake_100_to_0"]
## Seconds into the held step steer at which shot= saves the chase camera view.
const SHOT_AFTER := 2.0

var data: CarData
var car: Vehicle
var driver: ScriptedDriver
var telemetry: Telemetry
var cam: CameraRig
var queue: Array = []
var print_telemetry := false
var shot := ""
var ok := true
var resting := 0.0
var samples: Array[Dictionary] = []
var start_heading := 0.0
var brake_start := Vector3.ZERO


func _ready() -> void:
	var id := RaceUtil.cmdline_arg("car", "c64_coupe")
	var only := RaceUtil.cmdline_arg("check", "all")
	print_telemetry = RaceUtil.cmdline_arg("telemetry", "0") == "1"
	shot = RaceUtil.cmdline_arg("shot", "")
	data = CarRoster.data(id)
	queue = CHECKS.duplicate() if only == "all" else [only]
	_build_world()
	cam = CameraRig.new()
	add_child(cam)
	cam.make_current()
	_start_next()


func _build_world() -> void:
	var ground := StaticBody3D.new()
	ground.add_to_group("Road")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1200, 1, 6000)
	shape.shape = box
	shape.position = Vector3(0, -0.5, -2900)
	ground.add_child(shape)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1200, 6000)
	mesh.mesh = plane
	mesh.position = Vector3(0, 0, -2900)
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.22, 0.22, 0.23)
	mesh.material_override = asphalt
	ground.add_child(mesh)
	add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -150, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(env)


func _start_next() -> void:
	if car:
		car.queue_free()
		car = null
	if queue.is_empty():
		print("SMOKE_RESULT handling car=%s %s" % [data.id, "pass" if ok else "fail"])
		get_tree().quit(0 if ok else 1)
		return
	car = CarRoster.instantiate(data.id)
	car.position = Vector3(0, 0.3, 0)
	add_child(car)
	Settings.apply_assists(car, true, true, true)
	cam.follow(car)
	resting = 0.0
	samples.clear()
	brake_start = Vector3.INF


func _physics_process(delta: float) -> void:
	if car == null:
		return
	if driver == null:
		resting += delta
		if resting >= REST_TIME:
			_attach_driver(queue[0])
		return
	var s := Telemetry.sample(car)
	s["phase"] = driver.phase
	s["t"] = driver.phase_time
	s["heading"] = Telemetry.heading_deg(car)
	s["body_slip"] = _body_slip_deg()
	s["front_locked"] = absf(car.front_left_wheel.spin) < 5.0 and absf(car.front_right_wheel.spin) < 5.0
	samples.append(s)
	if shot != "" and driver.script_name == "step_steer_150" and driver.phase == "steer" \
			and driver.phase_time >= SHOT_AFTER and driver.phase_time < SHOT_AFTER + delta:
		RaceUtil.save_screenshot(get_viewport(), shot)
		print("SMOKE_RESULT handling shot=%s" % shot)
	if driver.phase == "brake" and brake_start == Vector3.INF:
		brake_start = car.global_position
	if driver.done():
		_check(driver.script_name)
		driver.queue_free()
		telemetry.queue_free()
		driver = null
		queue.pop_front()
		_start_next()


func _attach_driver(script_name: String) -> void:
	driver = ScriptedDriver.new()
	driver.script_name = script_name
	car.add_child(driver)
	telemetry = Telemetry.new()
	telemetry.print_lines = print_telemetry
	car.add_child(telemetry)
	start_heading = Telemetry.heading_deg(car)


## Angle between the car's nose and its direction of travel, in degrees.
func _body_slip_deg() -> float:
	var v := car.linear_velocity
	v.y = 0.0
	if v.length() < 3.0:
		return 0.0
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	return rad_to_deg(fwd.normalized().angle_to(v.normalized()))


func _check(name: String) -> void:
	match name:
		"straight_full":
			var worst := 0.0
			for s in samples:
				worst = maxf(worst, absf(angle_difference(deg_to_rad(start_heading), deg_to_rad(s["heading"]))))
			worst = rad_to_deg(worst)
			var top := 0.0
			for s in samples:
				top = maxf(top, s["speed"])
			_report(name, worst < MAX_STRAIGHT_HEADING, "heading_change_deg=%.2f top_kmh=%.1f" % [worst, top])
		"step_steer_150":
			var steer := samples.filter(func(s): return s["phase"] == "steer")
			var tail := steer.filter(func(s): return s["t"] >= ScriptedDriver.STEP_HOLD - 1.0)
			var steady := 0.0
			for s in tail:
				steady += s["yaw_rate"]
			steady /= maxf(tail.size(), 1)
			var worst_dev := 0.0
			for s in steer:
				if s["t"] >= SETTLE_AFTER:
					worst_dev = maxf(worst_dev, absf(s["yaw_rate"] - steady) / maxf(absf(steady), 0.001))
			var peak_slip := 0.0
			for s in samples:
				if s["phase"] != "accelerate":
					peak_slip = maxf(peak_slip, s["body_slip"])
			var end_speed: float = steer.back()["speed"] if not steer.is_empty() else 0.0
			var passed := worst_dev <= SETTLE_TOLERANCE and peak_slip < MAX_SLIP_ANGLE and absf(steady) > 1.0
			_report(name, passed, "steady_yaw_dps=%.1f settle_dev=%.0f%% peak_body_slip_deg=%.1f end_kmh=%.1f" % [
					steady, worst_dev * 100.0, peak_slip, end_speed])
		"brake_100_to_0":
			var dist := Vector2(car.global_position.x - brake_start.x, car.global_position.z - brake_start.z).length()
			var band := brake_band(data.era_year)
			var abs_ticks := 0
			var locked_ticks := 0
			var n := 0
			for s in samples:
				if s["phase"] == "brake" and s["speed"] > 10.0:
					n += 1
					abs_ticks += int(s["abs"])
					locked_ticks += int(s["front_locked"])
			_report(name, dist < band, "distance_m=%.1f band_m=%.0f abs_share=%.0f%% front_locked_share=%.0f%%" % [
					dist, band, 100.0 * abs_ticks / maxf(n, 1), 100.0 * locked_ticks / maxf(n, 1)])


## Longest allowed 100-0 km/h stop for a car of this year.
static func brake_band(year: int) -> float:
	if year < 1975:
		return 50.0
	if year < 2000:
		return 42.0
	return 37.0


func _report(name: String, passed: bool, details: String) -> void:
	print("SMOKE_RESULT handling car=%s check=%s %s %s" % [data.id, name, details, "pass" if passed else "fail"])
	if not passed:
		ok = false

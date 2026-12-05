extends Node3D
## Smoke run for one venue: loads the track, puts six demo cars on the grid,
## checks after 3 s that they stay put on the road, and saves a screenshot.
## Args after "--": track=<id> shot=<png> seconds=N
## Prints SMOKE_RESULT and exits non-zero on failure.

const CAR_SCENE := preload("res://addons/gevp/scenes/arcade_car.tscn")
const SETTLE_TIME := 3.0
## Frames in the first second (shader compiles, physics settling) are left out of the FPS average.
const FPS_WARMUP := 1.0
const MAX_LOAD_MS := 5000.0
## Grid slots sit a few cm above the road; the demo car's origin needs this much more.
const RIDE_HEIGHT := 0.5

var track: TrackBuilder
var cars: Array[RigidBody3D] = []
var starts: Array[Vector3] = []
var elapsed := 0.0
var frames := 0
var fps_time := 0.0
var duration := 6.0
var shot := ""
var track_id := ""
var load_ms := 0.0
var checked := false
var ok := true
var max_move := 0.0
var min_clearance := INF


func arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return default


func _ready() -> void:
	track_id = arg("track", "alpine_pass")
	duration = maxf(float(arg("seconds", "6")), SETTLE_TIME + 0.5)
	shot = arg("shot", "")
	var t0 := Time.get_ticks_usec()
	var scene: PackedScene = load("res://tracks/%s/track.tscn" % track_id)
	track = scene.instantiate()
	add_child(track)
	load_ms = (Time.get_ticks_usec() - t0) / 1000.0
	for slot in track.get_grid_transforms():
		var car: RigidBody3D = CAR_SCENE.instantiate()
		car.transform = slot.translated_local(Vector3.UP * RIDE_HEIGHT)
		car.contact_monitor = true
		car.max_contacts_reported = 4
		add_child(car)
		cars.append(car)
		starts.append(car.transform.origin)
	# Chase height behind the grid; the arena loops tightly, so look from higher up.
	var back := 75.0 if track.is_arena else 62.0
	var lift := 16.0 if track.is_arena else 5.5
	var aim := -22.0 if track.is_arena else 30.0
	var behind := track.sample_transform(track.get_start_offset() - back)
	var ahead := track.sample_transform(track.get_start_offset() + aim)
	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.far = 9000.0
	add_child(cam)
	cam.global_position = behind.origin + behind.basis.y * lift + behind.basis.x * 3.0
	cam.look_at(ahead.origin + Vector3.UP * 2.0)


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed > FPS_WARMUP:
		frames += 1
		fps_time += delta
	if not checked and elapsed >= SETTLE_TIME:
		checked = true
		_check_cars()
	if elapsed < duration:
		return
	set_process(false)
	var fps := frames / maxf(fps_time, 0.001)
	print("SMOKE_RESULT track=%s load_ms=%.0f avg_fps=%.1f cars=%d max_move_m=%.2f min_clearance_m=%.2f length_m=%.0f checkpoints=%d res=%s renderer=%s" % [
		track_id, load_ms, fps, cars.size(), max_move, min_clearance, track.length,
		track.get_checkpoints().size(), get_viewport().get_visible_rect().size,
		RenderingServer.get_current_rendering_method()])
	if load_ms > MAX_LOAD_MS:
		print("SMOKE_FAIL track took %.0f ms to load" % load_ms)
		ok = false
	if shot != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
	get_tree().quit(0 if ok else 1)


## Every car must still be within 1 m of its slot and above the road surface.
func _check_cars() -> void:
	if cars.size() != 6:
		print("SMOKE_FAIL expected 6 grid slots, got %d" % cars.size())
		ok = false
	for i in cars.size():
		var p := cars[i].global_position
		var moved := p.distance_to(starts[i])
		max_move = maxf(max_move, moved)
		var road := track.sample_transform(track.closest_offset(p, -1.0))
		var clearance := (p - road.origin).dot(road.basis.y)
		min_clearance = minf(min_clearance, clearance)
		if moved > 1.0:
			print("SMOKE_FAIL car %d moved %.2f m on the grid" % [i, moved])
			ok = false
		if clearance < -0.3:
			print("SMOKE_FAIL car %d is %.2f m below the road" % [i, -clearance])
			ok = false

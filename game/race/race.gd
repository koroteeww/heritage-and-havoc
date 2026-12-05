extends Node3D
## Race scene: loads the chosen track and cars from GameSession, wires up
## the race manager, AI, resets, camera, HUD and pause menu.
## Smoke args (after "--"): autopilot=1 seconds=N shot=path.png track=<id> car=<id> laps=N

const AI_NAMES := ["Lena Vogt", "Marco Bellini", "Henri Dubois", "Kaito Mori", "Sofia Lind",
	"Pieter Smit", "Ana Costa", "Jonas Brandt"]

var track: Node
var rm: RaceManager
var derby: Node  ## derby manager when in derby mode
var hud: Node
var camera: CameraRig
var player: RigidBody3D
var cars: Array = []
var autopilot := false
var smoke_seconds := 0.0
var smoke_shot := ""
var _elapsed := 0.0
var _frames := 0
var _results_shown := false


func arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return default


func _ready() -> void:
	autopilot = arg("autopilot", "0") == "1"
	smoke_seconds = float(arg("seconds", "0"))
	smoke_shot = arg("shot", "")
	if arg("track", "") != "":
		GameSession.start(GameSession.mode, GameSession.car_id, arg("track", ""))
	if arg("derby", "0") == "1":
		GameSession.start(GameSession.Mode.DERBY, GameSession.car_id)
	if arg("car", "") != "":
		GameSession.car_id = arg("car", "")
	if arg("laps", "") != "":
		GameSession.laps = int(arg("laps", "3"))
	_load_track()
	_spawn_cars()
	_setup_camera_and_ui()
	MusicPlayer.play_context("derby" if GameSession.is_derby() else "race")


func _load_track() -> void:
	var path := "res://tracks/%s/track.tscn" % GameSession.track_id
	if not ResourceLoader.exists(path):
		push_error("Track scene missing: %s" % path)
		path = "res://tracks/%s/track.tscn" % GameSession.DEFAULT_TRACK
	var scene: Node = load(path).instantiate()
	add_child(scene)
	track = _find_builder(scene)


func _find_builder(node: Node) -> Node:
	if node.get("curve") != null and node.has_method("closest_offset"):
		return node
	for c in node.get_children():
		var found := _find_builder(c)
		if found:
			return found
	return null


func _spawn_cars() -> void:
	rm = RaceManager.new()
	rm.name = "RaceManager"
	rm.track = track
	rm.laps = GameSession.laps
	add_child(rm)
	var grid: Array = track.get_grid_transforms()
	var count: int = mini(1 + GameSession.opponents, grid.size())
	var ai_ids := CarCatalog.opponent_ids(GameSession.car_id, count - 1)
	var player_speed := CarCatalog.top_speed(GameSession.car_id)
	for i in count:
		var is_player := i == count - 1  # player starts at the back of the grid
		var car_id: String = GameSession.car_id if is_player else ai_ids[i]
		var car: RigidBody3D = CarCatalog.instantiate(car_id, 0 if is_player else (i % 3) + 1)
		var g: Transform3D = grid[i]
		var off: float = track.closest_offset(g.origin, -1.0)
		var xf := RaceUtil.car_transform_at(track.curve, track.length, off, 0.0)
		xf.origin = g.origin + Vector3.UP * 0.5  # grid slots sit at road level; lift to ride height
		car.transform = xf
		car.name = "Player" if is_player else "AI%d" % i
		add_child(car)
		RaceUtil.set_car_layers(car)
		car.contact_monitor = true
		car.max_contacts_reported = maxi(car.max_contacts_reported, 8)
		var display: String = "You" if is_player else AI_NAMES[i % AI_NAMES.size()]
		var entry := rm.add_car(car, display, is_player, car_id)
		car.set_meta("damage_immune_until", 1 << 50)
		var dm := DamageModel.new()
		dm.name = "DamageModel"
		dm.damage_scale = 1.8 if GameSession.is_derby() else 1.0
		car.add_child(dm)
		dm.wrecked_changed.connect(func(w): if w: rm.mark_dnf(car))
		var reset := ResetMonitor.new()
		reset.is_player = is_player and not autopilot
		reset.track = track
		reset.offset_source = func(): return entry["offset"]
		car.add_child(reset)
		if is_player and not autopilot:
			var pc := PlayerController.new()
			pc.name = "PlayerController"
			car.add_child(pc)
		else:
			var ai := AIDriver.new()
			ai.name = "AIDriver"
			ai.track = track
			# Faster drivers start nearer the front so the field spreads out.
			ai.skill = 1.0 if is_player else lerpf(0.97, 0.84, float(i) / maxf(count - 2, 1))
			# Pace follows the player's car: on straights no AI goes faster than it can.
			ai.speed_cap_ms = player_speed / 3.6
			ai.mode = AIDriver.Mode.DERBY if GameSession.is_derby() else AIDriver.Mode.RACE
			ai.derby_direction = 1.0 if i % 2 == 0 else -1.0
			car.add_child(ai)
		if is_player:
			player = car
		cars.append(car)
	for car in cars:
		var ai: Node = car.get_node_or_null("AIDriver")
		if ai:
			ai.derby_targets = cars
			ai.race_cars = cars
			ai.player_car = player
	rm.race_started.connect(_on_race_started)
	rm.results_ready.connect(_on_results)
	if GameSession.is_derby() and ResourceLoader.exists("res://race/derby_manager.gd"):
		derby = load("res://race/derby_manager.gd").new()
		derby.name = "DerbyManager"
		add_child(derby)
		derby.setup(rm, cars, player)


func _setup_camera_and_ui() -> void:
	camera = CameraRig.new()
	add_child(camera)
	camera.follow(player)
	camera.make_current()
	hud = preload("res://race/hud.gd").new()
	hud.name = "HUD"
	add_child(hud)
	hud.bind(rm, player, derby)
	var pause := preload("res://ui/pause_menu.gd").new()
	pause.name = "PauseMenu"
	add_child(pause)


func _on_race_started() -> void:
	for car in cars:
		var pc: Node = car.get_node_or_null("PlayerController")
		if pc:
			pc.enabled = true
		var ai: Node = car.get_node_or_null("AIDriver")
		if ai:
			ai.enabled = true
		for c in car.get_children():
			if c is ResetMonitor:
				c.active = true
		car.set_meta("damage_immune_until", Time.get_ticks_msec() + 2000)


func _on_results(results: Array) -> void:
	if derby and derby.has_method("decorate_results"):
		results = derby.decorate_results(results)
	GameSession.last_results = results
	if smoke_seconds > 0.0:
		_print_results(results)
		return
	_results_shown = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/results.tscn")


func _print_results(results: Array) -> void:
	for r in results:
		print("RESULT place=%d name=%s car=%s time=%.2f best=%.2f dnf=%s finished=%s" % [
			r["place"], r["name"], r["car_id"], r["time"], r["best_lap"], r["dnf"], r["finished"]])


var _shot_times: Array = []


func _process(delta: float) -> void:
	if smoke_seconds <= 0.0:
		return
	_elapsed += delta
	_frames += 1
	if _shot_times.is_empty() and arg("shots", "") != "":
		for t in arg("shots", "").split(","):
			_shot_times.append(float(t))
	if not _shot_times.is_empty() and _shot_times[0] >= 0.0 and _elapsed >= _shot_times[0]:
		var at: float = _shot_times.pop_front()
		if _shot_times.is_empty():
			_shot_times.append(-1.0)
		_save_shot(smoke_shot.get_basename() + "_t%d.png" % int(at))
	if _elapsed >= smoke_seconds or rm.state == RaceManager.State.DONE:
		set_process(false)
		_smoke_report()


func _smoke_report() -> void:
	var stuck := 0
	for e in rm.entries:
		if not e["tracker"].started:
			stuck += 1
	for e in rm.standings():
		var t: LapTracker = e["tracker"]
		var dm := DamageModel.of(e["car"])
		print("SMOKE_CAR name=%s car=%s laps=%d best_lap=%.2f finished=%s dnf=%s damage=%.0f points=%d" % [
			e["name"], e["car_id"], t.completed_laps, t.best_lap if t.best_lap < INF else -1.0, t.is_finished, e["dnf"],
			dm.damage if dm else 0.0, derby.points.get(e["car"], 0) if derby else 0])
	var ref := 0.0
	for e in rm.entries:
		if e["is_player"] and e["tracker"].best_lap < INF:
			ref = e["tracker"].best_lap
	if ref > 0.0:
		for e in rm.entries:
			if not e["is_player"] and e["tracker"].best_lap < INF:
				print("SMOKE_PACE name=%s car=%s pace=%.0f%%" % [e["name"], e["car_id"], ref / e["tracker"].best_lap * 100.0])
	print("SMOKE_RESULT track=%s seconds=%.1f avg_fps=%.1f state=%d never_started=%d" % [
		GameSession.track_id, _elapsed, _frames / _elapsed, rm.state, stuck])
	if smoke_shot != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(smoke_shot)
	get_tree().quit(0)


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

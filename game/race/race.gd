extends Node3D
## Race scene: loads the chosen track and cars from GameSession, wires up
## the race manager, AI, resets, camera, HUD and pause menu.
## Smoke args (after "--"): autopilot=1 track=<id> car=<id> laps=N derby=1, plus the
## SmokeHarness arguments (seconds=N shot=path.png novsync=1 preset=N min_fps=N ...).

var track: Node
var rm: RaceManager
var derby: DerbyManager
var hud: Node
var camera: CameraRig
var crash_cam: CrashCam
var player: RigidBody3D
var cars: Array = []
var smoke: SmokeHarness
var _to_enable: Array = []  ## controllers and reset monitors switched on at GO


func _ready() -> void:
	if SmokeHarness.requested():
		smoke = SmokeHarness.new()
		smoke.name = "SmokeHarness"
		add_child(smoke)
		smoke.configure()
	if RaceUtil.cmdline_arg("track", "") != "":
		GameSession.start(GameSession.mode, GameSession.car_id, RaceUtil.cmdline_arg("track", ""))
	if RaceUtil.cmdline_arg("derby", "0") == "1":
		GameSession.start(GameSession.Mode.DERBY, GameSession.car_id)
	if RaceUtil.cmdline_arg("car", "") != "":
		GameSession.car_id = RaceUtil.cmdline_arg("car", "")
	if RaceUtil.cmdline_arg("laps", "") != "":
		GameSession.laps = int(RaceUtil.cmdline_arg("laps", "3"))
	_load_track()
	add_child(CrashFx.new())  # before the cars, so it hears every car's impacts
	_spawn_cars()
	_setup_camera_and_ui()
	if smoke:
		smoke.watch(rm, derby)
		smoke.watch_crash_cam(crash_cam, player)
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
	rm.derby = GameSession.is_derby()
	add_child(rm)
	var grid: Array = track.get_grid_transforms()
	var count: int = mini(1 + GameSession.opponents, grid.size())
	var spawner := RaceSpawner.new()
	spawner.root = self
	spawner.track = track
	spawner.rm = rm
	spawner.autopilot = RaceUtil.cmdline_arg("autopilot", "0") == "1"
	spawner.derby = GameSession.is_derby()
	spawner.spawn(GameSession.car_id, CarCatalog.opponent_ids(GameSession.car_id, count - 1), grid)
	cars = spawner.cars
	player = spawner.player
	_to_enable = spawner.to_enable
	rm.race_started.connect(_on_race_started)
	rm.results_ready.connect(_on_results)
	if GameSession.is_derby():
		derby = DerbyManager.new()
		derby.name = "DerbyManager"
		add_child(derby)
		derby.setup(rm, cars, player)


func _setup_camera_and_ui() -> void:
	camera = CameraRig.new()
	add_child(camera)
	camera.follow(player)
	camera.make_current()
	crash_cam = CrashCam.new()
	crash_cam.name = "CrashCam"
	add_child(crash_cam)
	crash_cam.watch(cars, player, camera)
	hud = preload("res://race/hud.gd").new()
	hud.name = "HUD"
	add_child(hud)
	hud.bind(rm, player, derby)
	var pause := preload("res://ui/pause_menu.gd").new()
	pause.name = "PauseMenu"
	add_child(pause)


func _on_race_started() -> void:
	for n in _to_enable:
		if n is ResetMonitor:
			n.active = true
		else:
			n.enabled = true
	for car in cars:
		DamageModel.grant_immunity(car)


func _on_results(results: Array) -> void:
	if derby:
		results = derby.decorate_results(results)
	GameSession.last_results = results
	if smoke:
		smoke.print_results(results)
		return
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/results.tscn")

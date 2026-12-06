class_name SmokeHarness
extends Node
## Windowed smoke runs of the race scene: reads the smoke arguments given after
## "--", prints per-car results, pace and frame rate, saves screenshots, and quits
## with a non-zero code when a frame-rate gate fails.
##
## Arguments: seconds=N (turns smoke mode on), shot=path.png, shots=5,30,
## novsync=1, preset=1..5, min_fps=N, min_low=N (1%-low gate, default 35 when
## min_fps is given), slowmo=N (N seconds after the green light, force a heavy hit on
## the player's car to start the crash camera; prints SMOKE_SLOWMO start/end and, with
## shot=, saves <shot>_slowmo.png one real second into the slow motion).

var seconds := 0.0
var shot := ""
var min_fps := 0.0
var min_low := 0.0
var rm: RaceManager
var derby: DerbyManager
var _shot_times: Array = []
var _elapsed := 0.0
var _frame_times := PackedFloat32Array()
var _racing := false
var crash_cam: CrashCam
var player: Node3D
var slowmo_at := 0.0  ## race seconds; 0 = off
var _race_time := 0.0


## True when the command line asks for a smoke run.
static func requested() -> bool:
	return float(RaceUtil.cmdline_arg("seconds", "0")) > 0.0


static func avg_fps(frame_times: PackedFloat32Array) -> float:
	var total := 0.0
	for t in frame_times:
		total += t
	return frame_times.size() / total if total > 0.0 else 0.0


## Frame rate over the slowest 1% of frames (at least one frame).
static func low1_fps(frame_times: PackedFloat32Array) -> float:
	if frame_times.is_empty():
		return 0.0
	var sorted := frame_times.duplicate()
	sorted.sort()
	var n := maxi(1, int(sorted.size() / 100.0))
	var slow := PackedFloat32Array()
	for i in n:
		slow.append(sorted[sorted.size() - 1 - i])
	return avg_fps(slow)


static func fps_gate_passes(avg: float, low: float, need_avg: float, need_low: float) -> bool:
	return avg >= need_avg and low >= need_low


## Reads the arguments and applies the ones that must take effect before the
## track is built (quality preset, vsync).
func configure() -> void:
	seconds = float(RaceUtil.cmdline_arg("seconds", "0"))
	shot = RaceUtil.cmdline_arg("shot", "")
	for t in RaceUtil.cmdline_arg("shots", "").split(",", false):
		_shot_times.append(float(t))
	min_fps = float(RaceUtil.cmdline_arg("min_fps", "0"))
	min_low = float(RaceUtil.cmdline_arg("min_low", "35" if min_fps > 0.0 else "0"))
	slowmo_at = float(RaceUtil.cmdline_arg("slowmo", "0"))
	if RaceUtil.cmdline_arg("novsync", "0") == "1":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var preset := int(RaceUtil.cmdline_arg("preset", "0"))
	if preset > 0:
		Settings.preset = clampi(preset, 1, 5)  # this run only; not saved
		Settings.apply_to_viewport(get_viewport())


## Starts watching a race: frame times count from the green light.
func watch(race_manager: RaceManager, derby_manager: DerbyManager) -> void:
	rm = race_manager
	derby = derby_manager
	rm.race_started.connect(func(): _racing = true)


## Reports the crash camera's slow motion, and forces it with the slowmo argument.
func watch_crash_cam(cam: CrashCam, player_car: Node3D) -> void:
	crash_cam = cam
	player = player_car
	cam.started.connect(_on_slowmo_started)
	cam.finished.connect(func(): print("SMOKE_SLOWMO end time_scale=%.2f" % Engine.time_scale))


func _on_slowmo_started() -> void:
	print("SMOKE_SLOWMO start")
	if shot == "":
		return
	await get_tree().create_timer(1.0, true, false, true).timeout  # real time
	print("SMOKE_SLOWMO mid time_scale=%.2f" % Engine.time_scale)
	RaceUtil.save_screenshot(get_viewport(), shot.get_basename() + "_slowmo.png")


## A heavy contact on the player's car's front, through the damage model's own path.
func _force_heavy_hit() -> void:
	var dm := DamageModel.of(player)
	if dm == null:
		return
	var fwd := -player.global_basis.z
	fwd.y = 0.0
	var normal := -fwd.normalized()  # pointing at the car, from a wall ahead
	dm.handle_contact(player.global_position + fwd.normalized() * 2.0, normal, DamageModel.HEAVY_DV + 3.0, 0.0, null)


func print_results(results: Array) -> void:
	for r in results:
		print("RESULT place=%d name=%s car=%s time=%.2f best=%.2f dnf=%s finished=%s" % [
			r["place"], r["name"], r["car_id"], r["time"], r["best_lap"], r["dnf"], r["finished"]])


func _process(delta: float) -> void:
	if rm == null:
		return
	_elapsed += delta
	if _racing:
		# Frame time on the wall clock, so slow motion does not look like a faster frame rate.
		_frame_times.append(delta / maxf(Engine.time_scale, 0.01))
		_race_time += delta
		if slowmo_at > 0.0 and _race_time >= slowmo_at and player:
			slowmo_at = 0.0
			_force_heavy_hit()
	if not _shot_times.is_empty() and _elapsed >= _shot_times[0]:
		var at: float = _shot_times.pop_front()
		RaceUtil.save_screenshot(get_viewport(), shot.get_basename() + "_t%d.png" % int(at))
	if _elapsed >= seconds or rm.state == RaceManager.State.DONE:
		set_process(false)
		_report()


func _report() -> void:
	var never_started := 0
	for e in rm.entries:
		if not e["tracker"].started:
			never_started += 1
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
	var avg := avg_fps(_frame_times)
	var low := low1_fps(_frame_times)
	print("SMOKE_RESULT track=%s seconds=%.1f avg_fps=%.1f low1_fps=%.1f preset=%d res=%s state=%d never_started=%d" % [
		GameSession.track_id, _elapsed, avg, low, Settings.preset, get_viewport().get_visible_rect().size,
		rm.state, never_started])
	var code := 0
	if not fps_gate_passes(avg, low, min_fps, min_low):
		print("SMOKE_FAIL fps avg=%.1f (need %.1f) low1=%.1f (need %.1f)" % [avg, min_fps, low, min_low])
		code = 1
	if shot != "":
		await RaceUtil.save_screenshot(get_viewport(), shot)
	get_tree().quit(code)

extends Node
## Opens each menu screen in turn and saves a screenshot of it.
## Args after "--": out=<folder>. Fails if a screen has no focused control.

const SCREENS := ["res://ui/main_menu.tscn", "res://ui/car_select.tscn", "res://ui/track_select.tscn",
	"res://ui/settings.tscn", "res://ui/results.tscn"]

var out := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	GameSession.last_results = [
		{"name": "Lena Vogt", "car_id": "c19_coupe", "is_player": false, "place": 1, "time": 181.4, "best_lap": 59.2, "dnf": false, "finished": true, "points": 0},
		{"name": "You", "car_id": "c64_coupe", "is_player": true, "place": 2, "time": 183.0, "best_lap": 60.1, "dnf": false, "finished": true, "points": 0},
		{"name": "Marco Bellini", "car_id": "c85_transaxle", "is_player": false, "place": 3, "time": -1.0, "best_lap": 61.7, "dnf": true, "finished": false, "points": 0},
	]
	var ok := true
	for path in SCREENS:
		var scene: Node = load(path).instantiate()
		add_child(scene)
		for i in 30:
			await get_tree().process_frame
		var focus := get_viewport().gui_get_focus_owner()
		print("SCREEN %s focus=%s" % [path.get_file(), focus.name if focus else "NONE"])
		if focus == null:
			ok = false
		if out != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join(path.get_file().get_basename() + ".png"))
		scene.queue_free()
		await get_tree().process_frame
	print("SMOKE_RESULT screens=%d all_focused=%s" % [SCREENS.size(), ok])
	get_tree().quit(0 if ok else 1)

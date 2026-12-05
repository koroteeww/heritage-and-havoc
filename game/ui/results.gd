extends Control
## Results after a race or derby, from GameSession.last_results.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIStyle.background(self)
	MusicPlayer.play_context("menu")
	var panel := UIStyle.panel()
	panel.position = Vector2(360, 110)
	panel.custom_minimum_size = Vector2(1200, 760)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var derby := GameSession.is_derby()
	v.add_child(UIStyle.title("DERBY RESULTS" if derby else "RACE RESULTS", 56))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	var headers := ["Pos", "Driver", "Car", "Points" if derby else "Time", "Survived" if derby else "Best lap"]
	for h in headers:
		grid.add_child(UIStyle.label(h, 24, UIStyle.DIM))
	for r in GameSession.last_results:
		var color := UIStyle.ACCENT if r["is_player"] else UIStyle.TEXT
		grid.add_child(UIStyle.label(str(r["place"]), 28, color))
		grid.add_child(UIStyle.label(r["name"], 28, color))
		grid.add_child(UIStyle.label(CarCatalog.display_name(r["car_id"]), 24, color))
		if derby:
			grid.add_child(UIStyle.label(str(r.get("points", 0)), 28, color))
			grid.add_child(UIStyle.label("wrecked" if r["dnf"] else "yes", 24, color))
		else:
			grid.add_child(UIStyle.label("DNF" if r["dnf"] else (_fmt(r["time"]) if r["finished"] else "running"), 28, color))
			grid.add_child(UIStyle.label(_fmt(r["best_lap"]), 24, color))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	v.add_child(row)
	var again := UIStyle.button("Race again", func(): get_tree().change_scene_to_file("res://race/race.tscn"))
	row.add_child(again)
	row.add_child(UIStyle.button("Menu", func(): get_tree().change_scene_to_file("res://ui/main_menu.tscn")))
	again.grab_focus()


static func _fmt(t: float) -> String:
	if t < 0.0:
		return "--"
	return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]

extends Control
## Title screen: Race, Crash Derby, Settings, Quit.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UIStyle.background(self)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.add_theme_constant_override("separation", 16)
	box.position = Vector2(-300, -330)
	box.custom_minimum_size = Vector2(600, 0)
	add_child(box)
	box.add_child(UIStyle.title("HERITAGE & HAVOC", 84))
	box.add_child(UIStyle.label("Classic sports cars. Scenic roads. Twisted metal.", 26, UIStyle.DIM))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	box.add_child(spacer)
	var race := UIStyle.button("Race", func(): _go(GameSession.Mode.RACE))
	box.add_child(race)
	box.add_child(UIStyle.button("Crash Derby", func(): _go(GameSession.Mode.DERBY)))
	box.add_child(UIStyle.button("Settings", func(): get_tree().change_scene_to_file("res://ui/settings.tscn")))
	box.add_child(UIStyle.button("Quit", func(): get_tree().quit()))
	var hint := UIStyle.hint(UIStyle.controls_hint())
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(30, -50)
	add_child(hint)
	race.grab_focus()
	MusicPlayer.play_context("menu")


func _go(mode: GameSession.Mode) -> void:
	GameSession.mode = mode
	get_tree().change_scene_to_file("res://ui/car_select.tscn")

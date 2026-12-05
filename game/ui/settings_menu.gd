extends Control
## Settings: quality preset and volumes.

var preset_label: Label
var restart_label: Label
var music_slider: HSlider
var sfx_slider: HSlider


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIStyle.background(self)
	var panel := UIStyle.panel()
	panel.position = Vector2(560, 160)
	panel.custom_minimum_size = Vector2(800, 640)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)
	v.add_child(UIStyle.title("SETTINGS", 56))
	v.add_child(UIStyle.label("Graphics quality", 28))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var first: Button
	for level in range(1, 6):
		var b := UIStyle.button(str(level), _set_preset.bind(level), 110)
		row.add_child(b)
		if level == Settings.preset:
			first = b
	preset_label = UIStyle.label("", 24, UIStyle.DIM)
	v.add_child(preset_label)
	restart_label = UIStyle.label("", 22, UIStyle.ACCENT)
	v.add_child(restart_label)
	v.add_child(UIStyle.label("Music volume", 28))
	music_slider = _slider(Settings.music_volume)
	v.add_child(music_slider)
	v.add_child(UIStyle.label("Effects volume", 28))
	sfx_slider = _slider(Settings.sfx_volume)
	v.add_child(sfx_slider)
	for s in [music_slider, sfx_slider]:
		s.value_changed.connect(_on_volume_changed)
		s.drag_ended.connect(func(_changed): Settings.save_settings())
	v.add_child(UIStyle.button("Back", _back, 740))
	_refresh()
	if first:
		first.grab_focus()


func _slider(value: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(700, 30)
	return s


func _on_volume_changed(_value: float) -> void:
	Settings.set_volumes(music_slider.value, sfx_slider.value, false)


func _set_preset(level: int) -> void:
	Settings.set_preset(level)
	_refresh()


func _refresh() -> void:
	var v := Settings.current()
	preset_label.text = "%d  %s" % [Settings.preset, v["name"]]
	restart_label.text = "Restart the game to switch renderer." if Settings.needs_restart() else ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()


func _back() -> void:
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func _exit_tree() -> void:
	# Keyboard and gamepad slider changes save nothing while live; keep them on leaving.
	Settings.save_settings()

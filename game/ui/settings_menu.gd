extends Control
## Settings: quality preset, volumes, driving assists and the crash camera.
## Opened as its own scene from the main menu; from the pause menu it is laid over the race
## with `overlay` set, and Back closes it instead of going to the main menu.

signal closed

## True when shown over a paused race.
var overlay := false
var preset_label: Label
var restart_label: Label
var music_slider: HSlider
var sfx_slider: HSlider
var assist_buttons := {}
var crash_cam_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if overlay:
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, 0.6)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(dim)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		UIStyle.background(self)
	var panel := UIStyle.panel()
	panel.position = Vector2(560, 90)
	panel.custom_minimum_size = Vector2(800, 640)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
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
	v.add_child(UIStyle.label("Driving", 28))
	var assists := HBoxContainer.new()
	assists.add_theme_constant_override("separation", 12)
	v.add_child(assists)
	for key in ["abs", "tcs", "stability"]:
		var b := UIStyle.button("", _toggle_assist.bind(key), 238)
		assists.add_child(b)
		assist_buttons[key] = b
	crash_cam_button = UIStyle.button("", _toggle_crash_camera, 360)
	var cam_row := HBoxContainer.new()
	v.add_child(cam_row)
	cam_row.add_child(crash_cam_button)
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


func _toggle_assist(key: String) -> void:
	var abs_on := Settings.abs_enabled
	var tcs_on := Settings.traction_control
	var stab_on := Settings.stability_assist
	match key:
		"abs":
			abs_on = not abs_on
		"tcs":
			tcs_on = not tcs_on
		"stability":
			stab_on = not stab_on
	Settings.set_assists(abs_on, tcs_on, stab_on)
	_refresh()


func _toggle_crash_camera() -> void:
	Settings.set_crash_camera(not Settings.crash_camera)
	_refresh()


func _refresh() -> void:
	var v := Settings.current()
	preset_label.text = "%d  %s" % [Settings.preset, v["name"]]
	restart_label.text = "Restart the game to switch renderer." if Settings.needs_restart() else ""
	assist_buttons["abs"].text = "ABS  %s" % _on_off(Settings.abs_enabled)
	assist_buttons["tcs"].text = "Traction  %s" % _on_off(Settings.traction_control)
	assist_buttons["stability"].text = "Stability  %s" % _on_off(Settings.stability_assist)
	crash_cam_button.text = "Crash camera  %s" % _on_off(Settings.crash_camera)


static func _on_off(on: bool) -> String:
	return "ON" if on else "OFF"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (overlay and event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	if overlay:
		closed.emit()
		queue_free()
	else:
		get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func _exit_tree() -> void:
	# Keyboard and gamepad slider changes save nothing while live; keep them on leaving.
	Settings.save_settings()

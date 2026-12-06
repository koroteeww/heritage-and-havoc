extends CanvasLayer
## In-race pause: Resume, Restart, Settings, Quit to menu. Keeps running while paused
## and always unpauses before changing scene.

var root: Control
var resume_btn: Button
var settings_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-210, -180)
	root.add_child(box)
	box.add_child(UIStyle.title("PAUSED", 64))
	resume_btn = UIStyle.button("Resume", resume)
	box.add_child(resume_btn)
	box.add_child(UIStyle.button("Restart", restart))
	settings_btn = UIStyle.button("Settings", open_settings)
	box.add_child(settings_btn)
	box.add_child(UIStyle.button("Quit to menu", quit_to_menu))
	root.visible = false


## Lays the settings screen over the paused race; driving assist changes reach the car at once.
func open_settings() -> void:
	root.visible = false
	var s: Control = preload("res://ui/settings.tscn").instantiate()
	s.overlay = true
	s.closed.connect(func():
		root.visible = true
		settings_btn.grab_focus())
	add_child(s)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if root.visible:
			resume()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	root.visible = true
	get_tree().paused = true
	resume_btn.grab_focus()


func resume() -> void:
	root.visible = false
	get_tree().paused = false


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func quit_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")

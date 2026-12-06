extends Control
## Car select: era list with a rotating 3D preview and stats bars.

var ids: Array[String] = []
var index := 0
var preview_root: Node3D
var preview_car: Node3D
var name_label: Label
var era_label: Label
var count_label: Label
var stats_box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIStyle.background(self)
	ids = CarCatalog.ids()
	index = maxi(ids.find(GameSession.car_id), 0)
	var title := UIStyle.title("CHOOSE YOUR CAR", 56)
	title.position = Vector2(60, 40)
	add_child(title)
	count_label = UIStyle.label("", 26, UIStyle.DIM)
	count_label.position = Vector2(64, 112)
	add_child(count_label)
	# 3D preview
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.position = Vector2(60, 140)
	svc.size = Vector2(1100, 700)
	add_child(svc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_2X
	svc.add_child(sv)
	preview_root = Node3D.new()
	preview_root.rotation.y = PI * 0.8  # open on a front three-quarter view (cars face -Z)
	sv.add_child(preview_root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.1, 0.08, 0.1)
	env.environment.ambient_light_color = Color(0.6, 0.55, 0.5)
	env.environment.ambient_light_energy = 0.6
	sv.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 40, 0)
	sun.light_energy = 1.4
	sv.add_child(sun)
	var floor := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 4.0
	disc.bottom_radius = 4.0
	disc.height = 0.05
	floor.mesh = disc
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.18, 0.17, 0.2)
	fm.metallic = 0.3
	fm.roughness = 0.4
	floor.material_override = fm
	floor.position.y = -0.03
	sv.add_child(floor)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 6.2)
	cam.fov = 45
	sv.add_child(cam)
	cam.look_at(Vector3(0, 0.5, 0))
	# Info panel
	var panel := UIStyle.panel()
	panel.position = Vector2(1220, 160)
	panel.custom_minimum_size = Vector2(620, 600)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	name_label = UIStyle.title("", 44)
	v.add_child(name_label)
	era_label = UIStyle.label("", 24, UIStyle.DIM)
	era_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	era_label.custom_minimum_size = Vector2(560, 70)
	v.add_child(era_label)
	stats_box = VBoxContainer.new()
	v.add_child(stats_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var prev := UIStyle.button("<", func(): _change(-1), 90)
	var next := UIStyle.button(">", func(): _change(1), 90)
	var ok := UIStyle.button("Select", _select, 300)
	row.add_child(prev)
	row.add_child(ok)
	row.add_child(next)
	v.add_child(UIStyle.button("Back", _back, 510))
	var hint := UIStyle.hint("Left/Right change car    " + UIStyle.controls_hint())
	hint.position = Vector2(60, 1010)
	add_child(hint)
	_show_car()
	ok.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		_change(-1)
	elif event.is_action_pressed("ui_right"):
		_change(1)
	elif event.is_action_pressed("ui_cancel"):
		_back()


func _change(step: int) -> void:
	index = posmod(index + step, ids.size())
	_show_car()


func _show_car() -> void:
	var id := ids[index]
	if preview_car:
		preview_car.queue_free()
	var car := CarCatalog.instantiate(id)
	car.freeze = true
	car.set_physics_process(false)
	preview_root.add_child(car)
	preview_car = car
	var d := CarCatalog.data_for(id)
	name_label.text = CarCatalog.display_name(id)
	count_label.text = "%d / %d" % [index + 1, ids.size()]
	era_label.text = ("%d  •  %s" % [d.era_year, d.description]) if d and d.description != "" else (str(d.era_year) if d else "Test car")
	for c in stats_box.get_children():
		c.queue_free()
	var top := CarCatalog.top_speed(id)
	_stat("Top speed", top / 300.0, "%d km/h" % top)
	if d:
		_stat("Power", clampf(d.power_hp / 450.0, 0.05, 1.0), "%d hp" % d.power_hp)
		_stat("Weight", clampf(float(d.mass) / 1700.0, 0.05, 1.0), "%d kg" % int(d.mass))


func _stat(name: String, frac: float, text: String) -> void:
	var h := HBoxContainer.new()
	var l := UIStyle.label(name, 22)
	l.custom_minimum_size = Vector2(150, 0)
	h.add_child(l)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(260, 14)
	bar.value = clampf(frac, 0.0, 1.0) * 100.0
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	h.add_child(UIStyle.label("  " + text, 22, UIStyle.DIM))
	stats_box.add_child(h)


func _process(delta: float) -> void:
	if preview_root:
		preview_root.rotate_y(delta * 0.5)


func _select() -> void:
	GameSession.car_id = ids[index]
	if GameSession.is_derby():
		GameSession.start(GameSession.Mode.DERBY, GameSession.car_id)
		get_tree().change_scene_to_file("res://race/race.tscn")
	else:
		get_tree().change_scene_to_file("res://ui/track_select.tscn")


func _back() -> void:
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")

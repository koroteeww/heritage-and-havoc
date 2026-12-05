extends CanvasLayer
## Race and derby HUD, built in code. Analog speed and rev gauges with a
## digital readout, race info, damage bar and short event notices.

const NOTICE_TIME := 2.0
const ACCENT := Color(1.0, 0.78, 0.25)

var rm: RaceManager
var car: RigidBody3D
var derby: Node

var speed_gauge: Gauge
var rpm_gauge: Gauge
var speed_label: Label
var gear_label: Label
var pos_label: Label
var lap_label: Label
var time_label: Label
var best_label: Label
var damage_bar: ProgressBar
var notice: Label
var derby_label: Label
var _notice_t := 0.0
var _sticky_wrong := false


class Gauge extends Control:
	var value := 0.0
	var max_value := 260.0
	var title := ""
	var redline := 0.85
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		draw_circle(c, r + 6, Color(0, 0, 0, 0.55))
		var a0 := deg_to_rad(135.0)
		var a1 := deg_to_rad(405.0)
		draw_arc(c, r, a0, a1, 48, Color(1, 1, 1, 0.25), 3.0)
		draw_arc(c, r, a0 + (a1 - a0) * redline, a1, 16, Color(0.9, 0.15, 0.1, 0.9), 5.0)
		for i in 11:
			var a := a0 + (a1 - a0) * i / 10.0
			var d := Vector2(cos(a), sin(a))
			draw_line(c + d * (r - 10), c + d * r, Color(1, 1, 1, 0.8), 2.0)
		var f := clampf(value / max_value, 0.0, 1.0)
		var na := a0 + (a1 - a0) * f
		draw_line(c, c + Vector2(cos(na), sin(na)) * (r - 6), Color(1.0, 0.55, 0.1), 4.0)
		draw_circle(c, 6, Color(0.9, 0.9, 0.9))
		draw_string(ThemeDB.fallback_font, c + Vector2(-r * 0.5, r * 0.55), title,
			HORIZONTAL_ALIGNMENT_CENTER, r, 14, Color(1, 1, 1, 0.7))


func bind(manager: RaceManager, player_car: RigidBody3D, derby_manager: Node) -> void:
	rm = manager
	car = player_car
	derby = derby_manager
	rm.countdown_tick.connect(func(v): _show("GO!" if v == 0 else str(v), 1.0 if v == 0 else 0.9))
	rm.lap_completed.connect(_on_lap)
	rm.final_lap.connect(func(e): if e["is_player"]: _show("FINAL LAP"))
	rm.checkpoint_missed.connect(func(e): if e["is_player"]: _show("MISSED CHECKPOINT"))
	rm.wrong_way_changed.connect(func(w): _sticky_wrong = w; if not w: notice.text = "")
	rm.player_out.connect(_on_player_out)
	if derby and derby.has_signal("hit_scored"):
		derby.hit_scored.connect(func(attacker, points): if attacker == car: _show("+%d" % points, 1.0))


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# Gauges, bottom right
	rpm_gauge = Gauge.new()
	rpm_gauge.title = "RPM x1000"
	rpm_gauge.max_value = 8.0
	_place(root, rpm_gauge, Control.PRESET_BOTTOM_RIGHT, Vector2(-430, -230), Vector2(200, 200))
	speed_gauge = Gauge.new()
	speed_gauge.title = "km/h"
	speed_gauge.redline = 0.9
	_place(root, speed_gauge, Control.PRESET_BOTTOM_RIGHT, Vector2(-230, -250), Vector2(220, 220))
	speed_label = _label(root, 44, Control.PRESET_BOTTOM_RIGHT, Vector2(-190, -120))
	gear_label = _label(root, 30, Control.PRESET_BOTTOM_RIGHT, Vector2(-345, -105))
	# Race info, top left
	pos_label = _label(root, 46, Control.PRESET_TOP_LEFT, Vector2(30, 20))
	lap_label = _label(root, 28, Control.PRESET_TOP_LEFT, Vector2(32, 82))
	time_label = _label(root, 24, Control.PRESET_TOP_LEFT, Vector2(32, 118))
	best_label = _label(root, 20, Control.PRESET_TOP_LEFT, Vector2(32, 148))
	derby_label = _label(root, 26, Control.PRESET_TOP_LEFT, Vector2(32, 20))
	# Damage, top right
	var dmg_title := _label(root, 18, Control.PRESET_TOP_RIGHT, Vector2(-260, 24))
	dmg_title.text = "DAMAGE"
	damage_bar = ProgressBar.new()
	damage_bar.show_percentage = false
	damage_bar.max_value = 100.0
	_place(root, damage_bar, Control.PRESET_TOP_RIGHT, Vector2(-260, 50), Vector2(220, 16))
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.9, 0.3, 0.1)
	damage_bar.add_theme_stylebox_override("fill", fill)
	# Notices, centre
	notice = Label.new()
	notice.add_theme_font_size_override("font_size", 64)
	notice.add_theme_color_override("font_color", ACCENT)
	notice.add_theme_color_override("font_outline_color", Color.BLACK)
	notice.add_theme_constant_override("outline_size", 10)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notice.position = Vector2(-400, 220)
	notice.size = Vector2(800, 90)
	root.add_child(notice)


func _place(parent: Control, c: Control, preset: int, offset: Vector2, size: Vector2) -> void:
	c.set_anchors_preset(preset)
	c.position = offset
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	# Anchored offsets are relative to the anchor point.
	c.offset_left = offset.x
	c.offset_top = offset.y
	c.offset_right = offset.x + size.x
	c.offset_bottom = offset.y + size.y


func _label(parent: Control, font_size: int, preset: int, offset: Vector2) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	_place(parent, l, preset, offset, Vector2(260, font_size + 10))
	return l


func _show(text: String, time: float = NOTICE_TIME) -> void:
	notice.text = text
	_notice_t = time


func _on_lap(entry: Dictionary, lap: int, lap_time: float) -> void:
	if entry["is_player"] and lap < rm.laps:
		_show("LAP %s" % _fmt(lap_time))


func _on_player_out(entry: Dictionary) -> void:
	if entry["dnf"]:
		_show("WRECKED", 9.0)
	else:
		_show("FINISHED  P%d" % rm.position_of(entry), 9.0)


static func _fmt(t: float) -> String:
	if t < 0.0 or t == INF:
		return "--:--.--"
	return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]


func _process(delta: float) -> void:
	if rm == null or car == null or not is_instance_valid(car):
		return
	var kmh := car.linear_velocity.length() * 3.6
	speed_gauge.value = kmh
	speed_gauge.max_value = 280.0
	speed_gauge.queue_redraw()
	speed_label.text = "%d" % roundi(kmh)
	var rpm: float = float(car.get("motor_rpm")) if car.get("motor_rpm") != null else 0.0
	rpm_gauge.value = rpm / 1000.0
	rpm_gauge.max_value = maxf(float(car.get("max_rpm")) / 1000.0 + 1.0, 8.0) if car.get("max_rpm") != null else 8.0
	rpm_gauge.redline = (rpm_gauge.max_value - 1.0) / rpm_gauge.max_value
	rpm_gauge.queue_redraw()
	var g = car.get("current_gear")
	gear_label.text = "R" if g == -1 else ("N" if g == 0 else str(g))
	var dmg = car.get("damage")
	damage_bar.value = float(dmg) if dmg != null else 0.0
	var p := rm.player_entry()
	var is_derby := derby != null
	pos_label.visible = not is_derby
	lap_label.visible = not is_derby
	time_label.visible = not is_derby
	best_label.visible = not is_derby
	derby_label.visible = is_derby
	if is_derby:
		derby_label.text = derby.hud_text() if derby.has_method("hud_text") else ""
	elif not p.is_empty():
		var t: LapTracker = p["tracker"]
		pos_label.text = "P%d / %d" % [rm.position_of(p), rm.entries.size()]
		lap_label.text = "LAP %d / %d" % [t.display_lap(), rm.laps]
		var lap_time := rm.race_time - t.lap_start_time if t.started else 0.0
		time_label.text = "TIME " + _fmt(rm.race_time)
		best_label.text = "LAP %s   BEST %s" % [_fmt(lap_time), _fmt(t.best_lap)]
	if _sticky_wrong:
		notice.text = "WRONG WAY"
	elif _notice_t > 0.0:
		_notice_t -= delta
		if _notice_t <= 0.0:
			notice.text = ""

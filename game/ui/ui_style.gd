class_name UIStyle
extends RefCounted
## Shared look for the menus: dark warm gradient, amber accents, big type.

const ACCENT := Color(1.0, 0.72, 0.22)
const TEXT := Color(0.95, 0.93, 0.88)
const DIM := Color(0.7, 0.68, 0.62)
const PANEL := Color(0.05, 0.05, 0.07, 0.78)


static func background(parent: Control) -> void:
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.32, 0.12, 0.22))
	grad.set_color(1, Color(0.05, 0.05, 0.1))
	grad.add_point(0.45, Color(0.55, 0.25, 0.18))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 64
	tex.height = 256
	bg.texture = tex
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func title(text: String, size: int = 72) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", ACCENT)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	return l


static func label(text: String, size: int = 26, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, on_press: Callable, width: float = 420.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 62)
	b.add_theme_font_size_override("font_size", 30)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.08, 0.1, 0.75)
	normal.border_color = Color(1, 1, 1, 0.12)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	var focus := normal.duplicate()
	focus.bg_color = Color(0.55, 0.3, 0.08, 0.9)
	focus.border_color = ACCENT
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", focus)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_stylebox_override("pressed", focus)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.pressed.connect(on_press)
	return b


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", sb)
	return p


static func hint(text: String) -> Label:
	return label(text, 20, DIM)


static func controls_hint() -> String:
	if Input.get_connected_joypads().size() > 0:
		return "A select    B back"
	return "Enter select    Esc back    arrows move"

extends Control
## Track select for Race mode: the three circuits, with a preview image
## when the track folder has one, and the track length.

const TRACKS := ["alpine_pass", "riviera_coast", "old_town"]
const BLURBS := {
	"alpine_pass": "A climbing mountain road at blue dusk: rock walls, guard rails, pine forest and one tight hairpin under snowy peaks.",
	"riviera_coast": "Cliff-top coast road at sunset. Fast sweepers and esses between stone walls and the sea.",
	"old_town": "Night run through an old stone town. Lit shop windows, striped kerbs, a hairpin and tight esses.",
}

var index := 0
var name_label: Label
var info_label: Label
var preview: TextureRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIStyle.background(self)
	index = maxi(TRACKS.find(GameSession.track_id), 0)
	var title := UIStyle.title("CHOOSE A ROAD", 56)
	title.position = Vector2(60, 40)
	add_child(title)
	preview = TextureRect.new()
	preview.position = Vector2(60, 150)
	preview.size = Vector2(1100, 620)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(preview)
	var panel := UIStyle.panel()
	panel.position = Vector2(1220, 160)
	panel.custom_minimum_size = Vector2(620, 520)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	name_label = UIStyle.title("", 44)
	v.add_child(name_label)
	info_label = UIStyle.label("", 24, UIStyle.DIM)
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_label.custom_minimum_size = Vector2(560, 120)
	v.add_child(info_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	row.add_child(UIStyle.button("<", func(): _change(-1), 90))
	var ok := UIStyle.button("Race", _go, 300)
	row.add_child(ok)
	row.add_child(UIStyle.button(">", func(): _change(1), 90))
	v.add_child(UIStyle.button("Back", _back, 510))
	var hint := UIStyle.hint("Left/Right change road    " + UIStyle.controls_hint())
	hint.position = Vector2(60, 1010)
	add_child(hint)
	_show()
	ok.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		_change(-1)
	elif event.is_action_pressed("ui_right"):
		_change(1)
	elif event.is_action_pressed("ui_cancel"):
		_back()


func _change(step: int) -> void:
	index = posmod(index + step, TRACKS.size())
	_show()


func _show() -> void:
	var id: String = TRACKS[index]
	var def_path := "res://tracks/%s/track_def.tres" % id
	var def: Resource = load(def_path) if ResourceLoader.exists(def_path) else null
	name_label.text = def.display_name if def and def.get("display_name") else id.capitalize()
	info_label.text = BLURBS.get(id, "") + ("\n\n%d laps" % GameSession.laps)
	var img := "res://tracks/%s/preview.png" % id
	preview.texture = load(img) if ResourceLoader.exists(img) else null


func _go() -> void:
	GameSession.start(GameSession.Mode.RACE, GameSession.car_id, TRACKS[index])
	get_tree().change_scene_to_file("res://race/race.tscn")


func _back() -> void:
	get_tree().change_scene_to_file("res://ui/car_select.tscn")

extends Node
## Background music by context ("menu", "race", "derby"), with crossfades.
## Tracks are mp3 files in res://audio/music/ named "<context>_<anything>.mp3".
## A context with no files stays silent and logs one warning.

const MUSIC_DIR := "res://audio/music"
const FADE_TIME := 1.5

var context := ""
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _playlist: Array[String] = []
var _index := 0
var _tween: Tween
var _warned := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -80.0
		p.finished.connect(_on_finished)
		add_child(p)
		_players.append(p)
	if has_node("/root/Settings"):
		get_node("/root/Settings").changed.connect(_apply_volume)


## Lists track paths for a context, sorted, from the given folder.
static func tracks_for(ctx: String, dir_path: String = MUSIC_DIR) -> Array[String]:
	var out: Array[String] = []
	var files := ResourceLoader.list_directory(dir_path) if DirAccess.dir_exists_absolute(dir_path) else PackedStringArray()
	for f in files:
		var name := f.trim_suffix(".import").trim_suffix(".remap")
		if name.begins_with(ctx + "_") and name.get_extension() in ["mp3", "ogg", "wav"]:
			var full := dir_path.path_join(name)
			if not out.has(full):
				out.append(full)
	out.sort()
	return out


func play_context(ctx: String) -> void:
	if ctx == context and _current().playing:
		return
	context = ctx
	_playlist = tracks_for(ctx)
	_index = 0
	if _playlist.is_empty():
		if not _warned.has(ctx):
			push_warning("No music files for '%s' in %s" % [ctx, MUSIC_DIR])
			_warned[ctx] = true
		_fade_out_all()
		return
	_start_track(_playlist[_index])


func stop() -> void:
	context = ""
	_fade_out_all()


func current_track() -> String:
	var p := _current()
	return p.stream.resource_path if p.stream else ""


func _current() -> AudioStreamPlayer:
	return _players[_active]


func _start_track(path: String) -> void:
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("Could not load music %s" % path)
		return
	if _current().playing and _current().stream == stream:
		return
	var old := _current()
	_active = 1 - _active
	var new := _current()
	new.stream = stream
	new.volume_db = -80.0
	new.play()
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(new, "volume_db", _target_db(), FADE_TIME)
	_tween.tween_property(old, "volume_db", -80.0, FADE_TIME)
	_tween.chain().tween_callback(old.stop)


func _fade_out_all() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	for p in _players:
		_tween.tween_property(p, "volume_db", -80.0, FADE_TIME)
	_tween.chain().tween_callback(func(): for p in _players: p.stop())


func _on_finished() -> void:
	if _playlist.is_empty():
		return
	_index = (_index + 1) % _playlist.size()
	_current().stream = null
	_start_track(_playlist[_index])


func _target_db() -> float:
	var vol := 0.8
	if has_node("/root/Settings"):
		vol = get_node("/root/Settings").music_volume
	return linear_to_db(maxf(vol, 0.0001))


func _apply_volume() -> void:
	if _current().playing:
		_current().volume_db = _target_db()

extends Node
## Quality presets, volumes, driving assists and their persistence.
## Preset values follow docs/tech/performance-budget.md.

signal changed

const CONFIG_PATH := "user://settings.cfg"
const OVERRIDE_PATH := "res://override.cfg"
const DEFAULT_PRESET := 4

const PRESETS := {
	1: {"name": "Very low", "renderer": "gl_compatibility", "scale_3d": 0.67, "msaa": Viewport.MSAA_DISABLED,
		"fxaa": false, "shadows": false, "shadow_splits": 0, "shadow_distance": 0.0, "glow": false,
		"ssao": false, "car_lod_bias": 0.5, "reflection_probe": false},
	2: {"name": "Low", "renderer": "mobile", "scale_3d": 0.67, "msaa": Viewport.MSAA_DISABLED,
		"fxaa": true, "shadows": true, "shadow_splits": 2, "shadow_distance": 45.0, "glow": false,
		"ssao": false, "car_lod_bias": 0.5, "reflection_probe": false},
	3: {"name": "Medium", "renderer": "mobile", "scale_3d": 0.83, "msaa": Viewport.MSAA_DISABLED,
		"fxaa": true, "shadows": true, "shadow_splits": 2, "shadow_distance": 80.0, "glow": true,
		"ssao": false, "car_lod_bias": 1.0, "reflection_probe": false},
	4: {"name": "High", "renderer": "mobile", "scale_3d": 1.0, "msaa": Viewport.MSAA_2X,
		"fxaa": false, "shadows": true, "shadow_splits": 4, "shadow_distance": 130.0, "glow": true,
		"ssao": false, "car_lod_bias": 1.0, "reflection_probe": true},
	5: {"name": "Ultra", "renderer": "forward_plus", "scale_3d": 1.0, "msaa": Viewport.MSAA_4X,
		"fxaa": false, "shadows": true, "shadow_splits": 4, "shadow_distance": 200.0, "glow": true,
		"ssao": true, "car_lod_bias": 1.5, "reflection_probe": true},
}

var preset := DEFAULT_PRESET
var music_volume := 0.8
var sfx_volume := 0.9
var abs_enabled := true
var traction_control := true
var stability_assist := true
## Slow motion and an orbiting camera on big crashes involving the player.
var crash_camera := true


func _ready() -> void:
	load_settings()
	apply_to_viewport(get_viewport())


static func preset_values(level: int) -> Dictionary:
	return PRESETS.get(clampi(level, 1, 5), PRESETS[DEFAULT_PRESET])


func current() -> Dictionary:
	return preset_values(preset)


## True when the chosen preset needs a different renderer than the one running.
func needs_restart() -> bool:
	return current()["renderer"] != RenderingServer.get_current_rendering_method()


func set_preset(level: int) -> void:
	preset = clampi(level, 1, 5)
	write_renderer_override(ProjectSettings.globalize_path(OVERRIDE_PATH), preset)
	apply_to_viewport(get_viewport())
	save_settings()
	changed.emit()


## Applies volumes; pass save = false while a slider is still being dragged.
func set_volumes(music: float, sfx: float, save: bool = true) -> void:
	music_volume = clampf(music, 0.0, 1.0)
	sfx_volume = clampf(sfx, 0.0, 1.0)
	if save:
		save_settings()
	changed.emit()


## Switches the player's driving assists; listeners apply them to the car at once.
func set_assists(abs_on: bool, tcs_on: bool, stability_on: bool) -> void:
	abs_enabled = abs_on
	traction_control = tcs_on
	stability_assist = stability_on
	save_settings()
	changed.emit()


func set_crash_camera(on: bool) -> void:
	crash_camera = on
	save_settings()
	changed.emit()


## Turns a vehicle's ABS, traction control and yaw stability on or off. "On" restores the
## car's own tuned value, remembered the first time this runs for the car. Stability off
## removes only the yaw correction; the airborne upright torque stays.
static func apply_assists(car: Vehicle, abs_on: bool, tcs_on: bool, stability_on: bool) -> void:
	if not car.has_meta("assist_base"):
		car.set_meta("assist_base", {
			"tcs": car.traction_control_max_slip,
			"yaw": car.stability_yaw_strength,
		})
	var base: Dictionary = car.get_meta("assist_base")
	car.abs_enabled = abs_on
	car.traction_control_max_slip = base["tcs"] if tcs_on else 0.0
	car.stability_yaw_strength = base["yaw"] if stability_on else 0.0


## Godot fixes the renderer at startup, so the choice is written to
## override.cfg and takes effect on the next launch.
static func write_renderer_override(path: String, level: int) -> void:
	var renderer: String = preset_values(level)["renderer"]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write renderer override to %s" % path)
		return
	f.store_string('[rendering]\nrenderer/rendering_method="%s"\nrenderer/rendering_method.mobile="%s"\n' % [renderer, renderer])


func apply_to_viewport(vp: Viewport) -> void:
	if vp == null:
		return
	var v := current()
	vp.scaling_3d_scale = v["scale_3d"]
	vp.msaa_3d = v["msaa"]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if v["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.mesh_lod_threshold = 1.0 / float(v["car_lod_bias"])


## True when the preset wants a venue's update-once reflection probe.
func wants_reflection_probe() -> bool:
	return current()["reflection_probe"]


## Applies shadow and post settings to a scene's sun and environment.
func apply_to_world(sun: DirectionalLight3D, env: Environment) -> void:
	var v := current()
	if sun:
		sun.shadow_enabled = v["shadows"]
		sun.directional_shadow_mode = (DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			if v["shadow_splits"] >= 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
		sun.directional_shadow_max_distance = maxf(v["shadow_distance"], 1.0)
	if env:
		env.glow_enabled = v["glow"]
		env.ssao_enabled = v["ssao"]


func save_settings(path: String = CONFIG_PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "preset", preset)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("driving", "abs", abs_enabled)
	cfg.set_value("driving", "traction_control", traction_control)
	cfg.set_value("driving", "stability", stability_assist)
	cfg.set_value("driving", "crash_camera", crash_camera)
	cfg.save(path)


func load_settings(path: String = CONFIG_PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	preset = clampi(int(cfg.get_value("video", "preset", DEFAULT_PRESET)), 1, 5)
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	abs_enabled = bool(cfg.get_value("driving", "abs", abs_enabled))
	traction_control = bool(cfg.get_value("driving", "traction_control", traction_control))
	stability_assist = bool(cfg.get_value("driving", "stability", stability_assist))
	crash_camera = bool(cfg.get_value("driving", "crash_camera", crash_camera))

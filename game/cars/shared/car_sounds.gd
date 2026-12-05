class_name CarSounds
extends Node3D
## Engine and crash sounds for one car. The engine loop (the vehicle addon's
## 4000 rpm sample) follows the car's revs and throttle; impacts reported by the
## car's DamageModel play a crash sound synthesised once at startup. Both
## follow the effects volume setting.

const ENGINE_SAMPLE := preload("res://addons/gevp/sounds/4000.wav")
const SAMPLE_RPM := 4000.0
const CRASH_COOLDOWN := 0.12
const MIX_RATE := 22050

static var _crash_stream: AudioStreamWAV

var engine: AudioStreamPlayer3D
var crash: AudioStreamPlayer3D
var _crash_cooldown := 0.0

@onready var car: Node = get_parent()


static func engine_pitch(rpm: float) -> float:
	return clampf(rpm / SAMPLE_RPM, 0.2, 2.5)


## Linear crash loudness for the damage one hit added.
static func crash_loudness(damage_added: float) -> float:
	return clampf(0.35 + damage_added / 15.0, 0.35, 1.0)


## A short metallic thump: decaying filtered noise over a low sine.
static func crash_stream() -> AudioStreamWAV:
	if _crash_stream:
		return _crash_stream
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := int(MIX_RATE * 0.6)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var lp := 0.0
	var peak := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.35
		var v := lp * exp(-t * 9.0) + 0.6 * sin(TAU * 55.0 * t) * exp(-t * 12.0)
		samples[i] = v
		peak = maxf(peak, absf(v))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(samples[i] / peak * 0.9 * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = MIX_RATE
	s.stereo = false
	s.data = data
	_crash_stream = s
	return s


func _ready() -> void:
	engine = AudioStreamPlayer3D.new()
	engine.name = "Engine"
	engine.stream = ENGINE_SAMPLE
	engine.unit_size = 8.0
	engine.max_db = 0.0
	add_child(engine)
	engine.play()
	crash = AudioStreamPlayer3D.new()
	crash.name = "Crash"
	crash.stream = crash_stream()
	crash.unit_size = 12.0
	add_child(crash)
	var dm := DamageModel.of(car)
	if dm:
		dm.hit.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_crash_cooldown = maxf(_crash_cooldown - delta, 0.0)
	var sfx: float = Settings.sfx_volume
	var throttle: float = float(car.get("throttle_amount")) if car.get("throttle_amount") != null else 0.0
	engine.pitch_scale = engine_pitch(float(car.get("motor_rpm")) if car.get("motor_rpm") != null else 1000.0)
	engine.volume_db = linear_to_db(maxf((throttle * 0.5 + 0.5) * sfx, 0.0001))


func _on_hit(_by: Object, _strength: float, added: float) -> void:
	if _crash_cooldown > 0.0 or added <= 0.0:
		return
	_crash_cooldown = CRASH_COOLDOWN
	crash.volume_db = linear_to_db(maxf(crash_loudness(added) * Settings.sfx_volume, 0.0001))
	crash.pitch_scale = randf_range(0.85, 1.15)
	crash.play()

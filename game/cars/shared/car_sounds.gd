class_name CarSounds
extends Node3D
## Engine and crash sounds for one car. The engine loop (the vehicle addon's
## 4000 rpm sample) follows the car's revs and throttle. Impacts reported by the
## car's DamageModel play a sound synthesised once per kind (tap, hit, heavy,
## glass); scraping plays a loop whose volume and pitch follow the sliding
## speed and stops SCRAPE_HOLD after the last scrape. All follow the effects
## volume setting. Every pitch is multiplied by Engine.time_scale, so the
## crash camera's slow motion slows the sounds with it.

const ENGINE_SAMPLE := preload("res://addons/gevp/sounds/4000.wav")
const SAMPLE_RPM := 4000.0
const CRASH_COOLDOWN := 0.12
const MIX_RATE := 22050
const SCRAPE_HOLD := 0.15  ## seconds the scrape loop keeps playing after the last scrape
const KIND_LOUDNESS := {DamageModel.KIND_TAP: 0.45, DamageModel.KIND_HIT: 0.75, DamageModel.KIND_HEAVY: 1.0, DamageModel.KIND_GLASS: 0.9}

static var _crash_stream: AudioStreamWAV
static var _streams := {}

var engine: AudioStreamPlayer3D
var crash: AudioStreamPlayer3D
var scrape: AudioStreamPlayer3D
var _crash_cooldown := 0.0
var _scrape_left := 0.0
var _scrape_speed := 0.0
var _crash_pitch := 1.0  ## the playing crash sound's pitch at normal speed

@onready var car: Node = get_parent()


static func engine_pitch(rpm: float) -> float:
	return clampf(rpm / SAMPLE_RPM, 0.2, 2.5)


## A pitch scaled by the game's time scale; never zero, which the players reject.
static func time_scaled(pitch: float) -> float:
	return maxf(pitch * Engine.time_scale, 0.01)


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


## Linear scrape loudness and pitch for a sliding speed in m/s.
static func scrape_loudness(tangential: float) -> float:
	return clampf(0.15 + tangential / 30.0, 0.15, 0.9)


static func scrape_pitch(tangential: float) -> float:
	return clampf(0.7 + tangential / 35.0, 0.7, 1.6)


## The sound for an impact kind; "hit" is the classic crash thump.
static func stream_for(kind: String) -> AudioStreamWAV:
	if kind == DamageModel.KIND_HIT:
		return crash_stream()
	if _streams.has(kind):
		return _streams[kind]
	var s: AudioStreamWAV
	match kind:
		DamageModel.KIND_TAP:  # short, higher knock
			s = _synth(0.25, 11, 0.6, func(t, noise): return noise * exp(-t * 22.0) + 0.5 * sin(TAU * 110.0 * t) * exp(-t * 25.0))
		DamageModel.KIND_HEAVY:  # long low crunch with a second body blow
			s = _synth(1.0, 13, 0.25, func(t, noise):
				var crunch: float = noise * (exp(-t * 5.0) + 0.5 * exp(-maxf(t - 0.12, 0.0) * 8.0) * float(t > 0.12))
				return crunch + 0.9 * sin(TAU * 38.0 * t) * exp(-t * 6.0))
		DamageModel.KIND_GLASS:  # thump, then high bright tinkles of falling shards
			s = _synth(0.9, 17, 0.9, func(t, noise):
				var tinkle: float = 0.0
				for f in [2350.0, 3170.0, 4410.0, 5230.0]:
					tinkle += sin(TAU * f * t) * exp(-fmod(t * f / 700.0, 1.0) * 6.0)
				return 0.6 * noise * exp(-t * 10.0) + 0.5 * sin(TAU * 55.0 * t) * exp(-t * 14.0) + 0.18 * tinkle * exp(-t * 3.0))
		DamageModel.KIND_SCRAPE:  # harsh grinding noise with metallic ringing, looped seamlessly
			s = _synth(0.5, 19, 0.85, func(t, noise): return noise * 0.7 + 0.15 * sin(TAU * 640.0 * t) + 0.1 * sin(TAU * 1460.0 * t), true)
		_:
			return null
	_streams[kind] = s
	return s


## 16-bit mono stream of `seconds` from `wave(t, filtered_noise)`, normalised;
## `bright` is the noise filter's openness (0..1). A loop crossfades its end into its start.
static func _synth(seconds: float, rng_seed: int, bright: float, wave: Callable, loop := false) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var n := int(MIX_RATE * seconds)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var lp := 0.0
	for i in n:
		lp += (rng.randf_range(-1.0, 1.0) - lp) * bright
		samples[i] = wave.call(float(i) / MIX_RATE, lp)
	if loop:
		var fade := n / 8
		for i in fade:
			var w := float(i) / fade
			samples[i] = samples[i] * w + samples[n - fade + i] * (1.0 - w)
		n -= fade
		samples.resize(n)
	var peak := 0.0001
	for v in samples:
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
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = n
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
	scrape = AudioStreamPlayer3D.new()
	scrape.name = "Scrape"
	scrape.stream = stream_for(DamageModel.KIND_SCRAPE)
	# Build every crash sound now rather than during the first big crash.
	for kind in KIND_LOUDNESS:
		stream_for(kind)
	scrape.unit_size = 10.0
	add_child(scrape)
	var dm := DamageModel.of(car)
	if dm:
		dm.hit.connect(_on_hit)
		dm.impact.connect(_on_impact)


func _physics_process(delta: float) -> void:
	_crash_cooldown = maxf(_crash_cooldown - delta, 0.0)
	var sfx: float = Settings.sfx_volume
	var throttle: float = float(car.get("throttle_amount")) if car.get("throttle_amount") != null else 0.0
	engine.pitch_scale = time_scaled(engine_pitch(float(car.get("motor_rpm")) if car.get("motor_rpm") != null else 1000.0))
	crash.pitch_scale = time_scaled(_crash_pitch)
	engine.volume_db = linear_to_db(maxf((throttle * 0.5 + 0.5) * sfx, 0.0001))
	_scrape_left -= delta
	if _scrape_left <= 0.0:
		if scrape.playing:
			scrape.stop()
		return
	scrape.volume_db = linear_to_db(maxf(scrape_loudness(_scrape_speed) * sfx, 0.0001))
	scrape.pitch_scale = time_scaled(scrape_pitch(_scrape_speed))
	if not scrape.playing:
		scrape.play()


func _on_hit(_by: Object, _strength: float, added: float) -> void:
	if _crash_cooldown > 0.0 or added <= 0.0:
		return
	_crash_cooldown = CRASH_COOLDOWN
	crash.stream = crash_stream()
	crash.volume_db = linear_to_db(maxf(crash_loudness(added) * Settings.sfx_volume, 0.0001))
	_crash_pitch = randf_range(0.85, 1.15)
	crash.pitch_scale = time_scaled(_crash_pitch)
	crash.play()


func _on_impact(_pos: Vector3, _normal: Vector3, _dv: float, tangential: float, _other: Object, kind: String) -> void:
	if kind == DamageModel.KIND_SCRAPE:
		_scrape_left = SCRAPE_HOLD
		_scrape_speed = tangential
		return
	if _crash_cooldown > 0.0 or not KIND_LOUDNESS.has(kind):
		return
	_crash_cooldown = CRASH_COOLDOWN
	crash.stream = stream_for(kind)
	crash.volume_db = linear_to_db(maxf(KIND_LOUDNESS[kind] * Settings.sfx_volume, 0.0001))
	_crash_pitch = randf_range(0.9, 1.1)
	crash.pitch_scale = time_scaled(_crash_pitch)
	crash.play()

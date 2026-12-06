class_name AIDriver
extends Node
## Drives its parent GEVP Vehicle by writing input values.
## Race mode: follows the track curve with look-ahead steering and a target
## speed from the curvature ahead. Derby mode: chases the nearest live car.

enum Mode { RACE, DERBY }

const GRAVITY := 9.81

@export var skill := 1.0  ## 1.0 = reference pace; lower is slower
@export var speed_cap_ms := 1000.0  ## top speed cap so AI in faster cars match the player's car on straights
@export var lateral_grip_g := 1.05  ## cornering grip assumed when choosing corner speed
@export var max_speed_ms := 70.0

var mode := Mode.RACE
var track: Node  ## must provide curve, length, closest_offset(pos, last, window)
var offset := -1.0
var cars: Array = []  ## every car in the event: derby targets and race traffic
var player_car: Node3D
var enabled := false
var lane := 0.0  ## current sideways offset from the racing line, metres (+ = right)
const MAX_LANE := 3.2
const LOOK_AHEAD := 22.0  ## m ahead a car counts as one to overtake (neutral driver)
const PATH_HALF_WIDTH := 2.6  ## m either side of our path a car counts as in the way (neutral driver)
const MAX_MISTAKE_CHANCE := 0.12  ## chance per corner of a small mistake for the least consistent driver
const CORNER_RADIUS := 120.0  ## m; a tighter bend ahead counts as a corner for mistakes
const LATE_BRAKE_FACTOR := 1.06  ## target speed multiplier while braking late
const LATE_BRAKE_TIME := 0.8
const WIDE_LINE := 1.6  ## m pushed to the outside of the corner on a wide line
const WIDE_TIME := 1.5
const BACKOFF_TIME := 1.4
## Persona knobs; the defaults are a neutral driver with no mistakes.
var look_ahead := LOOK_AHEAD
var path_half_width := PATH_HALF_WIDTH
var player_bias := 0.7  ## distance multiplier that makes the derby AI prefer the player
var ram_speed := 17.0  ## m/s the derby AI wants at impact
var mistake_per_corner := 0.0
var persona_set := false
var _rng := RandomNumberGenerator.new()
var _in_corner := false
var _late_brake_t := 0.0
var _wide_t := 0.0
var _wide_dir := 0.0
var _shove_t := 0.0  ## time spent pushing slowly against something
var _backoff_t := 0.0  ## time left reversing away before the next charge
var derby_direction := 1.0  ## +1 drives the arena loop forwards, -1 backwards (head-on traffic)

@onready var car: RigidBody3D = get_parent()


## Steering input for a target point in the car's local space.
## Cars face -Z (Godot's forward); positive steering turns left (-X).
static func steering_for(local_target: Vector3, gain: float = 1.6) -> float:
	var ahead := -local_target.z
	var left := -local_target.x
	var angle := atan2(left, maxf(ahead, 0.1))
	if ahead < 0.0:
		angle = signf(left if absf(left) > 0.01 else 1.0) * PI * 0.5
	return clampf(angle * gain, -1.0, 1.0)


## Cornering speed (m/s) for a curve radius at the given grip and skill.
static func corner_speed(radius: float, grip_g: float, skill_factor: float, cap: float) -> float:
	var v := sqrt(maxf(radius, 1.0) * grip_g * GRAVITY) * skill_factor
	return minf(v, cap * skill_factor)


## Speed (m/s) at which a crest still leaves the car this share of its weight on the wheels.
const CREST_LOAD := 0.3
## Spacing of the three height samples that measure a crest, metres along the road.
const CREST_STEP := 15.0


## Highest speed over a crest given road heights h0, h1, h2 spaced step metres apart:
## the speed at which the rise curving away still keeps CREST_LOAD of the car's
## weight on its wheels. Flat road, steady slopes and dips set no limit (INF).
static func crest_speed(h0: float, h1: float, h2: float, step: float, skill_factor: float) -> float:
	var bend := atan((h1 - h0) / step) - atan((h2 - h1) / step)
	if bend < 0.001:
		return INF
	var radius := step / bend
	return sqrt(radius * GRAVITY * (1.0 - CREST_LOAD)) * skill_factor


## Radius of the turn between two tangents a given distance apart.
static func radius_between(t1: Vector3, t2: Vector3, distance: float) -> float:
	var ang := t1.angle_to(t2)
	if ang < 0.001:
		return 100000.0
	return distance / ang


## How far ahead (m) a car is considered for overtaking: bolder drivers look further.
static func overtake_look_ahead(aggression: float) -> float:
	return lerpf(16.0, 28.0, aggression)


## Half-width (m) of the path a car ahead must be in before we pull out:
## bolder drivers accept a tighter gap and squeeze past.
static func overtake_gap(aggression: float) -> float:
	return lerpf(3.0, 2.2, aggression)


## Derby distance multiplier for the player as a target: lower hunts the player more.
static func derby_player_bias(aggression: float) -> float:
	return lerpf(0.85, 0.55, aggression)


## Derby speed (m/s) wanted at impact.
static func derby_ram_speed(aggression: float) -> float:
	return lerpf(15.0, 19.0, aggression)


## Chance of a small mistake (a late brake or a wide line) per corner.
static func mistake_chance(consistency: float) -> float:
	return (1.0 - clampf(consistency, 0.0, 1.0)) * MAX_MISTAKE_CHANCE


## Sets how this driver races from persona traits (each 0 to 1).
func apply_persona(aggression: float, consistency: float, seed: int) -> void:
	look_ahead = overtake_look_ahead(aggression)
	path_half_width = overtake_gap(aggression)
	player_bias = derby_player_bias(aggression)
	ram_speed = derby_ram_speed(aggression)
	mistake_per_corner = mistake_chance(consistency)
	_rng.seed = seed
	persona_set = true


## Throttle and brake for reaching target speed from current speed.
static func pedals_for(current: float, target: float) -> Vector2:
	var err := target - current
	if err > 0.0:
		return Vector2(clampf(err / 4.0 + 0.3, 0.0, 1.0), 0.0)
	if err < -2.0:
		return Vector2(0.0, clampf(-err / 8.0, 0.0, 1.0))
	return Vector2(0.15, 0.0)


func _physics_process(delta: float) -> void:
	if not enabled or car == null or track == null:
		return
	if DamageModel.is_wrecked(car):
		_set_inputs(0.0, 0.0, 0.0)
		return
	var pos := car.global_position
	offset = track.closest_offset(pos, offset)
	var speed: float = car.linear_velocity.length()
	var target_point: Vector3
	var target_speed: float
	if mode == Mode.DERBY:
		# Follow the arena road (some cars in each direction) and go straight
		# for a car only when it is close and in front, so nobody rams the walls.
		var victim := _pick_target()
		var length: float = track.length
		target_point = track.curve.sample_baked(fposmod(offset + derby_direction * (8.0 + speed * 0.5), length))
		var chasing := false
		if victim != null:
			var to_v := car.global_transform.affine_inverse() * victim.global_position
			var ahead := -to_v.z
			if ahead > 2.0 and ahead < 32.0 and absf(to_v.x) < ahead * 1.2:
				target_point = victim.global_position
				chasing = true
		# Ram cycle: charge, and when stuck shoving at low speed, back off and charge again.
		var slow := speed < 3.0
		_shove_t = _shove_t + delta if (slow and _backoff_t <= 0.0) else 0.0
		if _shove_t > 1.2:
			_shove_t = 0.0
			_backoff_t = BACKOFF_TIME
		if _backoff_t > 0.0:
			_backoff_t -= delta
			var away := car.global_transform.affine_inverse() * target_point
			# Reverse with the wheels turned so the car swings round to face the target.
			_set_inputs(0.0, 1.0, -steering_for(away))
			return
		target_speed = ram_speed * skill
		if not chasing:
			# Cruising the loop: slow enough for the figure-8 bends.
			var near := fposmod(offset + derby_direction * (10.0 + speed * 0.9), length)
			var far := fposmod(near + derby_direction * 20.0, length)
			target_speed = minf(target_speed, corner_speed(radius_between(_tangent(near), _tangent(far), 20.0), lateral_grip_g, skill, max_speed_ms))
	else:
		var length: float = track.length
		var look := 8.0 + speed * 0.55
		target_point = track.curve.sample_baked(fposmod(offset + look, length))
		var tangent := _tangent(fposmod(offset + look, length))
		var right := tangent.cross(Vector3.UP).normalized()
		lane = move_toward(lane, choose_lane(_blockers(), lane, MAX_LANE, look_ahead, path_half_width), delta * 2.5)
		var near := fposmod(offset + 10.0 + speed * 0.9, length)
		var far := fposmod(near + 25.0, length)
		var t_near := _tangent(near)
		var t_far := _tangent(far)
		var r := radius_between(t_near, t_far, 25.0)
		_update_mistakes(delta, r, t_near.cross(t_far).y)
		var corner_v := corner_speed(r, lateral_grip_g, skill, max_speed_ms)
		if _late_brake_t > 0.0:
			corner_v *= LATE_BRAKE_FACTOR  # carries too much speed into the bend
		target_speed = minf(corner_v, speed_cap_ms * skill)
		target_speed = minf(target_speed, minf(_crest_ahead(offset), _crest_ahead(near)))
		target_point += right * (lane + _wide_dir * WIDE_LINE * clampf(_wide_t, 0.0, 1.0))
	var local := car.global_transform.affine_inverse() * target_point
	var steer := steering_for(local)
	var p := pedals_for(speed, target_speed)
	# Ease off the throttle while steering hard.
	_set_inputs(p.x * (1.0 - absf(steer) * 0.35), p.y, steer)


## Rolls for a small mistake on entering each corner and counts down the current one.
## `turn` is positive for a left-hand bend, which sends a wide line to the right.
func _update_mistakes(delta: float, radius: float, turn: float) -> void:
	_late_brake_t = maxf(_late_brake_t - delta, 0.0)
	_wide_t = maxf(_wide_t - delta, 0.0)
	var cornering := radius < CORNER_RADIUS
	if cornering and not _in_corner and mistake_per_corner > 0.0 and _rng.randf() < mistake_per_corner:
		if _rng.randf() < 0.5:
			_late_brake_t = LATE_BRAKE_TIME
		else:
			_wide_t = WIDE_TIME
			_wide_dir = signf(turn)
	_in_corner = cornering


## Sideways offset from the racing line to aim for, given cars ahead as
## (lateral m, distance ahead m) pairs in this car's frame (+lateral = right) and
## the current offset from the line. Pulls out to the side with more room when a
## car is close ahead in our path, holds the passing lane while that car is still
## alongside or just ahead, otherwise drifts back to the racing line. Only cars
## within `look_ahead` metres count, and a car is in our path when it is less than
## `half_width` metres to either side.
static func choose_lane(blockers: Array, current: float, max_lane: float,
		look_ahead: float = LOOK_AHEAD, half_width: float = PATH_HALF_WIDTH) -> float:
	var nearest := INF
	var their_line_offset := 0.0
	var alongside := false
	for b in blockers:
		if b.y <= 0.0 or b.y >= look_ahead:
			continue
		if absf(b.x) < half_width and b.y < nearest:  # in our path (car frame)
			nearest = b.y
			their_line_offset = b.x + current
		elif absf(b.x + current) < half_width:  # on the racing line, beside our path
			alongside = true
	if nearest < INF:
		return max_lane if their_line_offset <= 0.0 else -max_lane
	if alongside:
		return current
	return 0.0 if absf(current) < 0.5 else current * 0.9


func _blockers() -> Array:
	var out: Array = []
	var inv := car.global_transform.affine_inverse()
	for c in cars:
		if c == car or not is_instance_valid(c):
			continue
		var local: Vector3 = inv * c.global_position
		# Cars face -Z: ahead is -z, right is +x.
		out.append(Vector2(local.x, -local.z))
	return out


## Crest speed limit for the stretch of road centred at an offset.
func _crest_ahead(at: float) -> float:
	var length: float = track.length
	var h0: float = track.curve.sample_baked(fposmod(at - CREST_STEP, length)).y
	var h1: float = track.curve.sample_baked(fposmod(at, length)).y
	var h2: float = track.curve.sample_baked(fposmod(at + CREST_STEP, length)).y
	return crest_speed(h0, h1, h2, CREST_STEP, skill)


func _tangent(at: float) -> Vector3:
	var a: Vector3 = track.curve.sample_baked(at)
	var b: Vector3 = track.curve.sample_baked(fposmod(at + 2.0, track.length))
	var t := b - a
	t.y = 0.0
	return t.normalized()


func _pick_target() -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for c in cars:
		if c == car or not is_instance_valid(c) or DamageModel.is_wrecked(c):
			continue
		var score: float = car.global_position.distance_to(c.global_position)
		if c == player_car:
			score *= player_bias
		if score < best_score:
			best_score = score
			best = c
	return best


func _set_inputs(throttle: float, brake: float, steer: float) -> void:
	# In reverse gear GEVP swaps throttle and brake.
	if car.get("current_gear") == -1:
		var t := throttle
		throttle = brake
		brake = t
	car.throttle_input = throttle
	car.brake_input = brake
	car.steering_input = steer
	car.handbrake_input = 0.0

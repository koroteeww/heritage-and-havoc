class_name InputShaper
extends RefCounted
## Shapes steering from digital keys so a tap does not throw the car sideways.
##
## `step` moves a steering state (-1..1, left positive) towards the keys: it ramps in over
## RAMP_TIME and returns to centre over RETURN_TIME, which is faster. Analog sticks skip the
## ramp. `output` then scales the state by a speed limit: full lock at rest, the car's
## `steer_lock_at_speed` share at LOCK_SPEED_KMH and less above it. The player and the scripted
## test driver both use these, so handling smoke runs drive exactly like the keyboard.

## Seconds from centre to full lock while a key is held.
const RAMP_TIME := 0.28
## Seconds from full lock back to centre after release.
const RETURN_TIME := 0.12
## Speed at which the steering limit reaches the car's steer_lock_at_speed share.
const LOCK_SPEED_KMH := 200.0


## Next steering state. `input` is left minus right (keys give -1, 0 or 1).
static func step(state: float, input: float, analog: bool, delta: float) -> float:
	if analog:
		return clampf(input, -1.0, 1.0)
	var target := signf(input)
	# Releasing, or pressing the other side: head back to centre at return speed first.
	if state != 0.0 and (target == 0.0 or signf(state) != target):
		return move_toward(state, 0.0, delta / RETURN_TIME)
	return move_toward(state, target, delta / RAMP_TIME)


## Share of the steering input allowed at this speed; lock_at_speed at LOCK_SPEED_KMH.
## The vehicle turns input into wheel angle as input^exponent. The wheel angle this allows is
## 1 / (1 + k·v²) of full lock, so above walking pace it falls with the square of speed and a
## full key press asks for about the same cornering force at every speed. A limit that fell
## more slowly would ask for the most grip around 60–100 km/h and spin the car there.
static func max_steer(speed_kmh: float, lock_at_speed: float, exponent: float = 1.5) -> float:
	var angle_at_lock := pow(clampf(lock_at_speed, 0.01, 1.0), exponent)
	var k := (1.0 / angle_at_lock - 1.0) / (LOCK_SPEED_KMH * LOCK_SPEED_KMH)
	return pow(1.0 / (1.0 + k * speed_kmh * speed_kmh), 1.0 / exponent)


## The car's steer_lock_at_speed, or the CarData default for a car without data.
static func lock_for(car: Object) -> float:
	var data = car.get("data")
	return data.steer_lock_at_speed if data is CarData else CarData.DEFAULT_STEER_LOCK


## Steering input to send to the vehicle.
static func output(state: float, speed_kmh: float, lock_at_speed: float, exponent: float = 1.5) -> float:
	return state * max_steer(speed_kmh, lock_at_speed, exponent)

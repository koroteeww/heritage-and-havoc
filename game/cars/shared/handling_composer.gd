class_name HandlingComposer
extends RefCounted
## The one writer of a car's steering lock and engine torque.
##
## Damage, driver persona and other effects each set a named factor; the composer
## writes base × every factor to the vehicle. Base values are read from the car the
## first time a composer is made for it, after the car has applied its CarData.

const META := "handling_composer"
const KEYS := ["max_steering_angle", "max_torque"]

var car: Object
var _base := {}
var _factors := {}  ## key -> {source -> factor}


static func of(c: Object) -> HandlingComposer:
	if c.has_meta(META):
		return c.get_meta(META)
	var hc := HandlingComposer.new()
	hc.car = c
	for key in KEYS:
		var v = c.get(key)
		if v != null:
			hc._base[key] = float(v)
			hc._factors[key] = {}
	c.set_meta(META, hc)
	return hc


## Base value times every factor.
static func compose(base: float, factors: Dictionary) -> float:
	var v := base
	for f in factors.values():
		v *= float(f)
	return v


func base_value(key: String) -> float:
	return _base.get(key, 0.0)


func set_factor(key: String, source: String, factor: float) -> void:
	if not _base.has(key):
		return
	_factors[key][source] = factor
	car.set(key, compose(_base[key], _factors[key]))

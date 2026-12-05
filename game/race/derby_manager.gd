extends Node
## Crash Derby rules: one point per damaging hit dealt, last car running
## wins. A time limit ends a stalled derby; then the surviving car with the
## most points wins.

signal hit_scored(attacker: Node, points: int)
signal derby_over

const TIME_LIMIT := 240.0

var rm: RaceManager
var cars: Array = []
var player: Node
var points := {}  ## car -> int
var wreck_order: Array = []  ## cars in the order they were wrecked
var time_left := TIME_LIMIT
var over := false


func setup(manager: RaceManager, all_cars: Array, player_car: Node) -> void:
	rm = manager
	cars = all_cars
	player = player_car
	for c in cars:
		points[c] = 0
		var dm := DamageModel.of(c)
		if dm:
			dm.hit.connect(_on_hit.bind(c))
			dm.wrecked_changed.connect(func(w): if w: _on_wrecked(c))


func _on_hit(by: Object, _strength: float, added: float, victim: Node) -> void:
	if over or added <= 0.0:
		return
	var attacker := _owner_car(by)
	if attacker == null or attacker == victim or DamageModel.is_wrecked(attacker):
		return
	points[attacker] += 1
	hit_scored.emit(attacker, 1)


func _owner_car(obj: Object) -> Node:
	var n := obj as Node
	while n != null:
		if cars.has(n):
			return n
		n = n.get_parent()
	return null


func _on_wrecked(c: Node) -> void:
	if not wreck_order.has(c):
		wreck_order.append(c)
	if alive_count() <= 1:
		_end()


func alive_count() -> int:
	var n := 0
	for c in cars:
		if not DamageModel.is_wrecked(c):
			n += 1
	return n


func _physics_process(delta: float) -> void:
	if over or rm == null or not rm.is_racing():
		return
	time_left -= delta
	if time_left <= 0.0:
		_end()


func _end() -> void:
	if over:
		return
	over = true
	derby_over.emit()
	if rm:
		rm.finish_now()


## Derby order: survivors by points, then wrecked cars, last wrecked first.
func ranking() -> Array:
	var alive := cars.filter(func(c): return not DamageModel.is_wrecked(c))
	alive.sort_custom(func(a, b): return points[a] > points[b])
	var out := alive.duplicate()
	var wrecked := wreck_order.duplicate()
	wrecked.reverse()
	for c in wrecked:
		if not out.has(c):
			out.append(c)
	return out


func decorate_results(results: Array) -> Array:
	var by_name := {}
	for r in results:
		by_name[r["name"]] = r
	var out: Array = []
	var place := 1
	for c in ranking():
		var e := _entry_for(c)
		if e.is_empty() or not by_name.has(e["name"]):
			continue
		var r: Dictionary = by_name[e["name"]]
		r["place"] = place
		r["points"] = points[c]
		r["dnf"] = DamageModel.is_wrecked(c)
		out.append(r)
		place += 1
	return out


func _entry_for(c: Node) -> Dictionary:
	for e in rm.entries:
		if e["car"] == c:
			return e
	return {}


func hud_text() -> String:
	var mine: int = points.get(player, 0)
	var t := maxf(time_left, 0.0)
	return "POINTS %d     CARS LEFT %d     %d:%02d" % [mine, alive_count(), int(t) / 60, int(t) % 60]

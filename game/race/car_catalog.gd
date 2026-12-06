class_name CarCatalog
extends RefCounted
## Looks up drivable cars in the car roster, with the vehicle addon's demo
## car as a fallback for unknown ids.

const DEMO_ID := "demo_arcade"
const DEMO_SCENE := "res://addons/gevp/scenes/arcade_car.tscn"


## Car data resources for every car in the roster, in era order.
static func all_data() -> Array:
	var out: Array = []
	for id in CarRoster.ids():
		out.append(CarRoster.data(id))
	out.sort_custom(func(a, b): return a.era_year < b.era_year)
	return out


static func ids() -> Array[String]:
	var out: Array[String] = []
	for d in all_data():
		if d.id != DEMO_ID:
			out.append(d.id)
	if out.is_empty():
		out.append(DEMO_ID)
	return out


static func data_for(id: String) -> CarData:
	return CarRoster.data(id) if CarRoster.CARS.has(id) else null


static func display_name(id: String) -> String:
	var d := data_for(id)
	return d.display_name if d else "Test Car"


static func top_speed(id: String) -> float:
	var d := data_for(id)
	return float(d.top_speed_kmh) if d else 180.0


static func instantiate(id: String, paint_index: int = 0) -> RigidBody3D:
	var d := data_for(id)
	var path: String = d.scene_path if d and ResourceLoader.exists(d.scene_path) else DEMO_SCENE
	var car: RigidBody3D = load(path).instantiate()
	if d and car.get("paint_index") != null and d.paint_colors.size() > 0:
		car.set("paint_index", paint_index % d.paint_colors.size())
	return car


## Opponents for a race: a shuffled mix of the other cars (so every era shows up over
## time), repeating only when there are fewer cars than grid slots. A negative seed
## picks a new grid every race.
static func opponent_ids(player_id: String, count: int, seed: int = -1) -> Array[String]:
	return opponent_ids_from(ids(), player_id, count, seed)


static func opponent_ids_from(all_ids: Array[String], player_id: String, count: int, seed: int = -1) -> Array[String]:
	var pool: Array[String] = []
	for id in all_ids:
		if id != player_id and id != DEMO_ID:
			pool.append(id)
	if pool.is_empty():
		pool.append(player_id)
	var rng := RandomNumberGenerator.new()
	if seed >= 0:
		rng.seed = seed
	else:
		rng.randomize()
	for i in range(pool.size() - 1, 0, -1):  # Fisher-Yates with our own generator
		var j := rng.randi_range(0, i)
		var t := pool[i]
		pool[i] = pool[j]
		pool[j] = t
	var out: Array[String] = []
	while out.size() < count:
		out.append(pool[out.size() % pool.size()])
	return out

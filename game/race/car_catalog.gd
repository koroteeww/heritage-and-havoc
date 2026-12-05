class_name CarCatalog
extends RefCounted
## Looks up drivable cars. Reads the car roster when it exists and always
## offers the vehicle addon's demo car as a fallback.

const DEMO_ID := "demo_arcade"
const DEMO_SCENE := "res://addons/gevp/scenes/arcade_car.tscn"
const ROSTER := "res://cars/roster.gd"


static func _roster() -> Script:
	return load(ROSTER) if ResourceLoader.exists(ROSTER) else null


## Car data resources for every car in the roster, in roster order.
static func all_data() -> Array:
	var r := _roster()
	if r and r.has_method("all"):
		return r.all()
	return []


static func ids() -> Array[String]:
	var out: Array[String] = []
	for d in all_data():
		out.append(d.id)
	if out.is_empty():
		out.append(DEMO_ID)
	return out


static func data_for(id: String) -> Resource:
	for d in all_data():
		if d.id == id:
			return d
	return null


static func display_name(id: String) -> String:
	var d := data_for(id)
	return d.display_name if d else "Test Car"


static func top_speed(id: String) -> float:
	var d := data_for(id)
	return float(d.top_speed_kmh) if d else 180.0


static func instantiate(id: String) -> RigidBody3D:
	var d := data_for(id)
	var path: String = d.scene_path if d and ResourceLoader.exists(d.scene_path) else DEMO_SCENE
	return load(path).instantiate()


## Opponents for a race: the other cars first (a mixed-era grid), then repeats.
static func opponent_ids(player_id: String, count: int) -> Array[String]:
	var pool: Array[String] = []
	for id in ids():
		if id != player_id and id != DEMO_ID:
			pool.append(id)
	if pool.is_empty():
		pool.append(player_id)
	var out: Array[String] = []
	var i := 0
	while out.size() < count:
		out.append(pool[i % pool.size()])
		i += 1
	return out

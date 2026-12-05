class_name CarRoster
extends RefCounted
## Every drivable car by id. The GEVP demo car stays listed so the game runs before all
## Halden cars exist.

const CARS := {
	"demo_arcade": "res://cars/demo_arcade/car_data.tres",
	"c64_coupe": "res://cars/c64_coupe/car_data.tres",
}


static func ids() -> Array:
	return CARS.keys()


## The car's data, or null for an unknown id.
static func data(id: String) -> CarData:
	if not CARS.has(id):
		return null
	return load(CARS[id])


## A new, not yet added, instance of the car's scene.
static func instantiate(id: String) -> Vehicle:
	return (load(data(id).scene_path) as PackedScene).instantiate()

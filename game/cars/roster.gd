class_name CarRoster
extends RefCounted
## Every drivable car by id. The GEVP demo car stays listed so the game runs before all
## Halden cars exist.

const CARS := {
	"demo_arcade": "res://cars/demo_arcade/car_data.tres",
	"c64_coupe": "res://cars/c64_coupe/car_data.tres",
	"c85_transaxle": "res://cars/c85_transaxle/car_data.tres",
	"c89_coupe": "res://cars/c89_coupe/car_data.tres",
	"c95_coupe": "res://cars/c95_coupe/car_data.tres",
	"c95_turbo": "res://cars/c95_turbo/car_data.tres",
	"c19_coupe": "res://cars/c19_coupe/car_data.tres",
	"c73_targa": "res://cars/c73_targa/car_data.tres",
	"c55_spyder": "res://cars/c55_spyder/car_data.tres",
	"c98_coupe": "res://cars/c98_coupe/car_data.tres",
	"c08_coupe": "res://cars/c08_coupe/car_data.tres",
	"c16_crossover": "res://cars/c16_crossover/car_data.tres",
}


static func ids() -> Array:
	return CARS.keys()


static func data(id: String) -> CarData:
	return load(CARS[id])


## A new, not yet added, instance of the car's scene.
static func instantiate(id: String) -> Vehicle:
	return (load(data(id).scene_path) as PackedScene).instantiate()

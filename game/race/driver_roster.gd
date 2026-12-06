class_name DriverRoster
extends RefCounted
## The pool of invented rival drivers. Each has a three-letter country code,
## aggression and consistency from 0 to 1, and a preferred era as a year.
## Every name is made up for this game.

const ERA_WINDOW := 15  ## years either side of a car's era that count as a match

const DRIVERS := [
	{"name": "Ilse Marrevoort", "country": "NLD", "aggression": 0.55, "consistency": 0.85, "era": 1992},
	{"name": "Bruno Castellaro", "country": "ITA", "aggression": 0.85, "consistency": 0.45, "era": 1962},
	{"name": "Aurelien Crozat", "country": "FRA", "aggression": 0.4, "consistency": 0.75, "era": 1975},
	{"name": "Ryota Kanezaki", "country": "JPN", "aggression": 0.6, "consistency": 0.9, "era": 2008},
	{"name": "Sven Ahlqvist", "country": "SWE", "aggression": 0.3, "consistency": 0.8, "era": 1968},
	{"name": "Mateus Ferrage", "country": "BRA", "aggression": 0.8, "consistency": 0.55, "era": 1984},
	{"name": "Callum Ashdown", "country": "GBR", "aggression": 0.65, "consistency": 0.65, "era": 1958},
	{"name": "Wiktor Zalewicz", "country": "POL", "aggression": 0.7, "consistency": 0.6, "era": 2016},
	{"name": "Ines Valdecasas", "country": "ESP", "aggression": 0.45, "consistency": 0.9, "era": 1999},
	{"name": "Eero Halonen", "country": "FIN", "aggression": 0.5, "consistency": 0.7, "era": 1979},
	{"name": "Dieter Holzapfel", "country": "DEU", "aggression": 0.35, "consistency": 0.95, "era": 1955},
	{"name": "Rafael Montealto", "country": "ARG", "aggression": 0.9, "consistency": 0.4, "era": 1960},
	{"name": "Oisin Keaveney", "country": "IRL", "aggression": 0.6, "consistency": 0.5, "era": 1988},
	{"name": "Ondrej Vlasak", "country": "CZE", "aggression": 0.25, "consistency": 0.85, "era": 2021},
	{"name": "Annika Ronnevik", "country": "NOR", "aggression": 0.55, "consistency": 0.8, "era": 1971},
	{"name": "Grace Whitlow", "country": "AUS", "aggression": 0.75, "consistency": 0.7, "era": 2003},
	{"name": "Yusuf Demirkol", "country": "TUR", "aggression": 0.8, "consistency": 0.5, "era": 1995},
	{"name": "Kwame Ofori", "country": "GHA", "aggression": 0.45, "consistency": 0.75, "era": 2012},
]


## One driver per car era, in order. Names never repeat within one pick: each car
## gets a random unused driver whose preferred era is within ERA_WINDOW years of
## the car, or else the unused driver nearest in era. A negative seed picks a new
## field every time.
static func pick(car_eras: Array, seed: int = -1) -> Array:
	var rng := RandomNumberGenerator.new()
	if seed >= 0:
		rng.seed = seed
	else:
		rng.randomize()
	var pool := DRIVERS.duplicate()
	for i in range(pool.size() - 1, 0, -1):  # Fisher-Yates with our own generator
		var j := rng.randi_range(0, i)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	var out: Array = []
	var round := 0
	for era in car_eras:
		if pool.is_empty():  # more cars than drivers: start again with numbered names
			pool = DRIVERS.duplicate()
			round += 1
		var best := 0
		for i in pool.size():
			var gap := absi(int(pool[i]["era"]) - int(era))
			if gap <= ERA_WINDOW:
				best = i
				break
			if gap < absi(int(pool[best]["era"]) - int(era)):
				best = i
		var d: Dictionary = pool[best].duplicate()
		pool.remove_at(best)
		if round > 0:
			d["name"] = "%s %d" % [d["name"], round + 1]
		out.append(d)
	return out

class_name WorldData
extends RefCounted
## Static definitions for the floating isles: name, seed, sky and ground colours,
## water flag and resource weights. Pure data, safe to use in headless tests.

const ORDER: Array = ["home", "amber", "mistfall", "skyreach"]
const ISLANDS: Dictionary = {
	"home": {
		"name": "Verdant Home",
		"seed": 1337,
		"water": true,
		"desc": "Soft grass and quiet lakes. A good place to build.",
		"colors": {"sand": Color(0.80, 0.72, 0.52), "grass": Color(0.27, 0.56, 0.28), "rock": Color(0.48, 0.46, 0.44), "water": Color(0.12, 0.48, 0.68)},
		"sky": {"top": Color(0.25, 0.50, 0.86), "horizon": Color(0.72, 0.84, 0.95)},
		"weights": {"tree": 30, "rock": 18, "bush": 20, "fiber_plant": 22, "ore_rock": 10},
	},
	"amber": {
		"name": "Amber Highlands",
		"seed": 4242,
		"water": false,
		"desc": "Warm rocky highland. Rich in iron ore.",
		"colors": {"sand": Color(0.78, 0.60, 0.38), "grass": Color(0.66, 0.50, 0.25), "rock": Color(0.50, 0.38, 0.30), "water": Color(0.14, 0.42, 0.55)},
		"sky": {"top": Color(0.62, 0.42, 0.28), "horizon": Color(0.96, 0.78, 0.52)},
		"weights": {"tree": 14, "rock": 30, "bush": 8, "fiber_plant": 14, "ore_rock": 34},
	},
	"mistfall": {
		"name": "Mistfall Atoll",
		"seed": 9091,
		"water": true,
		"desc": "Rainy green atoll with many berries and trees.",
		"colors": {"sand": Color(0.68, 0.72, 0.66), "grass": Color(0.20, 0.50, 0.33), "rock": Color(0.40, 0.46, 0.50), "water": Color(0.10, 0.42, 0.55)},
		"sky": {"top": Color(0.42, 0.55, 0.64), "horizon": Color(0.82, 0.88, 0.90)},
		"weights": {"tree": 34, "rock": 10, "bush": 32, "fiber_plant": 18, "ore_rock": 6},
	},
	"skyreach": {
		"name": "Skyreach",
		"seed": 777,
		"water": false,
		"desc": "High rock island with ore and strong fiber plants.",
		"colors": {"sand": Color(0.72, 0.68, 0.60), "grass": Color(0.38, 0.60, 0.46), "rock": Color(0.50, 0.50, 0.55), "water": Color(0.16, 0.50, 0.66)},
		"sky": {"top": Color(0.30, 0.38, 0.70), "horizon": Color(0.80, 0.82, 0.95)},
		"weights": {"tree": 12, "rock": 28, "bush": 12, "fiber_plant": 26, "ore_rock": 22},
	},
}


static func has_island(island_id: String) -> bool:
	return ISLANDS.has(island_id)


static func get_island(island_id: String) -> Dictionary:
	return ISLANDS.get(island_id, ISLANDS["home"])


static func island_name(island_id: String) -> String:
	return str(get_island(island_id)["name"])


static func island_seed(island_id: String) -> int:
	return int(get_island(island_id)["seed"])


static func pick_weighted(weights: Dictionary, roll: float) -> String:
	## Picks a key by integer weight. roll is 0..1, so tests can force a result.
	var total: int = 0
	for key in weights:
		total += int(weights[key])
	if total <= 0:
		return ""
	var target: float = clampf(roll, 0.0, 0.999999) * float(total)
	var running: int = 0
	for key in weights:
		running += int(weights[key])
		if target < float(running):
			return str(key)
	return str(weights.keys()[weights.size() - 1])

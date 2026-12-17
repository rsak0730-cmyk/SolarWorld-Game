class_name ModelLibrary
extends RefCounted
## Loads the GLB models in res://assets/models/ and spawns instances.
## A missing model returns null, so callers can show a simple fallback.

const MODEL_DIR: String = "res://assets/models/"
const MODEL_NAMES: Array = [
	"tree", "rock", "ore_rock", "bush", "fiber_plant",
	"solar_panel", "wind_turbine", "battery", "farm_plot", "fence",
	"wheat_sprout", "wheat_crop",
	"workbench", "smelter", "mill", "oven",
	"sunfowl", "skydeer", "npc_mira", "npc_odo", "npc_sena", "npc_taro",
	"airship", "cottage", "greenhouse", "solar_lantern", "solar_flower",
	"solar_tree", "sun_bench", "solar_fountain",
]

static var _cache: Dictionary = {}


static func has_model(model_name: String) -> bool:
	return ResourceLoader.exists(MODEL_DIR + model_name + ".glb")


static func spawn(model_name: String) -> Node3D:
	if not _cache.has(model_name):
		var path: String = MODEL_DIR + model_name + ".glb"
		_cache[model_name] = load(path) if ResourceLoader.exists(path) else null
	var scene: PackedScene = _cache[model_name]
	if scene == null:
		return null
	return scene.instantiate() as Node3D

class_name Npc
extends RefCounted
## One villager: dialogue, one quest and barter trades.
## The quest progress is stored in Game and saved; the rest is static data.

const ORDER: Array = ["mira", "odo", "sena", "taro"]
const DEFS: Dictionary = {
	"mira": {
		"name": "Mira", "role": "Gardener", "island": "home", "x": 4.0, "z": -4.5, "model": "npc_mira",
		"greeting": "The soil here is kind. Will you help me grow the grove?",
		"active_text": "Five wood will fix my raised beds. Then the seeds are yours.",
		"done_text": "Look how green it grows. Thank you, friend.",
		"quest": {"title": "A Hand in the Soil", "need": {"wood": 5}, "reward": {"seed": 3, "berry": 2}},
		"trades": [{"give": {"berry": 3}, "get": {"seed": 2}}, {"give": {"plank": 2}, "get": {"fiber": 3}}],
	},
	"odo": {
		"name": "Odo", "role": "Airship Trader", "island": "amber", "x": -4.0, "z": -4.0, "model": "npc_odo",
		"greeting": "I carry goods from isle to isle in my little airship.",
		"active_text": "Bring me four iron ore. My forge is hungry.",
		"done_text": "Good ore! My forge sings again.",
		"quest": {"title": "Ore for the Forge", "need": {"ore": 4}, "reward": {"iron_ingot": 2, "plank": 2}},
		"trades": [{"give": {"wood": 5}, "get": {"stone": 4}}, {"give": {"egg": 2}, "get": {"bread": 1}}],
	},
	"sena": {
		"name": "Sena", "role": "Sky Fisher", "island": "mistfall", "x": 4.5, "z": -3.5, "model": "npc_sena",
		"greeting": "The mist hides the fish, but they still bite at dawn.",
		"active_text": "Bring me three river fish. I will trade you good rope fiber.",
		"done_text": "Fine catch! The atoll feeds us well.",
		"quest": {"title": "Fish for the Atoll", "need": {"fish": 3}, "reward": {"fiber": 4, "seed": 2}},
		"trades": [{"give": {"wheat": 2}, "get": {"fish": 1}}, {"give": {"berry": 4}, "get": {"flour": 1}}],
	},
	"taro": {
		"name": "Taro", "role": "Herder", "island": "skyreach", "x": -4.0, "z": -4.5, "model": "npc_taro",
		"greeting": "My skydeer love the high grass. Do you have fiber for them?",
		"active_text": "Feed my herd well: bring me six plant fiber.",
		"done_text": "The herd is happy. Take this bread for the road.",
		"quest": {"title": "Fiber for the Herd", "need": {"fiber": 6}, "reward": {"bread": 2, "egg": 2}},
		"trades": [{"give": {"milk": 2}, "get": {"bread": 1}}, {"give": {"stone": 4}, "get": {"fiber": 2}}],
	},
}

var id: String = "mira"
var island: String = "home"
var x: float = 0.0
var z: float = 0.0
var model: String = "npc_mira"
var quest_state: String = "new"  # "new", "active" or "done"


func _init(npc_id: String = "mira", state: String = "new") -> void:
	id = npc_id if DEFS.has(npc_id) else "mira"
	var d: Dictionary = DEFS[id]
	island = str(d["island"])
	x = float(d["x"])
	z = float(d["z"])
	model = str(d["model"])
	quest_state = state if state in ["new", "active", "done"] else "new"


func display_name() -> String:
	return str(DEFS[id]["name"])


func role() -> String:
	return str(DEFS[id]["role"])


func greeting() -> String:
	return str(DEFS[id]["greeting"])


func quest() -> Dictionary:
	return DEFS[id]["quest"]


func quest_title() -> String:
	return str(quest().get("title", ""))


func trades() -> Array:
	return DEFS[id]["trades"]


func dialogue_text() -> String:
	var d: Dictionary = DEFS[id]
	match quest_state:
		"active":
			return str(d["active_text"])
		"done":
			return str(d["done_text"])
	return str(d["greeting"])

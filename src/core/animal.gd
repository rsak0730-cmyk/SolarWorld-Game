class_name Animal
extends RefCounted
## One farm animal. Pure logic: it wanders near its home point, gets hungry,
## and makes a product when it has eaten enough. Saved as plain data.

const KINDS: Dictionary = {
	"sunfowl": {"name": "Sunfowl", "product": "egg", "feed": ["fiber", "berry", "wheat"], "speed": 1.1, "radius": 9.0, "model": "sunfowl", "size": 0.6, "produce_time": 45.0},
	"skydeer": {"name": "Skydeer", "product": "milk", "feed": ["fiber", "wheat"], "speed": 1.7, "radius": 12.0, "model": "skydeer", "size": 0.8, "produce_time": 70.0},
}
const HUNGER_PER_SEC: float = 0.25
const FED_HUNGER: float = 70.0
const FEED_VALUE: float = 35.0

var kind: String = "sunfowl"
var island: String = "home"
var home_x: float = 0.0
var home_z: float = 0.0
var x: float = 0.0
var z: float = 0.0
var angle: float = 0.0
var hunger: float = 50.0
var produce_timer: float = 0.0
var product_ready: bool = false
var _move_timer: float = 0.0


func _init(animal_kind: String = "sunfowl", island_id: String = "home", px: float = 0.0, pz: float = 0.0, rng: RandomNumberGenerator = null) -> void:
	kind = animal_kind if KINDS.has(animal_kind) else "sunfowl"
	island = island_id
	home_x = px
	home_z = pz
	x = px
	z = pz
	if rng != null:
		angle = rng.randf() * TAU
		_move_timer = rng.randf_range(0.5, 2.5)
		hunger = rng.randf_range(40.0, 70.0)


func info() -> Dictionary:
	return KINDS[kind]


func display_name() -> String:
	return str(KINDS[kind]["name"])


func product_id() -> String:
	return str(KINDS[kind]["product"])


func wants_food(item_id: String) -> bool:
	return (KINDS[kind]["feed"] as Array).has(item_id)


func feed(item_id: String) -> bool:
	## Feeds the animal one item it likes. Returns false for other items.
	if not wants_food(item_id):
		return false
	hunger = minf(100.0, hunger + FEED_VALUE)
	return true


func can_produce() -> bool:
	return hunger >= FED_HUNGER


func tick(delta: float, rng: RandomNumberGenerator) -> void:
	var inf: Dictionary = KINDS[kind]
	hunger = maxf(0.0, hunger - HUNGER_PER_SEC * delta)
	if can_produce() and not product_ready:
		produce_timer += delta
		if produce_timer >= float(inf["produce_time"]):
			produce_timer = float(inf["produce_time"])
			product_ready = true
	_move_timer -= delta
	if _move_timer <= 0.0:
		_move_timer = rng.randf_range(1.5, 4.0)
		var hx: float = x - home_x
		var hz: float = z - home_z
		var hd: float = sqrt(hx * hx + hz * hz)
		if hd > float(inf["radius"]) * 0.85:
			angle = atan2(-hx, -hz)
		else:
			angle += rng.randf_range(-1.4, 1.4)
	var speed: float = float(inf["speed"])
	x += sin(angle) * speed * delta
	z += cos(angle) * speed * delta
	# Hard limit so animals never walk off the island.
	var ox: float = x - home_x
	var oz: float = z - home_z
	var d: float = sqrt(ox * ox + oz * oz)
	var limit: float = float(inf["radius"])
	if d > limit:
		x = home_x + ox / d * limit
		z = home_z + oz / d * limit
		angle = atan2(-ox, -oz)


func collect() -> Dictionary:
	## Takes the ready product. Returns {} when there is nothing to collect.
	if not product_ready:
		return {}
	product_ready = false
	produce_timer = 0.0
	hunger = maxf(0.0, hunger - 15.0)
	return {product_id(): 1}


func to_dict() -> Dictionary:
	return {
		"kind": kind, "island": island, "home_x": home_x, "home_z": home_z,
		"x": x, "z": z, "angle": angle, "hunger": hunger,
		"produce_timer": produce_timer, "product_ready": product_ready,
	}


func from_dict(d: Dictionary) -> void:
	var k: String = str(d.get("kind", "sunfowl"))
	kind = k if KINDS.has(k) else "sunfowl"
	island = str(d.get("island", "home"))
	home_x = float(d.get("home_x", 0.0))
	home_z = float(d.get("home_z", 0.0))
	x = float(d.get("x", home_x))
	z = float(d.get("z", home_z))
	angle = float(d.get("angle", 0.0))
	hunger = clampf(float(d.get("hunger", 50.0)), 0.0, 100.0)
	produce_timer = maxf(0.0, float(d.get("produce_timer", 0.0)))
	product_ready = bool(d.get("product_ready", false))

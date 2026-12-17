extends Node
## Autoload "Game": owns all persistent gameplay state and drives simulation.

signal inventory_changed
signal state_changed
signal toast(text: String)
signal dialogue_opened(npc_index: int)
signal dialogue_closed

const DAY_LENGTH: float = 600.0
const START_ITEMS: Dictionary = {"wood": 10, "stone": 6, "fiber": 4, "berry": 3, "seed": 4}
const BUILD_ITEMS: Dictionary = {
	"solar_panel": "solar", "wind_turbine": "wind", "battery": "battery", "farm_plot": "farm", "fence": "fence",
}
const ANIMALS_PER_ISLAND: Dictionary = {"sunfowl": 3, "skydeer": 2}
const FISH_SUCCESS_ROLL: float = 0.65
const FISH_MISS_ROLL: float = 0.85
const FOOD_VALUES: Dictionary = {"bread": 40.0, "milk": 25.0, "fish": 25.0, "egg": 20.0, "berry": 15.0}

var inventory: Inventory = Inventory.new()
var day: int = 1
var time_of_day: float = 8.0  # hours, 0..24
var raining: bool = false
var wind: float = 0.4
var hunger: float = 100.0
var unlocked_stations: Array = ["hand", "workbench"]
var buildings: Array = []  # [{type, pos:[x,y,z], island}]
var farm_plots: Array = []  # Simulation.FarmPlot
var machines: Array = []   # Simulation.Machine
var energy: Simulation.EnergyNetwork = Simulation.EnergyNetwork.new()
var discovered: Dictionary = {}
var current_island: String = "home"
var animals: Array = []  # Animal
var npcs: Array = []     # Npc
var player_pos: Array = [0.0, 6.0, 0.0]
var player_yaw: float = 0.0
var first_person: bool = false
var open_npc: int = -1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _fish_cooldown: float = 0.0


func _ready() -> void:
	if not inventory.changed.is_connected(_on_inventory_changed):
		inventory.changed.connect(_on_inventory_changed)


func _on_inventory_changed() -> void:
	inventory_changed.emit()
	state_changed.emit()


func _sfx(sound: String) -> void:
	## Plays a sound when the Audio autoload is present (not in headless tests).
	if not is_inside_tree():
		return
	var a: Node = get_node_or_null("/root/Audio")
	if a != null and a.has_method("play"):
		a.play(sound)


func new_game() -> void:
	inventory.clear()
	for id in START_ITEMS:
		inventory.add(str(id), int(START_ITEMS[id]))
	day = 1
	time_of_day = 8.0
	raining = false
	wind = 0.4
	hunger = 100.0
	buildings.clear()
	farm_plots.clear()
	machines.clear()
	energy = Simulation.EnergyNetwork.new()
	discovered = {}
	for id in WorldData.ORDER:
		discovered[str(id)] = str(id) == "home"
	current_island = "home"
	player_pos = [0.0, 6.0, 0.0]
	player_yaw = 0.0
	first_person = false
	open_npc = -1
	_fish_cooldown = 0.0
	_rng.seed = 20261217
	_spawn_life()
	SaveSystem.delete_save()
	state_changed.emit()


func _spawn_animals() -> void:
	animals.clear()
	for isl in WorldData.ORDER:
		var index: int = 0
		for kind in ANIMALS_PER_ISLAND:
			for i in int(ANIMALS_PER_ISLAND[kind]):
				var a: float = float(index) * 2.399 + (0.7 if str(kind) == "skydeer" else 0.0)
				var r: float = 7.0 + float(index % 5) * 2.2
				animals.append(Animal.new(str(kind), str(isl), cos(a) * r, sin(a) * r, _rng))
				index += 1


func _spawn_life() -> void:
	_spawn_animals()
	npcs.clear()
	for id in Npc.ORDER:
		npcs.append(Npc.new(str(id)))


func daylight() -> float:
	## 0 at night, 1 at noon. Smooth curve over the 24h day.
	var t: float = time_of_day
	if t < 5.0 or t > 21.0:
		return 0.0
	return clampf(sin((t - 5.0) / 16.0 * PI), 0.0, 1.0)


func advance_time(delta: float) -> void:
	time_of_day += delta * 24.0 / DAY_LENGTH
	if time_of_day >= 24.0:
		time_of_day -= 24.0
		day += 1
	# Weather changes about twice a day.
	wind = clampf(wind + sin(float(day) * 1.7 + time_of_day * 0.3) * delta * 0.02, 0.1, 1.0)
	var want_rain: bool = fposmod(float(day) * 7.31 + floorf(time_of_day / 6.0), 5.0) < 1.0
	raining = want_rain


func tick(delta: float) -> void:
	advance_time(delta)
	var dem: float = 0.0
	for m in machines:
		if m.can_run():
			dem += m.POWER_DRAW
	var served: float = 0.0
	if dem > 0.0:
		served = energy.tick(delta, daylight(), wind, dem)
	else:
		energy.tick(delta, daylight(), wind, 0.0)
	for m in machines:
		m.tick(delta, served if m.can_run() else 0.0)
	for p in farm_plots:
		p.tick(delta, raining)
	for a in animals:
		a.tick(delta, _rng)
	_fish_cooldown = maxf(0.0, _fish_cooldown - delta)
	hunger = maxf(0.0, hunger - delta * 0.05)


func craft(recipe_id: String) -> bool:
	if not ItemDB.RECIPES.has(recipe_id):
		return false
	var r: Dictionary = ItemDB.RECIPES[recipe_id]
	if not unlocked_stations.has(r["station"]):
		toast.emit("Need a " + str(r["station"]))
		return false
	if not inventory.remove_all(r["input"]):
		toast.emit("Not enough materials")
		return false
	for id in r["output"]:
		inventory.add(id, int(r["output"][id]))
	toast.emit("Crafted " + ItemDB.item_name(r["output"].keys()[0]))
	return true


func place_building(type: String, pos: Vector3) -> bool:
	if not BUILD_ITEMS.has(type):
		return false
	if not inventory.remove(type, 1):
		toast.emit("No " + ItemDB.item_name(type) + " in inventory")
		return false
	buildings.append({"type": type, "pos": [pos.x, pos.y, pos.z], "island": current_island})
	match BUILD_ITEMS[type]:
		"solar":
			energy.add_solar()
		"wind":
			energy.add_wind()
		"battery":
			energy.add_battery()
		"farm":
			farm_plots.append(Simulation.FarmPlot.new())
	_sfx("place")
	toast.emit("Placed " + ItemDB.item_name(type))
	state_changed.emit()
	return true


func plant_nearest() -> bool:
	if farm_plots.is_empty():
		toast.emit("Place a farm plot first")
		return false
	if inventory.count("seed") < 1:
		toast.emit("No seeds")
		return false
	for p in farm_plots:
		if p.crop == "":
			if p.plant("wheat"):
				inventory.remove("seed", 1)
				toast.emit("Planted wheat")
				return true
	toast.emit("No empty farm plot")
	return false


func harvest_all() -> int:
	var got: int = 0
	for p in farm_plots:
		if p.ready:
			var out: Dictionary = p.harvest()
			for id in out:
				inventory.add(id, int(out[id]))
				got += int(out[id])
		elif p.crop != "":
			p.water_plot(1.0)
	if got > 0:
		_sfx("gather")
		toast.emit("Harvested " + str(got) + " items")
	else:
		toast.emit("Nothing ripe. Watered growing crops.")
	return got


func machine_load(kind: String) -> bool:
	for m in machines:
		if m.kind == kind and m.load_item("wheat", 1) > 0:
			return true
	return false


func machine_collect_all() -> void:
	for m in machines:
		for id in m.buffer_out.keys():
			var n: int = m.collect(id, int(m.buffer_out[id]))
			if n > 0:
				inventory.add(id, n)


func add_machine(kind: String) -> void:
	machines.append(Simulation.Machine.new(kind))
	toast.emit("Built " + kind)


func eat_best_food() -> bool:
	for id in FOOD_VALUES:
		if inventory.remove(str(id), 1):
			hunger = minf(100.0, hunger + float(FOOD_VALUES[id]))
			toast.emit("Ate " + ItemDB.item_name(str(id)))
			return true
	toast.emit("No food")
	return false


# --- Travel between islands -------------------------------------------------

func travel_to(island_id: String) -> bool:
	## Airship travel. Every isle is open; visiting marks it as discovered.
	if not WorldData.has_island(island_id):
		return false
	if island_id == current_island:
		toast.emit("You are already on " + WorldData.island_name(island_id))
		return false
	current_island = island_id
	discovered[island_id] = true
	player_pos = [0.0, 6.0, 0.0]
	player_yaw = 0.0
	close_dialogue()
	toast.emit("Airship arrived at " + WorldData.island_name(island_id))
	state_changed.emit()
	return true


func island_progress() -> float:
	## Share of islands visited so far, 0..1.
	var seen: int = 0
	for id in WorldData.ORDER:
		if bool(discovered.get(str(id), false)):
			seen += 1
	return float(seen) / float(WorldData.ORDER.size())


# --- Animals ----------------------------------------------------------------

func animals_on(island_id: String) -> Array:
	var out: Array = []
	for i in animals.size():
		if animals[i].island == island_id:
			out.append(i)
	return out


func interact_animal(index: int) -> String:
	## Collects a product if ready, otherwise feeds the animal one item.
	## Returns "collected", "fed", "no_food", "full" or "".
	if index < 0 or index >= animals.size():
		return ""
	var a: Animal = animals[index]
	if a.product_ready:
		var got: Dictionary = a.collect()
		for id in got:
			var added: int = inventory.add(str(id), int(got[id]))
			if added > 0:
				toast.emit("+%d %s" % [added, ItemDB.item_name(str(id))])
		state_changed.emit()
		return "collected"
	var food: String = ""
	var names: Array = []
	for id in a.info()["feed"]:
		names.append(ItemDB.item_name(str(id)))
		if food == "" and inventory.count(str(id)) > 0:
			food = str(id)
	if food == "":
		toast.emit("%s is hungry. Bring %s." % [a.display_name(), " or ".join(names)])
		return "no_food"
	if a.hunger >= 95.0:
		toast.emit("%s is not hungry right now" % a.display_name())
		return "full"
	if inventory.remove(food, 1) and a.feed(food):
		toast.emit("Fed %s with %s" % [a.display_name(), ItemDB.item_name(food)])
		state_changed.emit()
		return "fed"
	return ""


# --- NPCs, quests and trading -----------------------------------------------

func npcs_on(island_id: String) -> Array:
	var out: Array = []
	for i in npcs.size():
		if npcs[i].island == island_id:
			out.append(i)
	return out


func npc_index_of(npc_id: String) -> int:
	for i in npcs.size():
		if npcs[i].id == npc_id:
			return i
	return -1


func open_dialogue(npc_index: int) -> bool:
	if npc_index < 0 or npc_index >= npcs.size():
		return false
	open_npc = npc_index
	dialogue_opened.emit(npc_index)
	return true


func close_dialogue() -> void:
	if open_npc != -1:
		open_npc = -1
		dialogue_closed.emit()


func npc_accept_quest(npc_index: int) -> bool:
	if npc_index < 0 or npc_index >= npcs.size():
		return false
	var npc: Npc = npcs[npc_index]
	if npc.quest_state != "new":
		return false
	npc.quest_state = "active"
	toast.emit("Quest started: " + npc.quest_title())
	state_changed.emit()
	return true


func npc_can_complete(npc_index: int) -> bool:
	if npc_index < 0 or npc_index >= npcs.size():
		return false
	var npc: Npc = npcs[npc_index]
	return npc.quest_state == "active" and inventory.has_all(npc.quest()["need"])


func npc_complete_quest(npc_index: int) -> bool:
	if not npc_can_complete(npc_index):
		return false
	var npc: Npc = npcs[npc_index]
	if not inventory.remove_all(npc.quest()["need"]):
		return false
	for id in npc.quest()["reward"]:
		inventory.add(str(id), int(npc.quest()["reward"][id]))
	npc.quest_state = "done"
	_sfx("success")
	toast.emit("Quest complete: " + npc.quest_title())
	state_changed.emit()
	return true


func npc_trade(npc_index: int, offer_index: int) -> bool:
	if npc_index < 0 or npc_index >= npcs.size():
		return false
	var npc: Npc = npcs[npc_index]
	var offers: Array = npc.trades()
	if offer_index < 0 or offer_index >= offers.size():
		return false
	var offer: Dictionary = offers[offer_index]
	if not inventory.remove_all(offer["give"]):
		toast.emit("Not enough items for this trade")
		return false
	for id in offer["get"]:
		inventory.add(str(id), int(offer["get"][id]))
	toast.emit("Traded with " + npc.display_name())
	state_changed.emit()
	return true


# --- Fishing ----------------------------------------------------------------

func try_fish(roll: float = -1.0) -> String:
	## One fishing attempt. roll is 0..1 for tests; negative uses the game RNG.
	## Returns "fish", "miss", "nothing" or "wait".
	if _fish_cooldown > 0.0:
		toast.emit("Wait a moment for a bite")
		return "wait"
	var r: float = roll if roll >= 0.0 else _rng.randf()
	if r < FISH_SUCCESS_ROLL:
		var added: int = inventory.add("fish", 1)
		_fish_cooldown = 4.0
		_sfx("gather")
		toast.emit("+%d %s" % [added, ItemDB.item_name("fish")])
		state_changed.emit()
		return "fish"
	if r < FISH_MISS_ROLL:
		_fish_cooldown = 2.0
		toast.emit("The fish got away")
		return "miss"
	_fish_cooldown = 2.0
	toast.emit("Nothing is biting here")
	return "nothing"


# --- Save and load ----------------------------------------------------------

func save_game() -> bool:
	return SaveSystem.save_data(to_dict())


func load_game() -> bool:
	var d: Dictionary = SaveSystem.load_data()
	if d.is_empty():
		toast.emit("No valid save found")
		return false
	from_dict(d)
	toast.emit("Game loaded")
	return true


func to_dict() -> Dictionary:
	var plots: Array = []
	for p in farm_plots:
		plots.append(p.to_dict())
	var mach: Array = []
	for m in machines:
		mach.append(m.to_dict())
	var herd: Array = []
	for a in animals:
		herd.append(a.to_dict())
	var npc_states: Dictionary = {}
	for n in npcs:
		npc_states[n.id] = n.quest_state
	return {
		"inventory": inventory.to_dict(),
		"day": day,
		"time_of_day": time_of_day,
		"hunger": hunger,
		"unlocked_stations": unlocked_stations.duplicate(),
		"buildings": buildings.duplicate(true),
		"farm_plots": plots,
		"machines": mach,
		"energy": energy.to_dict(),
		"discovered": discovered.duplicate(true),
		"current_island": current_island,
		"animals": herd,
		"npcs": npc_states,
		"player": {"pos": player_pos.duplicate(), "yaw": player_yaw, "first_person": first_person},
		"weather": {"raining": raining, "wind": wind},
	}


func from_dict(d: Dictionary) -> void:
	inventory.from_dict(d.get("inventory", {}))
	day = int(d.get("day", 1))
	time_of_day = float(d.get("time_of_day", 8.0))
	hunger = float(d.get("hunger", 100.0))
	unlocked_stations = d.get("unlocked_stations", ["hand", "workbench"]).duplicate()
	buildings = d.get("buildings", []).duplicate(true)
	farm_plots.clear()
	for p in d.get("farm_plots", []):
		var plot: Simulation.FarmPlot = Simulation.FarmPlot.new()
		plot.from_dict(p)
		farm_plots.append(plot)
	machines.clear()
	for m in d.get("machines", []):
		var mach: Simulation.Machine = Simulation.Machine.new()
		mach.from_dict(m)
		machines.append(mach)
	energy = Simulation.EnergyNetwork.new()
	energy.from_dict(d.get("energy", {}))
	discovered = d.get("discovered", {}).duplicate(true)
	discovered["home"] = true
	for id in WorldData.ORDER:
		if not discovered.has(str(id)):
			discovered[str(id)] = false
	var isl: String = str(d.get("current_island", "home"))
	current_island = isl if WorldData.has_island(isl) else "home"
	animals.clear()
	for a in d.get("animals", []):
		var an: Animal = Animal.new()
		an.from_dict(a)
		animals.append(an)
	if animals.is_empty():
		# Older saves had no herds: start them now.
		_spawn_animals()
	var states: Dictionary = d.get("npcs", {})
	npcs.clear()
	for id in Npc.ORDER:
		npcs.append(Npc.new(str(id), str(states.get(str(id), "new"))))
	open_npc = -1
	_fish_cooldown = 0.0
	var pl: Dictionary = d.get("player", {})
	player_pos = pl.get("pos", [0.0, 6.0, 0.0]).duplicate()
	player_yaw = float(pl.get("yaw", 0.0))
	first_person = bool(pl.get("first_person", false))
	var w: Dictionary = d.get("weather", {})
	raining = bool(w.get("raining", false))
	wind = float(w.get("wind", 0.4))
	state_changed.emit()
	inventory_changed.emit()

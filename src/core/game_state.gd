extends Node
## Autoload "Game": owns all persistent gameplay state and drives simulation.

signal inventory_changed
signal state_changed
signal toast(text: String)

const DAY_LENGTH: float = 600.0
const START_ITEMS: Dictionary = {"wood": 10, "stone": 6, "fiber": 4, "berry": 3, "seed": 4}
const BUILD_ITEMS: Dictionary = {
	"solar_panel": "solar", "wind_turbine": "wind", "battery": "battery", "farm_plot": "farm", "fence": "fence",
}

var inventory: Inventory = Inventory.new()
var day: int = 1
var time_of_day: float = 8.0  # hours, 0..24
var raining: bool = false
var wind: float = 0.4
var hunger: float = 100.0
var unlocked_stations: Array = ["hand", "workbench"]
var buildings: Array = []  # [{type, pos:[x,y,z]}]
var farm_plots: Array = []  # Simulation.FarmPlot
var machines: Array = []   # Simulation.Machine
var energy: Simulation.EnergyNetwork = Simulation.EnergyNetwork.new()
var discovered: Dictionary = {}
var player_pos: Array = [0.0, 6.0, 0.0]
var player_yaw: float = 0.0
var first_person: bool = false


func _ready() -> void:
	if not inventory.changed.is_connected(_on_inventory_changed):
		inventory.changed.connect(_on_inventory_changed)


func _on_inventory_changed() -> void:
	inventory_changed.emit()
	state_changed.emit()


func new_game() -> void:
	inventory.clear()
	inventory.add("wood", int(START_ITEMS["wood"]))
	inventory.add("stone", int(START_ITEMS["stone"]))
	inventory.add("fiber", int(START_ITEMS["fiber"]))
	inventory.add("berry", int(START_ITEMS["berry"]))
	inventory.add("seed", int(START_ITEMS["seed"]))
	day = 1
	time_of_day = 8.0
	raining = false
	wind = 0.4
	hunger = 100.0
	buildings.clear()
	farm_plots.clear()
	machines.clear()
	energy = Simulation.EnergyNetwork.new()
	discovered = {"home": true}
	player_pos = [0.0, 6.0, 0.0]
	player_yaw = 0.0
	SaveSystem.delete_save()
	state_changed.emit()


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
	buildings.append({"type": type, "pos": [pos.x, pos.y, pos.z]})
	match BUILD_ITEMS[type]:
		"solar":
			energy.add_solar()
		"wind":
			energy.add_wind()
		"battery":
			energy.add_battery()
		"farm":
			farm_plots.append(Simulation.FarmPlot.new())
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
	for id in ["bread", "fish", "berry"]:
		if inventory.remove(id, 1):
			hunger = minf(100.0, hunger + (40.0 if id == "bread" else 15.0))
			toast.emit("Ate " + ItemDB.item_name(id))
			return true
	toast.emit("No food")
	return false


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
	discovered = d.get("discovered", {"home": true}).duplicate(true)
	var pl: Dictionary = d.get("player", {})
	player_pos = pl.get("pos", [0.0, 6.0, 0.0]).duplicate()
	player_yaw = float(pl.get("yaw", 0.0))
	first_person = bool(pl.get("first_person", false))
	var w: Dictionary = d.get("weather", {})
	raining = bool(w.get("raining", false))
	wind = float(w.get("wind", 0.4))
	state_changed.emit()
	inventory_changed.emit()

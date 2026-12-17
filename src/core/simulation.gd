class_name Simulation
extends RefCounted
## Pure gameplay simulation: farming, renewable energy and automation.
## Every rule lives here, so it can be tested headlessly and saved as plain data.


class FarmPlot:
	extends RefCounted
	var soil: String = "loam"
	var crop: String = ""
	var growth: float = 0.0
	var water: float = 0.0
	var ready: bool = false
	const GROW_TIME: float = 60.0
	const CROPS: Dictionary = {
		"wheat": {"seed": "seed", "yield": {"wheat": 2}, "water_use": 0.012},
	}

	func plant(crop_id: String) -> bool:
		if crop != "" or not CROPS.has(crop_id):
			return false
		crop = crop_id
		growth = 0.0
		ready = false
		return true

	func water_plot(amount: float) -> void:
		water = clampf(water + amount, 0.0, 1.0)

	func tick(delta: float, raining: bool) -> void:
		if raining:
			water_plot(0.01 * delta)
		if crop == "":
			return
		var need: float = float(CROPS[crop]["water_use"])
		var drink: float = min(water, need * delta)
		water -= drink
		# Growth is driven by real time and water, not by animation.
		if drink >= need * delta and water > 0.0:
			growth = minf(1.0, growth + delta / GROW_TIME)
		if growth >= 1.0 and not ready:
			ready = true

	func harvest() -> Dictionary:
		if crop == "" or not ready:
			return {}
		var out: Dictionary = CROPS[crop]["yield"].duplicate(true)
		crop = ""
		growth = 0.0
		ready = false
		return out

	func to_dict() -> Dictionary:
		return {"soil": soil, "crop": crop, "growth": growth, "water": water, "ready": ready}

	func from_dict(d: Dictionary) -> void:
		soil = str(d.get("soil", "loam"))
		crop = str(d.get("crop", ""))
		growth = clampf(float(d.get("growth", 0.0)), 0.0, 1.0)
		water = clampf(float(d.get("water", 0.0)), 0.0, 1.0)
		ready = bool(d.get("ready", false))


class EnergyNetwork:
	extends RefCounted
	## A simple power grid: producers charge batteries, machines draw from them.
	var solar_count: int = 0
	var wind_count: int = 0
	var battery_capacity: float = 0.0
	var stored: float = 0.0
	var generated_last: float = 0.0
	var consumed_last: float = 0.0
	const SOLAR_OUTPUT: float = 4.0
	const WIND_OUTPUT: float = 3.0

	func add_solar() -> void:
		solar_count += 1

	func add_wind() -> void:
		wind_count += 1

	func add_battery() -> void:
		battery_capacity += 20.0

	func potential(daylight: float, wind: float) -> float:
		## daylight: 0..1 (0 is night), wind: 0..1.
		return solar_count * SOLAR_OUTPUT * clampf(daylight, 0.0, 1.0) + wind_count * WIND_OUTPUT * clampf(wind, 0.0, 1.0)

	func tick(delta: float, daylight: float, wind: float, demand: float) -> float:
		## Returns the fraction of demand that was actually served (0..1).
		var made: float = potential(daylight, wind) * delta
		generated_last = made
		var available: float = stored + made
		var want: float = maxf(0.0, demand * delta)
		var used: float = minf(want, available)
		consumed_last = used
		stored = clampf(available - used, 0.0, battery_capacity)
		return 0.0 if want <= 0.0 else used / want

	func to_dict() -> Dictionary:
		return {"solar": solar_count, "wind": wind_count, "battery_capacity": battery_capacity, "stored": stored}

	func from_dict(d: Dictionary) -> void:
		solar_count = int(d.get("solar", 0))
		wind_count = int(d.get("wind", 0))
		battery_capacity = float(d.get("battery_capacity", 0.0))
		stored = clampf(float(d.get("stored", 0.0)), 0.0, battery_capacity)


class Machine:
	extends RefCounted
	## Converts input items into output items. Needs power and real time.
	## Consumes inputs only as it makes progress, so it cannot create items.
	var kind: String = "mill"
	var recipe: String = "flour"
	var buffer_in: Dictionary = {}
	var buffer_out: Dictionary = {}
	var progress: float = 0.0
	const CYCLE_TIME: float = 8.0
	const POWER_DRAW: float = 2.0
	const BUFFER_LIMIT: int = 10
	const KINDS: Dictionary = {
		"mill": "flour",
		"smelter": "iron_ingot",
		"oven": "bread",
	}

	func _init(machine_kind: String = "mill") -> void:
		kind = machine_kind
		recipe = str(KINDS.get(kind, "flour"))

	func load_item(item_id: String, amount: int) -> int:
		if amount <= 0:
			return 0
		var used: int = 0
		for id in ItemDB.RECIPES[recipe]["input"]:
			if id == item_id:
				var have: int = int(buffer_in.get(id, 0))
				used = min(amount, BUFFER_LIMIT - have)
				if used > 0:
					buffer_in[id] = have + used
		return used

	func can_run() -> bool:
		var need: Dictionary = ItemDB.RECIPES[recipe]["input"]
		for id in need:
			if int(buffer_in.get(id, 0)) < int(need[id]):
				return false
		for id in ItemDB.RECIPES[recipe]["output"]:
			if int(buffer_out.get(id, 0)) >= BUFFER_LIMIT:
				return false
		return true

	func tick(delta: float, energy_fraction: float) -> void:
		if energy_fraction <= 0.0:
			return
		if not can_run():
			progress = minf(progress, 0.0)
			return
		progress += delta * energy_fraction / CYCLE_TIME
		while progress >= 1.0 and can_run():
			progress -= 1.0
			var need: Dictionary = ItemDB.RECIPES[recipe]["input"]
			for id in need:
				buffer_in[id] = int(buffer_in[id]) - int(need[id])
				if int(buffer_in[id]) <= 0:
					buffer_in.erase(id)
			for id in ItemDB.RECIPES[recipe]["output"]:
				buffer_out[id] = int(buffer_out.get(id, 0)) + int(ItemDB.RECIPES[recipe]["output"][id])

	func collect(item_id: String, amount: int) -> int:
		var have: int = int(buffer_out.get(item_id, 0))
		var take: int = min(amount, have)
		if take > 0:
			if take == have:
				buffer_out.erase(item_id)
			else:
				buffer_out[item_id] = have - take
		return take

	func to_dict() -> Dictionary:
		return {"kind": kind, "buffer_in": buffer_in.duplicate(true), "buffer_out": buffer_out.duplicate(true), "progress": progress}

	func from_dict(d: Dictionary) -> void:
		kind = str(d.get("kind", "mill"))
		recipe = str(KINDS.get(kind, "flour"))
		buffer_in = d.get("buffer_in", {}).duplicate(true)
		buffer_out = d.get("buffer_out", {}).duplicate(true)
		progress = float(d.get("progress", 0.0))

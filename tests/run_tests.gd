extends SceneTree
## Headless test suite. Run: godot --headless --path . -s res://tests/run_tests.gd

var passed: int = 0
var failed: int = 0

const GameStateScript: GDScript = preload("res://src/core/game_state.gd")


func _initialize() -> void:
	test_inventory()
	test_crafting()
	test_farming()
	test_energy()
	test_machine()
	test_building()
	test_save_load()
	test_backup_and_migration()
	test_gameplay_integration()
	test_models()
	test_building_view()
	print("\n=== RESULT: %d passed, %d failed ===" % [passed, failed])
	quit(0 if failed == 0 else 1)


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + label)
	else:
		failed += 1
		print("FAIL: " + label)


func new_game_state():
	var gs = GameStateScript.new()
	root.add_child(gs)
	gs.new_game()
	return gs


func test_inventory() -> void:
	var inv: Inventory = Inventory.new()
	check(inv.add("wood", 5) == 5, "inventory: add wood")
	check(inv.count("wood") == 5, "inventory: count wood")
	check(not inv.remove("wood", 6), "inventory: cannot remove more than owned")
	check(inv.count("wood") == 5, "inventory: failed remove keeps items")
	check(inv.remove("wood", 3) and inv.count("wood") == 2, "inventory: remove valid amount")
	check(inv.add("unknown_item", 4) == 0, "inventory: unknown item rejected")
	inv.add("stone", 500)
	check(inv.total_count() == Inventory.DEFAULT_CAPACITY, "inventory: capacity limit stops overflow")
	check(not inv.remove("wood", 0), "inventory: zero remove is rejected")
	var restored: Inventory = Inventory.new()
	restored.from_dict(inv.to_dict())
	check(restored.all_items() == inv.all_items(), "inventory: to_dict/from_dict round trip")


func test_crafting() -> void:
	var gs = new_game_state()
	var wood_before: int = gs.inventory.count("wood")
	check(gs.craft("plank"), "crafting: craft plank")
	check(gs.inventory.count("plank") == 1, "crafting: plank added")
	check(gs.inventory.count("wood") == wood_before - 2, "crafting: wood consumed")
	gs.inventory.clear()
	check(not gs.craft("plank"), "crafting: rejects missing materials")
	check(gs.inventory.total_count() == 0, "crafting: failed craft consumes nothing")
	gs.inventory.add("ore", 2)
	gs.inventory.add("wood", 1)
	check(not gs.craft("iron_ingot"), "crafting: station recipe blocked when smelter is locked")
	gs.queue_free()


func test_farming() -> void:
	var plot: Simulation.FarmPlot = Simulation.FarmPlot.new()
	check(plot.plant("wheat"), "farming: plant wheat")
	check(not plot.plant("wheat"), "farming: cannot plant over existing crop")
	plot.tick(10.0, false)
	check(plot.growth == 0.0, "farming: no growth without water")
	plot.water_plot(1.0)
	plot.tick(30.0, false)
	check(plot.growth > 0.4 and plot.growth < 0.6, "farming: grows with water and time")
	check(not plot.ready, "farming: not ripe yet")
	check(plot.harvest().is_empty(), "farming: cannot harvest unripe crop")
	plot.tick(31.0, false)
	check(plot.ready, "farming: ripe after enough time")
	var out: Dictionary = plot.harvest()
	check(int(out.get("wheat", 0)) == 2, "farming: harvest yields wheat")
	check(plot.harvest().is_empty(), "farming: cannot harvest twice")
	var p2: Simulation.FarmPlot = Simulation.FarmPlot.new()
	p2.tick(10.0, true)
	check(p2.water > 0.0, "farming: rain adds water")


func test_energy() -> void:
	var net: Simulation.EnergyNetwork = Simulation.EnergyNetwork.new()
	net.add_solar()
	net.add_battery()
	check(net.tick(10.0, 0.0, 0.0, 1.0) == 0.0, "energy: no power at night without storage")
	net.tick(10.0, 1.0, 0.0, 0.0)
	check(is_equal_approx(net.stored, 20.0), "energy: battery stores solar power up to capacity")
	net.tick(10.0, 1.0, 0.0, 0.0)
	check(is_equal_approx(net.stored, 20.0), "energy: battery does not exceed capacity")
	var served: float = net.tick(5.0, 0.0, 0.0, 2.0)
	check(is_equal_approx(served, 1.0), "energy: stored power serves night demand")
	check(net.stored < 20.0, "energy: stored power is consumed")
	var windnet: Simulation.EnergyNetwork = Simulation.EnergyNetwork.new()
	windnet.add_wind()
	check(windnet.tick(1.0, 0.0, 1.0, 3.0) > 0.9, "energy: wind turbine works at night")
	var empty: Simulation.EnergyNetwork = Simulation.EnergyNetwork.new()
	empty.tick(5.0, 1.0, 1.0, 0.0)
	check(empty.stored <= 0.0, "energy: network without battery stores nothing")


func test_machine() -> void:
	var m: Simulation.Machine = Simulation.Machine.new("mill")
	check(m.load_item("wheat", 4) == 4, "machine: loads wheat")
	check(m.load_item("stone", 2) == 0, "machine: rejects wrong item")
	m.tick(20.0, 0.0)
	check(m.collect("flour", 10) == 0, "machine: does not run without power")
	m.tick(4.0, 1.0)
	check(m.collect("flour", 10) == 0, "machine: half cycle makes nothing")
	m.tick(4.0, 1.0)
	check(m.collect("flour", 1) == 1, "machine: full cycle makes one flour")
	check(int(m.buffer_in.get("wheat", 0)) == 3, "machine: cycle consumes one wheat")
	m.tick(100.0, 1.0)
	check(m.collect("flour", 99) == 3, "machine: stops when inputs run out")
	check(m.collect("flour", 99) == 0, "machine: no extra output after inputs are gone")
	var m2: Simulation.Machine = Simulation.Machine.new("mill")
	check(m2.load_item("wheat", 50) == Simulation.Machine.BUFFER_LIMIT, "machine: input buffer is capped")
	var m3: Simulation.Machine = Simulation.Machine.new("mill")
	m3.buffer_out = {"flour": Simulation.Machine.BUFFER_LIMIT}
	m3.buffer_in = {"wheat": 4}
	m3.tick(10.0, 1.0)
	check(m3.collect("flour", 99) == Simulation.Machine.BUFFER_LIMIT, "machine: full output buffer stops production")
	check(int(m3.buffer_in["wheat"]) == 4, "machine: full output buffer does not consume inputs")


func test_building() -> void:
	var gs = new_game_state()
	gs.inventory.clear()
	check(not gs.place_building("solar_panel", Vector3.ZERO), "building: cannot place without the item")
	gs.inventory.add("solar_panel", 1)
	check(gs.place_building("solar_panel", Vector3(1, 2, 3)), "building: places solar panel")
	check(gs.energy.solar_count == 1, "building: solar panel joins energy network")
	check(gs.buildings.size() == 1, "building: building is stored")
	check(gs.inventory.count("solar_panel") == 0, "building: item is consumed on placement")
	gs.inventory.add("farm_plot", 1)
	check(gs.place_building("farm_plot", Vector3(4, 2, 3)), "building: places farm plot")
	check(gs.farm_plots.size() == 1, "building: farm plot is added")
	gs.queue_free()


func test_save_load() -> void:
	var path: String = "user://test_save_roundtrip.json"
	SaveSystem.delete_save(path)
	var gs = new_game_state()
	gs.inventory.add("plank", 7)
	gs.day = 3
	gs.time_of_day = 14.5
	gs.energy.add_solar()
	gs.energy.add_battery()
	gs.energy.stored = 12.5
	gs.inventory.add("farm_plot", 1)
	check(gs.place_building("farm_plot", Vector3(1, 0, 1)), "save: farm plot placed")
	gs.farm_plots[0].water_plot(1.0)
	gs.farm_plots[0].plant("wheat")
	gs.farm_plots[0].water_plot(0.8)
	gs.farm_plots[0].tick(25.0, false)
	gs.machines.append(Simulation.Machine.new("mill"))
	gs.machines[0].load_item("wheat", 2)
	gs.machines[0].tick(8.0, 1.0)
	gs.unlocked_stations.append("smelter")
	gs.discovered["north_isle"] = true
	gs.player_pos = [5.0, 6.0, 7.0]
	check(SaveSystem.save_data(gs.to_dict(), path), "save: writes data")
	var loaded: Dictionary = SaveSystem.load_data(path)
	check(not loaded.is_empty(), "save: loads data")
	var gs2 = new_game_state()
	gs2.from_dict(loaded)
	check(gs2.inventory.count("plank") == 7, "save: inventory restored")
	check(gs2.day == 3 and is_equal_approx(gs2.time_of_day, 14.5), "save: time restored")
	check(gs2.energy.solar_count == 1 and gs2.energy.battery_capacity == 20.0, "save: energy network restored")
	check(is_equal_approx(gs2.energy.stored, 12.5), "save: stored power restored")
	check(gs2.farm_plots.size() == 1 and gs2.farm_plots[0].crop == "wheat", "save: crop restored")
	check(is_equal_approx(gs2.farm_plots[0].growth, gs.farm_plots[0].growth), "save: crop growth restored")
	check(gs2.machines.size() == 1 and gs2.machines[0].kind == "mill", "save: machine restored")
	check(gs2.machines[0].collect("flour", 1) == 1, "save: machine output restored")
	check(gs2.unlocked_stations.has("smelter"), "save: station unlocks restored")
	check(gs2.discovered.get("north_isle", false), "save: exploration restored")
	check(gs2.player_pos == [5.0, 6.0, 7.0], "save: player position restored")
	SaveSystem.delete_save(path)
	gs.queue_free()
	gs2.queue_free()


func test_backup_and_migration() -> void:
	var path: String = "user://test_save_backup.json"
	SaveSystem.delete_save(path)
	var d1: Dictionary = {"version": 2, "day": 2, "inventory": {"items": {"wood": 3}}}
	check(SaveSystem.save_data(d1, path), "backup: first save")
	var d2: Dictionary = {"version": 2, "day": 5, "inventory": {"items": {"wood": 9}}}
	check(SaveSystem.save_data(d2, path), "backup: second save keeps a backup")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{broken json")
	f.close()
	var recovered: Dictionary = SaveSystem.load_data(path)
	check(int(recovered.get("day", 0)) == 2, "backup: corrupt main save falls back to backup")
	var bad: Dictionary = SaveSystem.load_data("user://missing_file_xyz.json")
	check(bad.is_empty(), "save: missing save returns empty data")
	var old: Dictionary = {"version": 1, "day": 4, "inventory": {"items": {"wood": 1}}}
	var migrated: Dictionary = SaveSystem.migrate(old)
	check(int(migrated["version"]) == 2 and migrated.has("weather"), "migration: v1 save upgrades to v2")
	SaveSystem.delete_save(path)


func test_gameplay_integration() -> void:
	var gs = new_game_state()
	gs.inventory.add("farm_plot", 1)
	check(gs.place_building("farm_plot", Vector3.ZERO), "integration: farm plot placed")
	check(gs.plant_nearest(), "integration: plant consumes a seed")
	check(gs.inventory.count("seed") == 3, "integration: seed removed from inventory")
	gs.farm_plots[0].water_plot(1.0)
	for i in 65:
		gs.tick(1.0)
	check(gs.farm_plots[0].ready, "integration: crop ripens through Game.tick")
	check(gs.harvest_all() == 2, "integration: harvest adds wheat to inventory")
	check(gs.inventory.count("wheat") == 2, "integration: wheat is in inventory")
	gs.add_machine("mill")
	gs.machine_load("mill")
	gs.energy.stored = 0.0
	gs.time_of_day = 23.0
	for i in 30:
		gs.tick(1.0)
	check(gs.machines[0].collect("flour", 1) == 0, "integration: mill idle without power at night")
	gs.energy.add_solar()
	gs.energy.add_battery()
	gs.time_of_day = 12.0
	gs.wind = 0.5
	for i in 20:
		gs.tick(1.0)
	gs.machine_collect_all()
	check(gs.inventory.count("flour") >= 1, "integration: powered mill turns wheat into flour")
	var before: float = gs.hunger
	gs.inventory.add("berry", 1)
	gs.eat_best_food()
	check(gs.hunger > before, "integration: eating restores hunger")
	gs.queue_free()


func test_models() -> void:
	var names: Array = ["tree", "rock", "ore_rock", "bush", "fiber_plant", "solar_panel", "wind_turbine", "battery", "farm_plot", "fence", "wheat_sprout", "wheat_crop", "workbench", "smelter", "mill", "oven"]
	var missing: Array = []
	var mesh_total: int = 0
	for n in names:
		var inst: Node3D = ModelLibrary.spawn(n)
		if inst == null:
			missing.append(n)
			continue
		mesh_total += inst.find_children("*", "MeshInstance3D", true, false).size()
		inst.free()
	check(missing.is_empty(), "models: all 16 GLB models load from assets/models")
	check(mesh_total >= 120, "models: GLB models contain mesh parts (found %d)" % mesh_total)
	var turbine: Node3D = ModelLibrary.spawn("wind_turbine")
	var rotor: Node3D = null
	if turbine != null:
		rotor = turbine.find_child("Rotor", true, false) as Node3D
	check(rotor != null and rotor.get_child_count() >= 4, "models: wind turbine has a 3-blade Rotor")
	if turbine != null:
		turbine.free()
	var mill: Node3D = ModelLibrary.spawn("mill")
	var mill_ok: bool = mill != null and mill.find_child("Rotor", true, false) != null
	if mill != null:
		mill.free()
	check(mill_ok, "models: mill has sails on a Rotor")
	var panel: Node3D = ModelLibrary.spawn("solar_panel")
	var panel_parts: int = 0
	if panel != null:
		panel_parts = panel.find_children("*", "MeshInstance3D", true, false).size()
		panel.free()
	check(panel_parts >= 8, "models: solar panel has frame, cells, pole and controls")
	check(not ModelLibrary.has_model("does_not_exist") and ModelLibrary.spawn("does_not_exist") == null, "models: missing model returns null")


func test_building_view() -> void:
	var gs = new_game_state()
	gs.inventory.add("solar_panel", 1)
	gs.inventory.add("wind_turbine", 1)
	gs.inventory.add("farm_plot", 1)
	var view: BuildingView = BuildingView.new()
	view.game = gs
	root.add_child(view)
	view.sync()  # connects to state_changed; _ready may not run during headless tests
	check(gs.place_building("solar_panel", Vector3(3, 6, 2)), "view: solar panel placed")
	check(gs.place_building("wind_turbine", Vector3(-3, 6, 2)), "view: wind turbine placed")
	check(gs.place_building("farm_plot", Vector3(0, 6, 4)), "view: farm plot placed")
	check(view.get_child_count() == 3, "view: one 3D model per placed building")
	check(view.crop_kind(2) == "", "view: empty farm plot shows no crop")
	gs.plant_nearest()
	view.sync()
	check(view.crop_kind(2) == "wheat_sprout", "view: planted farm plot shows sprouts")
	gs.farm_plots[0].water_plot(1.0)
	gs.farm_plots[0].tick(70.0, false)
	view.sync()
	check(view.crop_kind(2) == "wheat_crop", "view: ripe farm plot shows ripe wheat")
	var rotor_count: int = view.find_children("Rotor", "Node3D", true, false).size()
	check(rotor_count == 1, "view: wind turbine model has one rotor to animate")
	gs.harvest_all()
	view.sync()
	check(view.crop_kind(2) == "", "view: harvested farm plot clears the crop")
	gs.buildings.clear()
	view.sync()
	check(view.get_child_count() == 0, "view: removed buildings remove their models")
	view.queue_free()
	gs.queue_free()

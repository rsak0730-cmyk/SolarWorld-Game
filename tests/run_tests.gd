extends SceneTree
## Headless test suite. Run: godot --headless --path . -s res://tests/run_tests.gd

var passed: int = 0
var failed: int = 0

const GameStateScript: GDScript = preload("res://src/core/game_state.gd")
const SettingsScript: GDScript = preload("res://src/core/settings.gd")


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
	test_world_data()
	test_world_travel()
	test_island_biomes()
	test_animals()
	test_npcs()
	test_fishing()
	test_life_view()
	test_settings()
	test_audio_assets()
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
	gs.npc_accept_quest(0)
	gs.animals[0].hunger = 88.0
	gs.animals[0].product_ready = true
	gs.travel_to("amber")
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
	check(gs2.current_island == "amber", "save: current island restored")
	check(bool(gs2.discovered.get("amber", false)), "save: visited island restored")
	check(gs2.animals.size() == gs.animals.size() and gs2.animals.size() > 0, "save: animals restored")
	check(gs2.animals[0].product_ready and is_equal_approx(gs2.animals[0].hunger, 88.0), "save: animal state restored")
	check(gs2.npcs.size() == 4 and gs2.npc_index_of("mira") >= 0, "save: NPCs restored")
	check(gs2.npcs[gs2.npc_index_of("mira")].quest_state == "active", "save: quest state restored")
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
	check(int(migrated["version"]) == SaveSystem.SAVE_VERSION and migrated.has("weather") and migrated.has("animals") and str(migrated.get("current_island", "")) == "home", "migration: v1 save upgrades to current version")
	var v2: Dictionary = {"version": 2, "day": 6, "inventory": {"items": {"wood": 2}}}
	var m2: Dictionary = SaveSystem.migrate(v2)
	check(int(m2["version"]) == SaveSystem.SAVE_VERSION and m2.has("npcs") and m2.has("animals"), "migration: v2 save upgrades to v3")
	check(SaveSystem.SAVE_VERSION == 3, "save: format version is 3")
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
	var names: Array = ["tree", "rock", "ore_rock", "bush", "fiber_plant", "solar_panel", "wind_turbine", "battery", "farm_plot", "fence", "wheat_sprout", "wheat_crop", "workbench", "smelter", "mill", "oven", "sunfowl", "skydeer", "npc_mira", "npc_odo", "npc_sena", "npc_taro", "airship", "cottage", "greenhouse", "solar_lantern", "solar_flower", "solar_tree", "sun_bench", "solar_fountain"]
	var missing: Array = []
	var mesh_total: int = 0
	for n in names:
		var inst: Node3D = ModelLibrary.spawn(n)
		if inst == null:
			missing.append(n)
			continue
		mesh_total += inst.find_children("*", "MeshInstance3D", true, false).size()
		inst.free()
	check(missing.is_empty(), "models: all 30 GLB models load from assets/models")
	check(mesh_total >= 250, "models: GLB models contain mesh parts (found %d)" % mesh_total)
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
	var airship_parts: int = 0
	var airship_rotor: bool = false
	var airship: Node3D = ModelLibrary.spawn("airship")
	if airship != null:
		airship_parts = airship.find_children("*", "MeshInstance3D", true, false).size()
		airship_rotor = airship.find_child("Rotor", true, false) != null
		airship.free()
	check(airship_parts >= 40 and airship_rotor, "models: airship has envelope, hull, wings, solar cells and a Rotor (%d parts)" % airship_parts)
	var style_ok: bool = true
	for n in ["cottage", "greenhouse", "solar_tree", "solar_fountain"]:
		var inst: Node3D = ModelLibrary.spawn(str(n))
		if inst == null or inst.find_children("*", "MeshInstance3D", true, false).size() < 12:
			style_ok = false
		if inst != null:
			inst.free()
	check(style_ok, "models: solar-punk buildings and plants have full part sets")
	var foliage_pods: int = 0
	var pod_tree: Node3D = ModelLibrary.spawn("tree")
	if pod_tree != null:
		for c in pod_tree.find_children("SunPod*", "MeshInstance3D", true, false):
			foliage_pods += 1
		pod_tree.free()
	check(foliage_pods >= 3, "models: trees carry glowing sun pods")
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
	gs.travel_to("amber")
	view.sync()
	check(view.get_child_count() == 0, "view: home buildings are hidden on another island")
	gs.travel_to("home")
	view.sync()
	check(view.get_child_count() == 3, "view: home buildings return on the home island")
	gs.buildings.clear()
	view.sync()
	check(view.get_child_count() == 0, "view: removed buildings remove their models")
	view.queue_free()
	gs.queue_free()


func test_world_data() -> void:
	check(WorldData.ORDER.size() == 4, "world: four islands are defined")
	var seeds: Dictionary = {}
	var fields_ok: bool = true
	for id in WorldData.ORDER:
		var inf: Dictionary = WorldData.get_island(str(id))
		seeds[int(inf["seed"])] = true
		if str(inf["name"]) == "" or not inf.has("colors") or not inf.has("weights") or not inf.has("sky"):
			fields_ok = false
	check(seeds.size() == 4, "world: every island has its own seed")
	check(fields_ok, "world: every island has a name, colours, sky and resource weights")
	check(WorldData.pick_weighted({"a": 1, "b": 9}, 0.05) == "a" and WorldData.pick_weighted({"a": 1, "b": 9}, 0.5) == "b", "world: weighted pick follows the roll")
	check(not WorldData.has_island("atlantis"), "world: unknown island id is rejected")


func test_world_travel() -> void:
	var gs = new_game_state()
	check(gs.current_island == "home" and bool(gs.discovered.get("home", false)), "travel: starts on home island")
	check(int(gs.discovered.get("amber", true)) == 0, "travel: amber starts undiscovered")
	check(gs.travel_to("amber"), "travel: travel to amber works")
	check(gs.current_island == "amber" and bool(gs.discovered.get("amber", false)), "travel: current island and discovery update")
	check(gs.player_pos == [0.0, 6.0, 0.0] and gs.player_yaw == 0.0, "travel: player returns to island spawn")
	check(not gs.travel_to("amber"), "travel: cannot travel to the island you stand on")
	check(not gs.travel_to("atlantis"), "travel: unknown island is rejected")
	check(gs.travel_to("mistfall") and gs.travel_to("skyreach") and gs.travel_to("home"), "travel: all four islands can be reached")
	check(is_equal_approx(gs.island_progress(), 1.0), "travel: all four islands discovered")
	gs.queue_free()


func test_island_biomes() -> void:
	for id in WorldData.ORDER:
		var isl: Island = Island.new()
		isl.build(WorldData.island_seed(str(id)), WorldData.get_island(str(id)))
		var res: int = 0
		for c in isl.get_children():
			if c.has_meta("resource"):
				res += 1
		var model_nodes: int = isl.find_children("Model", "Node3D", true, false).size()
		var has_water_node: bool = isl.get_node_or_null("Water") != null
		var want_water: bool = bool(WorldData.get_island(str(id))["water"])
		check(res > 20 and model_nodes == res, "island: %s builds %d resource nodes, all with GLB models" % [str(id), res])
		check(has_water_node == want_water, "island: %s water setting matches its data" % str(id))
		check(isl.get_node_or_null("Terrain") != null and isl.get_node_or_null("TerrainBody") != null, "island: %s has terrain and collision" % str(id))
		check(isl.get_node_or_null("Underside") != null and isl.get_node_or_null("Underside").get_node_or_null("RockRoot") != null, "island: %s has a floating rock underside" % str(id))
		var decor_count: int = isl.find_children("Decor_*", "Node3D", true, false).size()
		check(decor_count >= 30, "island: %s has solar-punk decor around the spawn (%d pieces)" % [str(id), decor_count])
		check(isl.find_children("Decor_airship*", "Node3D", true, false).size() == 1 and isl.find_children("Decor_cottage*", "Node3D", true, false).size() == 1 and isl.find_children("Decor_greenhouse*", "Node3D", true, false).size() == 1, "island: %s shows a docked airship, cottage and greenhouse" % str(id))
		check(isl.spawn_point().y > 0.0, "island: %s has a spawn point above ground" % str(id))
		isl.free()
	var home: Island = Island.new()
	home.build(WorldData.island_seed("home"), WorldData.get_island("home"))
	check(home.is_near_water(Vector3(60.0, 0.0, 0.0)), "island: far shore counts as near water")
	check(not home.is_near_water(Vector3(0.0, 6.0, 0.0)), "island: island centre is not near water")
	home.free()
	var amber: Island = Island.new()
	amber.build(WorldData.island_seed("amber"), WorldData.get_island("amber"))
	check(not amber.is_near_water(Vector3(60.0, 0.0, 0.0)), "island: no fishing on a dry island")
	amber.free()


func test_animals() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var a: Animal = Animal.new("sunfowl", "home", 2.0, -1.0, rng)
	check(a.product_id() == "egg" and a.wants_food("fiber") and not a.wants_food("stone"), "animals: sunfowl data is right")
	check(not a.feed("stone"), "animals: wrong food is rejected")
	a.hunger = 10.0
	check(a.feed("fiber") and is_equal_approx(a.hunger, 45.0), "animals: feeding raises hunger")
	check(not a.can_produce() and a.collect().is_empty(), "animals: hungry animal makes nothing")
	a.feed("fiber")
	check(a.can_produce(), "animals: fed animal can produce")
	a.feed("fiber")
	a.tick(44.0, rng)
	check(not a.product_ready, "animals: product is not ready too early")
	a.tick(1.5, rng)
	check(a.product_ready, "animals: product is ready after enough time")
	var got: Dictionary = a.collect()
	check(int(got.get("egg", 0)) == 1 and not a.product_ready, "animals: collect gives one egg and clears ready")
	check(a.collect().is_empty(), "animals: cannot collect twice")
	for i in 200:
		a.tick(1.0, rng)
	var dx: float = a.x - a.home_x
	var dz: float = a.z - a.home_z
	var dist: float = sqrt(dx * dx + dz * dz)
	check(dist <= float(a.info()["radius"]) + 0.001, "animals: wandering stays inside its radius")
	check(a.hunger >= 0.0 and a.hunger <= 100.0, "animals: hunger stays in range")
	var deer: Animal = Animal.new("skydeer", "amber", 0.0, 0.0, rng)
	check(deer.product_id() == "milk" and deer.wants_food("wheat") and not deer.wants_food("berry"), "animals: skydeer data is right")
	var b: Animal = Animal.new()
	b.from_dict(a.to_dict())
	check(is_equal_approx(b.hunger, a.hunger) and is_equal_approx(b.x, a.x) and b.island == a.island, "animals: to_dict/from_dict round trip")
	var gs = new_game_state()
	check(gs.animals.size() == 20 and gs.animals_on("home").size() == 5, "animals: new game starts five animals on each island")
	var idx: int = gs.animals_on("home")[0]
	gs.inventory.clear()
	check(gs.interact_animal(idx) == "no_food", "animals: without food the animal stays hungry")
	gs.inventory.add("fiber", 2)
	check(gs.interact_animal(idx) == "fed" and gs.inventory.count("fiber") == 1, "animals: fiber feeds an animal from inventory")
	gs.animals[idx].hunger = 50.0
	gs.animals[idx].product_ready = true
	check(gs.interact_animal(idx) == "collected" and gs.inventory.count("egg") >= 1, "animals: collected product goes to inventory")
	check(gs.interact_animal(9999) == "", "animals: bad index is ignored")
	gs.queue_free()


func test_npcs() -> void:
	var gs = new_game_state()
	check(gs.npcs.size() == 4, "npcs: four villagers exist")
	check(gs.npcs_on("home").size() == 1 and gs.npcs_on("amber").size() == 1 and gs.npcs_on("mistfall").size() == 1 and gs.npcs_on("skyreach").size() == 1, "npcs: one villager on each island")
	var mi: int = gs.npc_index_of("mira")
	check(mi >= 0 and gs.npcs[mi].display_name() == "Mira" and gs.npcs[mi].quest_state == "new", "npcs: Mira starts a new quest")
	check(gs.open_dialogue(mi) and gs.open_npc == mi, "npcs: dialogue opens")
	gs.close_dialogue()
	check(gs.open_npc == -1, "npcs: dialogue closes")
	check(gs.npc_accept_quest(mi) and gs.npcs[mi].quest_state == "active", "npcs: quest can be accepted once")
	check(not gs.npc_accept_quest(mi), "npcs: quest cannot be accepted twice")
	gs.inventory.clear()
	check(not gs.npc_can_complete(mi), "npcs: quest needs the items first")
	gs.inventory.add("wood", 5)
	check(gs.npc_can_complete(mi), "npcs: quest is ready when items are in inventory")
	check(gs.npc_complete_quest(mi), "npcs: quest turns in")
	check(gs.npcs[mi].quest_state == "done" and gs.inventory.count("wood") == 0 and gs.inventory.count("seed") == 3 and gs.inventory.count("berry") == 2, "npcs: quest takes items and gives reward")
	check(not gs.npc_complete_quest(mi), "npcs: completed quest cannot be repeated")
	check(gs.npcs[mi].dialogue_text() != gs.npcs[mi].greeting(), "npcs: dialogue changes after the quest")
	var oi: int = gs.npc_index_of("odo")
	gs.inventory.clear()
	gs.inventory.add("wood", 6)
	check(gs.npc_trade(oi, 0), "npcs: Odo trade works")
	check(gs.inventory.count("wood") == 1 and gs.inventory.count("stone") == 4, "npcs: trade swaps items")
	check(not gs.npc_trade(oi, 0), "npcs: trade fails without enough items")
	check(gs.inventory.count("wood") == 1 and gs.inventory.count("stone") == 4, "npcs: failed trade changes nothing")
	check(not gs.npc_trade(oi, 99) and not gs.npc_trade(9999, 0), "npcs: bad trade index is rejected")
	gs.queue_free()


func test_fishing() -> void:
	var gs = new_game_state()
	check(gs.try_fish(0.1) == "fish" and gs.inventory.count("fish") == 1, "fishing: good roll catches a fish")
	check(gs.try_fish(0.1) == "wait", "fishing: cooldown blocks a quick second cast")
	gs.tick(5.0)
	check(gs.try_fish(0.9) == "nothing" and gs.inventory.count("fish") == 1, "fishing: high roll catches nothing")
	gs.tick(5.0)
	check(gs.try_fish(0.7) == "miss" and gs.inventory.count("fish") == 1, "fishing: middle roll is a miss")
	gs.tick(5.0)
	gs.inventory.clear()
	gs.inventory.add("egg", 1)
	gs.inventory.add("milk", 1)
	var before: float = gs.hunger
	gs.eat_best_food()
	check(gs.hunger > before, "fishing: new animal foods restore hunger")
	gs.queue_free()


func test_life_view() -> void:
	var gs = new_game_state()
	var view: LifeView = LifeView.new()
	view.game = gs
	root.add_child(view)
	view.sync()
	check(gs.animals_on("home").size() == 5 and gs.npcs_on("home").size() == 1, "life: home island has 5 animals and 1 NPC")
	check(view.animal_body_count() == 5 and view.npc_body_count() == 1, "life: view shows home animals and NPCs")
	check(view.get_child_count() == 6, "life: one body per animal and NPC")
	var npc_body: Node = view.get_node_or_null("Npc_0")
	check(npc_body != null and npc_body.has_meta("npc") and gs.npcs[int(npc_body.get_meta("npc"))].id == "mira", "life: home NPC body points to Mira")
	var animal_body: Node = view.get_node_or_null("Animal_0")
	check(animal_body != null and animal_body.has_meta("animal") and gs.animals[int(animal_body.get_meta("animal"))].island == "home", "life: animal body points to a home animal")
	check(animal_body.find_children("*", "MeshInstance3D", true, false).size() > 0, "life: animal body shows its GLB model")
	check(view.find_children("NameTag", "Label3D", true, false).size() == 6, "life: each animal and NPC has a floating name tag")
	gs.travel_to("amber")
	view.sync()
	check(view.animal_body_count() == 5 and view.npc_body_count() == 1, "life: amber shows its own herd and NPC")
	check(view.get_node_or_null("Npc_1") != null and gs.npcs[1].id == "odo", "life: amber NPC body points to Odo")
	var amber_idx: int = gs.animals_on("amber")[0]
	var amber_body: Node = view.get_node_or_null("Animal_%d" % amber_idx)
	check(amber_body != null and gs.animals[int(amber_body.get_meta("animal"))].island == "amber", "life: amber animal bodies come from amber")
	view.queue_free()
	gs.queue_free()


func test_settings() -> void:
	var path: String = "user://test_settings.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var s: Node = SettingsScript.new()
	s.path = path
	s.master_volume = 0.45
	s.mouse_sensitivity = 1.6
	s.fullscreen = true
	s.shadows = false
	check(s.save_settings(), "settings: saves to disk")
	var s2: Node = SettingsScript.new()
	s2.path = path
	check(s2.load_settings(), "settings: loads from disk")
	check(is_equal_approx(s2.master_volume, 0.45) and is_equal_approx(s2.mouse_sensitivity, 1.6), "settings: volume and sensitivity round trip")
	check(s2.fullscreen and not s2.shadows, "settings: video flags round trip")
	s2.master_volume = 5.0
	s2.mouse_sensitivity = 99.0
	s2.normalize()
	check(is_equal_approx(s2.master_volume, 1.0) and is_equal_approx(s2.mouse_sensitivity, 2.5), "settings: values are clamped to their range")
	s2.apply()
	check(true, "settings: apply runs headless without errors")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	s.free()
	s2.free()


func test_audio_assets() -> void:
	var names: Array = ["ui_click", "gather", "place", "success"]
	var ok: int = 0
	for n in names:
		var s: Resource = load("res://assets/audio/%s.wav" % str(n))
		if s != null and s is AudioStream:
			ok += 1
	check(ok == 4, "audio: all 4 generated WAV effects load as AudioStream")
	var wav: AudioStreamWAV = load("res://assets/audio/ui_click.wav")
	if wav != null:
		check(wav.get_length() > 0.05 and wav.get_length() < 0.2, "audio: click effect has a short length")
	else:
		check(false, "audio: click effect has a short length")

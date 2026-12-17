extends SceneTree
## Model forge: builds every SolarWorld 3D model from simple parts and writes
## low-poly GLB files to res://assets/models/.
## Run: godot --headless --path . -s res://tools/build_models.gd
##
## Design rules:
## - Low poly (primitives with few segments) for Android.
## - Shared material palette to keep draw calls low.
## - Origin at the bottom centre of the model (sits on the ground).
## - Moving parts are named "Rotor" so BuildingView can spin them.
## - Units are metres, +Z is the front of the model.

const OUT_DIR: String = "res://assets/models"

var _mats: Dictionary = {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_setup_palette()
	var builders: Dictionary = {
		"tree": _tree,
		"rock": _rock,
		"ore_rock": _ore_rock,
		"bush": _bush,
		"fiber_plant": _fiber_plant,
		"solar_panel": _solar_panel,
		"wind_turbine": _wind_turbine,
		"battery": _battery,
		"farm_plot": _farm_plot,
		"fence": _fence,
		"wheat_sprout": _wheat_sprout,
		"wheat_crop": _wheat_crop,
		"workbench": _workbench,
		"smelter": _smelter,
		"mill": _mill,
		"oven": _oven,
		"sunfowl": _sunfowl,
		"skydeer": _skydeer,
		"npc_mira": _npc_mira,
		"npc_odo": _npc_odo,
		"npc_sena": _npc_sena,
		"npc_taro": _npc_taro,
	}
	var failed: int = 0
	for id in builders:
		var model: Node3D = builders[id].call()
		model.name = id
		var parts: int = model.get_child_count()
		if not _export(str(id), model):
			failed += 1
		print("%s: %d top-level parts" % [id, parts])
		model.free()
	print("Model forge finished. Failed: %d" % failed)
	quit(0 if failed == 0 else 1)


# --- Export -----------------------------------------------------------------

func _export(id: String, model: Node3D) -> bool:
	var doc: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	var err: Error = doc.append_from_scene(model, state)
	if err != OK:
		push_error("append_from_scene failed for %s: %s" % [id, error_string(err)])
		return false
	var path: String = "%s/%s.glb" % [OUT_DIR, id]
	err = doc.write_to_filesystem(state, path)
	if err != OK:
		push_error("write_to_filesystem failed for %s: %s" % [id, error_string(err)])
		return false
	return true


# --- Palette ----------------------------------------------------------------

func _mat(key: String, color: Color, metallic: float = 0.0, roughness: float = 0.85, emission: Color = Color(0, 0, 0), energy: float = 0.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	_mats[key] = m
	return m


func _setup_palette() -> void:
	_mats.clear()
	_mat("wood", Color(0.48, 0.31, 0.17), 0.0, 0.9)
	_mat("wood_dark", Color(0.30, 0.19, 0.11), 0.0, 0.9)
	_mat("plank", Color(0.70, 0.52, 0.31), 0.0, 0.85)
	_mat("cream", Color(0.92, 0.88, 0.78), 0.0, 0.75)
	_mat("leaf", Color(0.15, 0.43, 0.22), 0.0, 0.9)
	_mat("leaf_light", Color(0.30, 0.60, 0.28), 0.0, 0.9)
	_mat("leaf_dark", Color(0.10, 0.33, 0.20), 0.0, 0.9)
	_mat("stone", Color(0.55, 0.56, 0.58), 0.0, 0.95)
	_mat("stone_dark", Color(0.37, 0.39, 0.42), 0.0, 0.95)
	_mat("soil", Color(0.30, 0.21, 0.13), 0.0, 1.0)
	_mat("soil_light", Color(0.40, 0.29, 0.18), 0.0, 1.0)
	_mat("metal_dark", Color(0.23, 0.25, 0.28), 0.6, 0.5)
	_mat("frame", Color(0.80, 0.82, 0.86), 0.75, 0.35)
	_mat("solar", Color(0.05, 0.13, 0.34), 0.55, 0.15)
	_mat("paint_green", Color(0.22, 0.52, 0.38), 0.1, 0.55)
	_mat("paint_teal", Color(0.12, 0.46, 0.50), 0.1, 0.55)
	_mat("copper", Color(0.76, 0.43, 0.24), 0.7, 0.4)
	_mat("brass", Color(0.85, 0.67, 0.28), 0.7, 0.4)
	_mat("gold", Color(0.88, 0.72, 0.30), 0.0, 0.8)
	_mat("straw", Color(0.60, 0.56, 0.26), 0.0, 0.9)
	_mat("crop", Color(0.55, 0.72, 0.25), 0.0, 0.9)
	_mat("berry", Color(0.78, 0.13, 0.24), 0.0, 0.5)
	_mat("ore", Color(0.62, 0.34, 0.24), 0.5, 0.6)
	_mat("glow", Color(1.0, 0.55, 0.18), 0.0, 0.5, Color(1.0, 0.45, 0.12), 1.6)
	_mat("glow_green", Color(0.55, 0.95, 0.45), 0.0, 0.4, Color(0.45, 0.95, 0.35), 1.2)
	_mat("glow_warm", Color(1.0, 0.86, 0.50), 0.0, 0.4, Color(1.0, 0.80, 0.40), 1.2)
	_mat("skin", Color(0.86, 0.66, 0.50), 0.0, 0.8)
	_mat("skin_dark", Color(0.56, 0.39, 0.27), 0.0, 0.8)
	_mat("hair", Color(0.20, 0.14, 0.10), 0.0, 0.9)
	_mat("fur", Color(0.68, 0.50, 0.34), 0.0, 0.95)
	_mat("fur_light", Color(0.90, 0.82, 0.68), 0.0, 0.95)


# --- Part helpers -----------------------------------------------------------

func _add(parent: Node3D, n: String, mesh: PrimitiveMesh, pos: Vector3, mat: StandardMaterial3D, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mesh.material = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, n: String, size: Vector3, pos: Vector3, mat: StandardMaterial3D, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return _add(parent, n, mesh, pos, mat, rot_deg)


func _cyl(parent: Node3D, n: String, r_top: float, r_bot: float, h: float, pos: Vector3, mat: StandardMaterial3D, rot_deg: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = segs
	mesh.rings = 1
	return _add(parent, n, mesh, pos, mat, rot_deg)


func _cone(parent: Node3D, n: String, r_bot: float, h: float, pos: Vector3, mat: StandardMaterial3D, rot_deg: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
	return _cyl(parent, n, 0.0, r_bot, h, pos, mat, rot_deg, segs)


func _sph(parent: Node3D, n: String, r: float, h: float, pos: Vector3, mat: StandardMaterial3D, rot_deg: Vector3 = Vector3.ZERO, segs: int = 8, rings: int = 4) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = r
	mesh.height = h
	mesh.radial_segments = segs
	mesh.rings = rings
	return _add(parent, n, mesh, pos, mat, rot_deg)


func _capsule(parent: Node3D, n: String, r: float, h: float, pos: Vector3, mat: StandardMaterial3D, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = r
	mesh.height = maxf(h, r * 2.0)
	mesh.radial_segments = 8
	mesh.rings = 2
	return _add(parent, n, mesh, pos, mat, rot_deg)


# --- Resource models --------------------------------------------------------

func _tree() -> Node3D:
	var m: Node3D = Node3D.new()
	_cyl(m, "Trunk", 0.20, 0.32, 3.2, Vector3(0, 1.6, 0), _mats["wood"], Vector3.ZERO, 8)
	_cyl(m, "BranchA", 0.06, 0.11, 1.4, Vector3(0.45, 2.7, 0.1), _mats["wood"], Vector3(0, 0, -50), 6)
	_cyl(m, "BranchB", 0.05, 0.09, 1.2, Vector3(-0.4, 3.0, -0.15), _mats["wood"], Vector3(0, 0, 55), 6)
	_sph(m, "CanopyMain", 1.45, 1.9, Vector3(0, 4.4, 0), _mats["leaf"], Vector3.ZERO, 9, 5)
	_sph(m, "CanopyRight", 1.15, 1.5, Vector3(0.85, 4.0, 0.25), _mats["leaf_light"], Vector3.ZERO, 8, 4)
	_sph(m, "CanopyLeft", 1.05, 1.4, Vector3(-0.8, 4.2, -0.35), _mats["leaf_dark"], Vector3.ZERO, 8, 4)
	_sph(m, "CanopyTop", 0.9, 1.2, Vector3(0.1, 5.45, -0.1), _mats["leaf_light"], Vector3.ZERO, 8, 4)
	return m


func _rock() -> Node3D:
	var m: Node3D = Node3D.new()
	_sph(m, "BoulderMain", 0.95, 1.1, Vector3(0, 0.45, 0), _mats["stone"], Vector3(0, 20, 0), 7, 4)
	_sph(m, "BoulderSide", 0.65, 0.8, Vector3(0.75, 0.3, 0.3), _mats["stone_dark"], Vector3(0, 0, 12), 7, 4)
	_sph(m, "BoulderSmall", 0.5, 0.6, Vector3(-0.65, 0.25, 0.35), _mats["stone"], Vector3(10, 0, 0), 6, 3)
	_box(m, "RockSlab", Vector3(0.9, 0.45, 0.7), Vector3(0.1, 0.16, -0.55), _mats["stone_dark"], Vector3(0, 30, 8))
	return m


func _ore_rock() -> Node3D:
	var m: Node3D = Node3D.new()
	_sph(m, "BoulderMain", 0.95, 1.1, Vector3(0, 0.45, 0), _mats["stone_dark"], Vector3(0, 15, 0), 7, 4)
	_sph(m, "BoulderSide", 0.6, 0.75, Vector3(-0.7, 0.28, 0.25), _mats["stone"], Vector3(0, 0, -10), 7, 4)
	_sph(m, "OreA", 0.24, 0.42, Vector3(0.35, 0.85, 0.3), _mats["ore"], Vector3(0, 0, 25), 6, 3)
	_sph(m, "OreB", 0.2, 0.36, Vector3(-0.25, 0.72, 0.65), _mats["copper"], Vector3(20, 0, 0), 6, 3)
	_sph(m, "OreC", 0.18, 0.32, Vector3(0.65, 0.45, -0.3), _mats["ore"], Vector3(0, 0, -30), 6, 3)
	_sph(m, "OreD", 0.15, 0.28, Vector3(-0.1, 0.28, 0.85), _mats["brass"], Vector3(15, 0, 10), 6, 3)
	return m


func _bush() -> Node3D:
	var m: Node3D = Node3D.new()
	_sph(m, "BushMain", 0.62, 0.85, Vector3(0, 0.55, 0), _mats["leaf"], Vector3.ZERO, 8, 4)
	_sph(m, "BushRight", 0.45, 0.65, Vector3(0.45, 0.44, 0.2), _mats["leaf_light"], Vector3.ZERO, 7, 3)
	_sph(m, "BushLeft", 0.42, 0.6, Vector3(-0.4, 0.42, -0.15), _mats["leaf_dark"], Vector3.ZERO, 7, 3)
	_sph(m, "BerryA", 0.11, 0.22, Vector3(0.3, 0.72, 0.5), _mats["berry"], Vector3.ZERO, 6, 3)
	_sph(m, "BerryB", 0.1, 0.2, Vector3(-0.28, 0.78, 0.38), _mats["berry"], Vector3.ZERO, 6, 3)
	_sph(m, "BerryC", 0.1, 0.2, Vector3(0.05, 0.95, -0.32), _mats["berry"], Vector3.ZERO, 6, 3)
	_sph(m, "BerryD", 0.09, 0.18, Vector3(0.52, 0.5, -0.28), _mats["berry"], Vector3.ZERO, 6, 3)
	return m


func _fiber_plant() -> Node3D:
	var m: Node3D = Node3D.new()
	var spots: Array = [Vector3(0, 0, 0), Vector3(0.28, 0, 0.14), Vector3(-0.24, 0, 0.2), Vector3(0.1, 0, -0.28), Vector3(-0.3, 0, -0.14)]
	var tilts: Array = [Vector3(4, 0, 3), Vector3(10, 30, -6), Vector3(-8, 60, 8), Vector3(6, 120, 2), Vector3(-10, 200, -5)]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var tilt: Vector3 = tilts[i]
		_cyl(m, "Stalk%d" % i, 0.025, 0.05, 1.1, p + Vector3(0, 0.55, 0), _mats["straw"], tilt, 6)
		_capsule(m, "Head%d" % i, 0.08, 0.34, p + Vector3(0, 1.18, 0), _mats["gold"], tilt)
	_sph(m, "Base", 0.4, 0.25, Vector3(0, 0.1, 0), _mats["leaf_dark"], Vector3.ZERO, 6, 3)
	return m


# --- Building models --------------------------------------------------------

func _solar_panel() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Base", Vector3(0.95, 0.16, 0.95), Vector3(0, 0.08, 0), _mats["stone_dark"])
	_box(m, "Pole", Vector3(0.22, 1.3, 0.22), Vector3(0, 0.8, 0), _mats["metal_dark"])
	_box(m, "PoleCap", Vector3(0.34, 0.14, 0.34), Vector3(0, 1.38, 0), _mats["frame"])
	# Panel face is its own node, tilted 38 degrees toward the sun.
	var panel: Node3D = Node3D.new()
	panel.name = "Panel"
	panel.position = Vector3(0, 1.75, 0)
	panel.rotation_degrees = Vector3(-38, 0, 0)
	m.add_child(panel)
	_box(panel, "Frame", Vector3(2.02, 0.08, 1.42), Vector3.ZERO, _mats["frame"])
	var cells: Array = [Vector3(-0.47, 0.06, -0.34), Vector3(0.47, 0.06, -0.34), Vector3(-0.47, 0.06, 0.34), Vector3(0.47, 0.06, 0.34)]
	for i in cells.size():
		_box(panel, "Cell%d" % i, Vector3(0.88, 0.05, 0.6), cells[i], _mats["solar"])
	_box(m, "ControlBox", Vector3(0.34, 0.42, 0.24), Vector3(0.42, 0.42, 0), _mats["paint_green"])
	_box(m, "ControlLamp", Vector3(0.12, 0.08, 0.04), Vector3(0.42, 0.52, 0.13), _mats["glow_green"])
	_cyl(m, "Cable", 0.035, 0.035, 0.6, Vector3(0.25, 0.34, 0.1), _mats["metal_dark"], Vector3(0, 0, 90), 6)
	return m


func _wind_turbine() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Foundation", Vector3(1.1, 0.24, 1.1), Vector3(0, 0.12, 0), _mats["stone"])
	_cyl(m, "TowerBase", 0.26, 0.34, 0.4, Vector3(0, 0.44, 0), _mats["paint_teal"], Vector3.ZERO, 10)
	_cyl(m, "Tower", 0.10, 0.22, 4.1, Vector3(0, 2.65, 0), _mats["cream"], Vector3.ZERO, 10)
	_box(m, "Nacelle", Vector3(0.42, 0.36, 0.9), Vector3(0, 4.82, 0.18), _mats["cream"])
	_box(m, "TailFin", Vector3(0.07, 0.5, 0.42), Vector3(0, 5.06, -0.42), _mats["paint_teal"])
	var rotor: Node3D = Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0, 4.82, 0.70)
	m.add_child(rotor)
	_sph(rotor, "Hub", 0.17, 0.42, Vector3.ZERO, _mats["frame"], Vector3(90, 0, 0), 8, 4)
	for i in 3:
		var a: float = float(i) * TAU / 3.0
		var d: Vector3 = Vector3(-sin(a), cos(a), 0.0)
		var blade: MeshInstance3D = _box(rotor, "Blade%d" % i, Vector3(0.16, 2.4, 0.06), Vector3.ZERO, _mats["cream"])
		blade.rotation_degrees = Vector3(0, 0, rad_to_deg(a))
		blade.position = d * 1.2
		var tip: MeshInstance3D = _box(rotor, "BladeTip%d" % i, Vector3(0.2, 0.34, 0.08), Vector3.ZERO, _mats["paint_teal"])
		tip.rotation_degrees = Vector3(0, 0, rad_to_deg(a))
		tip.position = d * 2.28 + Vector3(0, 0, 0.01)
	return m


func _battery() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Base", Vector3(1.05, 0.14, 0.85), Vector3(0, 0.07, 0), _mats["stone_dark"])
	_box(m, "Body", Vector3(0.86, 1.1, 0.66), Vector3(0, 0.69, 0), _mats["paint_green"])
	_box(m, "Lid", Vector3(0.92, 0.1, 0.72), Vector3(0, 1.29, 0), _mats["metal_dark"])
	_cyl(m, "TerminalA", 0.07, 0.07, 0.24, Vector3(-0.24, 1.45, 0), _mats["copper"], Vector3.ZERO, 8)
	_cyl(m, "TerminalB", 0.07, 0.07, 0.24, Vector3(0.24, 1.45, 0), _mats["copper"], Vector3.ZERO, 8)
	_box(m, "Panel", Vector3(0.56, 0.62, 0.05), Vector3(0, 0.78, 0.34), _mats["metal_dark"])
	_box(m, "ChargeBarA", Vector3(0.38, 0.08, 0.05), Vector3(0, 0.60, 0.37), _mats["glow_green"])
	_box(m, "ChargeBarB", Vector3(0.38, 0.08, 0.05), Vector3(0, 0.77, 0.37), _mats["glow_green"])
	_box(m, "ChargeBarC", Vector3(0.38, 0.08, 0.05), Vector3(0, 0.94, 0.37), _mats["glow_green"])
	# Lightning mark above the bars.
	_box(m, "BoltA", Vector3(0.08, 0.22, 0.04), Vector3(-0.03, 1.14, 0.37), _mats["brass"], Vector3(0, 0, 28))
	_box(m, "BoltB", Vector3(0.08, 0.22, 0.04), Vector3(0.03, 1.08, 0.37), _mats["brass"], Vector3(0, 0, -28))
	return m


func _farm_plot() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Soil", Vector3(2.4, 0.16, 2.4), Vector3(0, 0.1, 0), _mats["soil"])
	# Wooden frame around the soil bed.
	_box(m, "FrameFront", Vector3(2.56, 0.24, 0.14), Vector3(0, 0.12, 1.2), _mats["plank"])
	_box(m, "FrameBack", Vector3(2.56, 0.24, 0.14), Vector3(0, 0.12, -1.2), _mats["plank"])
	_box(m, "FrameRight", Vector3(0.14, 0.24, 2.56), Vector3(1.2, 0.12, 0), _mats["plank"])
	_box(m, "FrameLeft", Vector3(0.14, 0.24, 2.56), Vector3(-1.2, 0.12, 0), _mats["plank"])
	var corners: Array = [Vector3(-1.2, 0, -1.2), Vector3(1.2, 0, -1.2), Vector3(-1.2, 0, 1.2), Vector3(1.2, 0, 1.2)]
	for i in corners.size():
		_box(m, "Post%d" % i, Vector3(0.2, 0.4, 0.2), corners[i] + Vector3(0, 0.2, 0), _mats["wood_dark"])
		for j in 3:
			_box(m, "Ridge%d_%d" % [i, j], Vector3(2.1, 0.1, 0.3), Vector3(0, 0.2, -0.68 + float(j) * 0.68), _mats["soil_light"])
	return m


func _fence() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "PostL", Vector3(0.16, 1.05, 0.16), Vector3(-0.95, 0.525, 0), _mats["wood_dark"])
	_box(m, "PostR", Vector3(0.16, 1.05, 0.16), Vector3(0.95, 0.525, 0), _mats["wood_dark"])
	_box(m, "CapL", Vector3(0.22, 0.08, 0.22), Vector3(-0.95, 1.08, 0), _mats["plank"])
	_box(m, "CapR", Vector3(0.22, 0.08, 0.22), Vector3(0.95, 1.08, 0), _mats["plank"])
	_box(m, "RailLow", Vector3(1.95, 0.13, 0.06), Vector3(0, 0.42, 0), _mats["plank"])
	_box(m, "RailHigh", Vector3(1.95, 0.13, 0.06), Vector3(0, 0.78, 0), _mats["plank"])
	_box(m, "Lamp", Vector3(0.15, 0.15, 0.15), Vector3(-0.95, 1.24, 0), _mats["glow_warm"])
	_box(m, "LampCap", Vector3(0.2, 0.06, 0.2), Vector3(-0.95, 1.35, 0), _mats["metal_dark"])
	return m


func _wheat_sprout() -> Node3D:
	var m: Node3D = Node3D.new()
	for r in 3:
		for c in 3:
			var p: Vector3 = Vector3(-0.65 + float(c) * 0.65, 0, -0.65 + float(r) * 0.65)
			var idx: int = r * 3 + c
			_cone(m, "TuftA%d" % idx, 0.09, 0.36, p + Vector3(0.0, 0.18, 0.0), _mats["crop"], Vector3(0, 0, 4), 5)
			_cone(m, "TuftB%d" % idx, 0.08, 0.3, p + Vector3(0.09, 0.15, -0.05), _mats["leaf_light"], Vector3(-6, 30, -8), 5)
	return m


func _wheat_crop() -> Node3D:
	var m: Node3D = Node3D.new()
	for r in 3:
		for c in 4:
			var p: Vector3 = Vector3(-0.75 + float(c) * 0.5, 0, -0.6 + float(r) * 0.6)
			var idx: int = r * 4 + c
			var h: float = 0.82 + 0.08 * float((idx % 3) - 1)
			_cyl(m, "Stalk%d" % idx, 0.02, 0.035, h, p + Vector3(0, h * 0.5, 0), _mats["straw"], Vector3(0, 0, float((idx % 5) - 2) * 3.0), 5)
			_capsule(m, "Ear%d" % idx, 0.07, 0.3, p + Vector3(0, h + 0.1, 0), _mats["gold"], Vector3(float((idx % 3) - 1) * 6.0, 0, float((idx % 5) - 2) * 3.0))
	return m


# --- Station and machine models ---------------------------------------------

func _workbench() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Top", Vector3(1.8, 0.12, 0.85), Vector3(0, 0.95, 0), _mats["plank"])
	var legs: Array = [Vector3(-0.78, 0, -0.33), Vector3(0.78, 0, -0.33), Vector3(-0.78, 0, 0.33), Vector3(0.78, 0, 0.33)]
	for i in legs.size():
		_box(m, "Leg%d" % i, Vector3(0.12, 0.9, 0.12), legs[i] + Vector3(0, 0.45, 0), _mats["wood_dark"])
	_box(m, "Shelf", Vector3(1.6, 0.08, 0.7), Vector3(0, 0.35, 0), _mats["wood"])
	_box(m, "BackBoard", Vector3(1.8, 0.9, 0.08), Vector3(0, 1.5, -0.4), _mats["wood"])
	# Tools on the back board.
	_box(m, "HammerHandle", Vector3(0.06, 0.42, 0.05), Vector3(0.5, 1.55, -0.34), _mats["wood_dark"])
	_box(m, "HammerHead", Vector3(0.24, 0.1, 0.08), Vector3(0.5, 1.76, -0.34), _mats["metal_dark"])
	_box(m, "SawBlade", Vector3(0.5, 0.2, 0.04), Vector3(-0.4, 1.62, -0.34), _mats["frame"], Vector3(0, 0, 12))
	_box(m, "SawHandle", Vector3(0.16, 0.2, 0.07), Vector3(-0.7, 1.56, -0.34), _mats["paint_teal"], Vector3(0, 0, 12))
	_box(m, "ViseBase", Vector3(0.24, 0.18, 0.22), Vector3(0.62, 1.1, 0.22), _mats["metal_dark"])
	_cyl(m, "ViseScrew", 0.035, 0.035, 0.3, Vector3(0.62, 1.1, 0.42), _mats["frame"], Vector3(90, 0, 0), 6)
	_box(m, "LampArm", Vector3(0.06, 0.5, 0.06), Vector3(-0.82, 1.62, -0.36), _mats["metal_dark"])
	_box(m, "Lamp", Vector3(0.22, 0.14, 0.22), Vector3(-0.82, 1.92, -0.2), _mats["glow_warm"])
	return m


func _smelter() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Base", Vector3(1.24, 0.3, 1.24), Vector3(0, 0.15, 0), _mats["stone_dark"])
	_box(m, "Body", Vector3(1.0, 1.2, 1.0), Vector3(0, 0.9, 0), _mats["stone"])
	_box(m, "Top", Vector3(0.9, 0.16, 0.9), Vector3(0, 1.57, 0), _mats["stone_dark"])
	_cyl(m, "Chimney", 0.16, 0.26, 1.3, Vector3(0, 2.28, -0.15), _mats["stone_dark"], Vector3.ZERO, 8)
	_cyl(m, "ChimneyBand", 0.27, 0.27, 0.1, Vector3(0, 1.95, -0.15), _mats["copper"], Vector3.ZERO, 8)
	_box(m, "FireMouth", Vector3(0.5, 0.42, 0.06), Vector3(0, 0.82, 0.51), _mats["glow"])
	_box(m, "Lintel", Vector3(0.68, 0.1, 0.09), Vector3(0, 1.07, 0.5), _mats["metal_dark"])
	_box(m, "JambL", Vector3(0.09, 0.42, 0.09), Vector3(-0.29, 0.82, 0.5), _mats["metal_dark"])
	_box(m, "JambR", Vector3(0.09, 0.42, 0.09), Vector3(0.29, 0.82, 0.5), _mats["metal_dark"])
	_cyl(m, "PipeL", 0.06, 0.06, 1.15, Vector3(-0.55, 0.92, 0.22), _mats["copper"], Vector3.ZERO, 6)
	_cyl(m, "PipeR", 0.06, 0.06, 1.15, Vector3(0.55, 0.92, 0.22), _mats["copper"], Vector3.ZERO, 6)
	_box(m, "AshTray", Vector3(0.5, 0.12, 0.3), Vector3(0, 0.06, 0.75), _mats["metal_dark"])
	return m


func _mill() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Base", Vector3(1.5, 0.25, 1.5), Vector3(0, 0.125, 0), _mats["stone"])
	_cyl(m, "Tower", 0.55, 0.8, 2.2, Vector3(0, 1.35, 0), _mats["cream"], Vector3.ZERO, 12)
	_cyl(m, "BandLow", 0.84, 0.84, 0.14, Vector3(0, 0.42, 0), _mats["wood_dark"], Vector3.ZERO, 12)
	_cyl(m, "BandHigh", 0.63, 0.63, 0.12, Vector3(0, 2.1, 0), _mats["wood_dark"], Vector3.ZERO, 12)
	_box(m, "Door", Vector3(0.5, 0.85, 0.1), Vector3(0, 0.72, 0.78), _mats["wood_dark"])
	_box(m, "Window", Vector3(0.3, 0.3, 0.08), Vector3(0, 1.65, 0.62), _mats["glow_warm"])
	_cone(m, "Roof", 0.98, 1.0, Vector3(0, 2.95, 0), _mats["paint_teal"], Vector3.ZERO, 12)
	_cyl(m, "Axle", 0.08, 0.08, 0.55, Vector3(0, 2.32, 0.75), _mats["wood_dark"], Vector3(90, 0, 0), 6)
	var rotor: Node3D = Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0, 2.32, 1.0)
	m.add_child(rotor)
	_sph(rotor, "Hub", 0.17, 0.42, Vector3.ZERO, _mats["frame"], Vector3(90, 0, 0), 8, 4)
	for i in 4:
		var a: float = float(i) * PI * 0.5 + PI * 0.25
		var d: Vector3 = Vector3(-sin(a), cos(a), 0.0)
		var side: Vector3 = Vector3(cos(a), sin(a), 0.0)
		var spar: MeshInstance3D = _box(rotor, "Spar%d" % i, Vector3(0.09, 2.1, 0.09), Vector3.ZERO, _mats["wood_dark"])
		spar.rotation_degrees = Vector3(0, 0, rad_to_deg(a))
		spar.position = d * 1.05
		var sail: MeshInstance3D = _box(rotor, "Sail%d" % i, Vector3(0.44, 1.3, 0.05), Vector3.ZERO, _mats["cream"])
		sail.rotation_degrees = Vector3(0, 0, rad_to_deg(a))
		sail.position = d * 1.3 + side * 0.2 + Vector3(0, 0, 0.04)
	return m


func _sunfowl() -> Node3D:
	var m: Node3D = Node3D.new()
	var body: MeshInstance3D = _sph(m, "Body", 0.34, 0.55, Vector3(0, 0.44, 0), _mats["cream"], Vector3.ZERO, 9, 5)
	body.scale = Vector3(0.85, 0.95, 1.25)
	_sph(m, "Head", 0.2, 0.36, Vector3(0, 0.74, 0.38), _mats["cream"], Vector3.ZERO, 8, 4)
	_cone(m, "Beak", 0.07, 0.2, Vector3(0, 0.72, 0.6), _mats["gold"], Vector3(90, 0, 0), 6)
	_box(m, "Comb", Vector3(0.05, 0.13, 0.2), Vector3(0, 0.94, 0.36), _mats["berry"])
	_sph(m, "Wattle", 0.05, 0.1, Vector3(0, 0.64, 0.55), _mats["berry"], Vector3.ZERO, 6, 3)
	_sph(m, "EyeL", 0.03, 0.06, Vector3(-0.11, 0.79, 0.5), _mats["metal_dark"], Vector3.ZERO, 5, 3)
	_sph(m, "EyeR", 0.03, 0.06, Vector3(0.11, 0.79, 0.5), _mats["metal_dark"], Vector3.ZERO, 5, 3)
	_box(m, "WingL", Vector3(0.08, 0.24, 0.36), Vector3(-0.3, 0.46, -0.02), _mats["plank"], Vector3(0, 0, 8))
	_box(m, "WingR", Vector3(0.08, 0.24, 0.36), Vector3(0.3, 0.46, -0.02), _mats["plank"], Vector3(0, 0, -8))
	for i in 3:
		_box(m, "Tail%d" % i, Vector3(0.07, 0.3, 0.12), Vector3(-0.1 + float(i) * 0.1, 0.62 - 0.02 * float(i), -0.42), _mats["paint_teal" if i == 1 else "leaf"], Vector3(-32, 0, -14 + float(i) * 14))
	_cyl(m, "LegL", 0.025, 0.025, 0.24, Vector3(-0.12, 0.16, 0.02), _mats["brass"], Vector3.ZERO, 5)
	_cyl(m, "LegR", 0.025, 0.025, 0.24, Vector3(0.12, 0.16, 0.02), _mats["brass"], Vector3.ZERO, 5)
	_box(m, "FootL", Vector3(0.13, 0.03, 0.2), Vector3(-0.12, 0.03, 0.06), _mats["brass"])
	_box(m, "FootR", Vector3(0.13, 0.03, 0.2), Vector3(0.12, 0.03, 0.06), _mats["brass"])
	return m


func _skydeer() -> Node3D:
	var m: Node3D = Node3D.new()
	var leg_pos: Array = [Vector3(-0.22, 0, 0.5), Vector3(0.22, 0, 0.5), Vector3(-0.22, 0, -0.5), Vector3(0.22, 0, -0.5)]
	for i in leg_pos.size():
		var p: Vector3 = leg_pos[i]
		_cyl(m, "Leg%d" % i, 0.055, 0.045, 0.72, p + Vector3(0, 0.36, 0), _mats["wood_dark"], Vector3.ZERO, 6)
		_cyl(m, "Hoof%d" % i, 0.07, 0.07, 0.1, p + Vector3(0, 0.05, 0), _mats["metal_dark"], Vector3.ZERO, 6)
	_capsule(m, "Body", 0.32, 1.2, Vector3(0, 0.95, 0), _mats["fur"], Vector3(90, 0, 0))
	_cyl(m, "Neck", 0.13, 0.18, 0.6, Vector3(0, 1.28, 0.62), _mats["fur_light"], Vector3(24, 0, 0), 7)
	_sph(m, "Head", 0.19, 0.38, Vector3(0, 1.6, 0.84), _mats["fur_light"], Vector3.ZERO, 8, 4)
	_sph(m, "Muzzle", 0.1, 0.2, Vector3(0, 1.53, 1.02), _mats["cream"], Vector3.ZERO, 6, 3)
	_sph(m, "Nose", 0.04, 0.08, Vector3(0, 1.54, 1.11), _mats["wood_dark"], Vector3.ZERO, 5, 3)
	_box(m, "EarL", Vector3(0.07, 0.18, 0.05), Vector3(-0.16, 1.78, 0.76), _mats["fur_light"], Vector3(0, 0, 28))
	_box(m, "EarR", Vector3(0.07, 0.18, 0.05), Vector3(0.16, 1.78, 0.76), _mats["fur_light"], Vector3(0, 0, -28))
	_cyl(m, "AntlerL", 0.022, 0.035, 0.52, Vector3(-0.16, 1.98, 0.74), _mats["gold"], Vector3(0, 0, 22), 5)
	_cyl(m, "AntlerR", 0.022, 0.035, 0.52, Vector3(0.16, 1.98, 0.74), _mats["gold"], Vector3(0, 0, -22), 5)
	_box(m, "TineL", Vector3(0.05, 0.2, 0.05), Vector3(-0.28, 2.12, 0.74), _mats["gold"], Vector3(0, 0, -30))
	_box(m, "TineR", Vector3(0.05, 0.2, 0.05), Vector3(0.28, 2.12, 0.74), _mats["gold"], Vector3(0, 0, 30))
	_sph(m, "Tail", 0.08, 0.2, Vector3(0, 1.02, -0.66), _mats["fur_light"], Vector3.ZERO, 6, 3)
	_box(m, "Blanket", Vector3(0.56, 0.06, 0.6), Vector3(0, 1.29, -0.05), _mats["paint_teal"])
	_box(m, "Bundle", Vector3(0.4, 0.2, 0.34), Vector3(0, 1.42, -0.08), _mats["plank"])
	_sph(m, "EyeL", 0.03, 0.06, Vector3(-0.14, 1.63, 0.98), _mats["metal_dark"], Vector3.ZERO, 5, 3)
	_sph(m, "EyeR", 0.03, 0.06, Vector3(0.14, 1.63, 0.98), _mats["metal_dark"], Vector3.ZERO, 5, 3)
	return m


func _person(coat: StandardMaterial3D, skin: StandardMaterial3D, hat: StandardMaterial3D, style: String) -> Node3D:
	var m: Node3D = Node3D.new()
	for i in 2:
		var sx: float = -0.13 if i == 0 else 0.13
		_box(m, "Leg%d" % i, Vector3(0.19, 0.72, 0.22), Vector3(sx, 0.38, 0), _mats["wood_dark"])
		_box(m, "Shoe%d" % i, Vector3(0.21, 0.12, 0.32), Vector3(sx, 0.06, 0.04), _mats["metal_dark"])
	_box(m, "Torso", Vector3(0.52, 0.62, 0.3), Vector3(0, 1.04, 0), coat)
	_box(m, "Belt", Vector3(0.55, 0.09, 0.33), Vector3(0, 0.76, 0), _mats["wood_dark"])
	_box(m, "Buckle", Vector3(0.1, 0.09, 0.04), Vector3(0, 0.76, 0.17), _mats["brass"])
	_box(m, "ArmL", Vector3(0.14, 0.56, 0.18), Vector3(-0.35, 1.04, 0), coat, Vector3(0, 0, -8))
	_box(m, "ArmR", Vector3(0.14, 0.56, 0.18), Vector3(0.35, 1.04, 0), coat, Vector3(0, 0, 8))
	_sph(m, "HandL", 0.07, 0.14, Vector3(-0.4, 0.74, 0.02), skin, Vector3.ZERO, 6, 3)
	_sph(m, "HandR", 0.07, 0.14, Vector3(0.4, 0.74, 0.02), skin, Vector3.ZERO, 6, 3)
	_sph(m, "Head", 0.21, 0.42, Vector3(0, 1.56, 0), skin, Vector3.ZERO, 9, 5)
	_box(m, "Hair", Vector3(0.4, 0.12, 0.36), Vector3(0, 1.72, -0.04), _mats["hair"])
	_sph(m, "EyeL", 0.028, 0.056, Vector3(-0.08, 1.59, 0.19), _mats["metal_dark"], Vector3.ZERO, 5, 3)
	_sph(m, "EyeR", 0.028, 0.056, Vector3(0.08, 1.59, 0.19), _mats["metal_dark"], Vector3.ZERO, 5, 3)
	match style:
		"straw":
			_cyl(m, "HatBrim", 0.44, 0.44, 0.04, Vector3(0, 1.78, 0), hat, Vector3.ZERO, 12)
			_cone(m, "HatTop", 0.25, 0.26, Vector3(0, 1.93, 0), hat, Vector3.ZERO, 10)
			_box(m, "HatBand", Vector3(0.42, 0.06, 0.42), Vector3(0, 1.82, 0), _mats["berry"])
		"cap":
			_sph(m, "Cap", 0.23, 0.26, Vector3(0, 1.76, 0), hat, Vector3.ZERO, 9, 4)
			_box(m, "Brim", Vector3(0.38, 0.04, 0.24), Vector3(0, 1.72, 0.2), hat)
		"hood":
			_sph(m, "Hood", 0.27, 0.4, Vector3(0, 1.58, -0.08), hat, Vector3.ZERO, 9, 4)
			_box(m, "Shawl", Vector3(0.54, 0.14, 0.34), Vector3(0, 1.32, 0), hat)
		"beanie":
			_sph(m, "Beanie", 0.225, 0.28, Vector3(0, 1.74, 0), hat, Vector3.ZERO, 9, 4)
			_sph(m, "Pom", 0.07, 0.14, Vector3(0, 1.9, 0), _mats["cream"], Vector3.ZERO, 6, 3)
	return m


func _npc_mira() -> Node3D:
	return _person(_mats["paint_green"], _mats["skin"], _mats["gold"], "straw")


func _npc_odo() -> Node3D:
	return _person(_mats["copper"], _mats["skin_dark"], _mats["paint_teal"], "cap")


func _npc_sena() -> Node3D:
	return _person(_mats["paint_teal"], _mats["skin"], _mats["berry"], "hood")


func _npc_taro() -> Node3D:
	return _person(_mats["leaf"], _mats["skin_dark"], _mats["berry"], "beanie")


func _oven() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Base", Vector3(1.44, 0.36, 1.34), Vector3(0, 0.18, 0), _mats["stone_dark"])
	_sph(m, "Dome", 0.72, 0.95, Vector3(0, 0.92, 0), _mats["stone"], Vector3.ZERO, 10, 5)
	_box(m, "Mouth", Vector3(0.46, 0.34, 0.08), Vector3(0, 0.72, 0.68), _mats["glow"])
	_box(m, "Arch", Vector3(0.62, 0.09, 0.1), Vector3(0, 0.93, 0.66), _mats["cream"])
	_box(m, "ArchL", Vector3(0.08, 0.34, 0.1), Vector3(-0.27, 0.72, 0.66), _mats["cream"])
	_box(m, "ArchR", Vector3(0.08, 0.34, 0.1), Vector3(0.27, 0.72, 0.66), _mats["cream"])
	_cyl(m, "Chimney", 0.14, 0.18, 0.9, Vector3(0, 1.6, -0.32), _mats["stone_dark"], Vector3.ZERO, 8)
	_cyl(m, "ChimneyCap", 0.22, 0.22, 0.07, Vector3(0, 2.07, -0.32), _mats["copper"], Vector3.ZERO, 8)
	_box(m, "PeelHandle", Vector3(0.06, 0.06, 1.1), Vector3(1.02, 0.5, 0.2), _mats["wood_dark"], Vector3(-12, 0, 0))
	_box(m, "PeelBlade", Vector3(0.3, 0.04, 0.34), Vector3(1.02, 0.61, -0.5), _mats["frame"], Vector3(-12, 0, 0))
	_box(m, "SideTable", Vector3(0.5, 0.08, 0.8), Vector3(0.98, 0.44, 0.2), _mats["plank"])
	return m

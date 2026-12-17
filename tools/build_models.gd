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
		"airship": _airship,
		"cottage": _cottage,
		"greenhouse": _greenhouse,
		"solar_lantern": _solar_lantern,
		"solar_flower": _solar_flower,
		"solar_tree": _solar_tree,
		"sun_bench": _sun_bench,
		"solar_fountain": _solar_fountain,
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

func _mat(key: String, color: Color, metallic: float = 0.0, roughness: float = 0.85, emission: Color = Color(0, 0, 0), energy: float = 0.0, albedo_tex: ImageTexture = null) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if albedo_tex != null:
		m.albedo_texture = albedo_tex
		m.uv1_scale = Vector3(1, 1, 1)
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	_mats[key] = m
	return m


# --- Texture helpers -------------------------------------------------------

func _make_noise_texture(size: int, freq: float, color_a: Color, color_b: Color) -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = freq
	noise.fractal_octaves = 3
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for x in range(size):
		for y in range(size):
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			img.set_pixel(x, y, color_a.lerp(color_b, n))
	return ImageTexture.create_from_image(img)


func _make_grain_texture(size: int, color_a: Color, color_b: Color) -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.03
	noise.fractal_octaves = 4
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for x in range(size):
		for y in range(size):
			var n: float = noise.get_noise_2d(float(x) * 2.0, float(y) * 0.4) * 0.5 + 0.5
			var grain: float = noise.get_noise_2d(float(x) * 6.0, float(y) * 0.2) * 0.2 + 0.8
			img.set_pixel(x, y, color_a.lerp(color_b, clampf(n * grain, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _make_speckle_texture(size: int, base: Color, speck: Color, density: float) -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.15
	noise.fractal_octaves = 2
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for x in range(size):
		for y in range(size):
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var c: Color = base
			if n > density:
				c = speck.lerp(base, (n - density) / (1.0 - density) * 0.5)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _make_brushed_texture(size: int, color_a: Color, color_b: Color) -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.02
	noise.fractal_octaves = 2
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for x in range(size):
		for y in range(size):
			var n: float = noise.get_noise_2d(float(x) * 0.5, float(y) * 8.0) * 0.5 + 0.5
			var brush: float = noise.get_noise_2d(float(x) * 0.3, float(y) * 12.0) * 0.15 + 0.85
			img.set_pixel(x, y, color_a.lerp(color_b, clampf(n * brush, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _make_vein_texture(size: int, color_a: Color, color_b: Color) -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.08
	noise.fractal_octaves = 4
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for x in range(size):
		for y in range(size):
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var vein: float = 1.0 - abs(noise.get_noise_2d(float(x) * 3.0, float(y) * 3.0))
			vein = pow(vein, 4.0)
			var c: Color = color_a.lerp(color_b, n * 0.6)
			if vein > 0.7:
				c = color_b.lerp(color_a, (vein - 0.7) * 3.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _make_grid_texture(size: int, cell_color: Color, line_color: Color, cells: int) -> ImageTexture:
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var cell_size: int = size / cells
	for x in range(size):
		for y in range(size):
			var cx: int = x % cell_size
			var cy: int = y % cell_size
			var is_line: bool = cx < 2 or cy < 2
			img.set_pixel(x, y, line_color if is_line else cell_color)
	return ImageTexture.create_from_image(img)


func _make_fur_texture(size: int, color_a: Color, color_b: Color) -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.2
	noise.fractal_octaves = 3
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for x in range(size):
		for y in range(size):
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var strand: float = noise.get_noise_2d(float(x) * 4.0, float(y) * 0.5) * 0.3 + 0.7
			img.set_pixel(x, y, color_a.lerp(color_b, clampf(n * strand, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _make_weave_texture(size: int, color_a: Color, color_b: Color) -> ImageTexture:
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var weave: int = 4
	for i in range(size * size):
		var x: int = i % size
		var y: int = i / size
		var wx: int = (x / weave) % 2
		var wy: int = (y / weave) % 2
		var is_thread: bool = (x % weave < 2) or (y % weave < 2)
		var c: Color = color_a if (wx == wy) else color_b
		if is_thread:
			c = c.lightened(0.05)
		img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _setup_palette() -> void:
	var wood_tex: ImageTexture = _make_grain_texture(64, Color(0.48, 0.31, 0.17), Color(0.32, 0.20, 0.10))
	var stone_tex: ImageTexture = _make_speckle_texture(64, Color(0.55, 0.56, 0.58), Color(0.42, 0.43, 0.45), 0.72)
	var metal_tex: ImageTexture = _make_brushed_texture(64, Color(0.23, 0.25, 0.28), Color(0.32, 0.34, 0.37))
	var leaf_tex: ImageTexture = _make_vein_texture(64, Color(0.15, 0.43, 0.22), Color(0.08, 0.28, 0.14))
	var soil_tex: ImageTexture = _make_speckle_texture(64, Color(0.30, 0.21, 0.13), Color(0.42, 0.30, 0.18), 0.6)
	var solar_tex: ImageTexture = _make_grid_texture(64, Color(0.05, 0.13, 0.34), Color(0.08, 0.18, 0.42), 4)
	var fur_tex: ImageTexture = _make_fur_texture(64, Color(0.68, 0.50, 0.34), Color(0.52, 0.36, 0.22))
	var skin_tex: ImageTexture = _make_noise_texture(64, 0.06, Color(0.86, 0.66, 0.50), Color(0.78, 0.58, 0.42))
	var fabric_tex: ImageTexture = _make_weave_texture(64, Color(0.92, 0.88, 0.78), Color(0.85, 0.80, 0.70))
	_mats.clear()
	_mat("wood", Color(0.48, 0.31, 0.17), 0.0, 0.9, Color(0, 0, 0), 0.0, wood_tex)
	_mat("wood_dark", Color(0.30, 0.19, 0.11), 0.0, 0.9, Color(0, 0, 0), 0.0, wood_tex)
	_mat("plank", Color(0.70, 0.52, 0.31), 0.0, 0.85, Color(0, 0, 0), 0.0, wood_tex)
	_mat("cream", Color(0.92, 0.88, 0.78), 0.0, 0.75, Color(0, 0, 0), 0.0, fabric_tex)
	_mat("leaf", Color(0.15, 0.43, 0.22), 0.0, 0.9, Color(0, 0, 0), 0.0, leaf_tex)
	_mat("leaf_light", Color(0.30, 0.60, 0.28), 0.0, 0.9, Color(0, 0, 0), 0.0, leaf_tex)
	_mat("leaf_dark", Color(0.10, 0.33, 0.20), 0.0, 0.9, Color(0, 0, 0), 0.0, leaf_tex)
	_mat("stone", Color(0.55, 0.56, 0.58), 0.0, 0.95, Color(0, 0, 0), 0.0, stone_tex)
	_mat("stone_dark", Color(0.37, 0.39, 0.42), 0.0, 0.95, Color(0, 0, 0), 0.0, stone_tex)
	_mat("soil", Color(0.30, 0.21, 0.13), 0.0, 1.0, Color(0, 0, 0), 0.0, soil_tex)
	_mat("soil_light", Color(0.40, 0.29, 0.18), 0.0, 1.0, Color(0, 0, 0), 0.0, soil_tex)
	_mat("metal_dark", Color(0.23, 0.25, 0.28), 0.6, 0.5, Color(0, 0, 0), 0.0, metal_tex)
	_mat("frame", Color(0.80, 0.82, 0.86), 0.75, 0.35, Color(0, 0, 0), 0.0, metal_tex)
	_mat("solar", Color(0.05, 0.13, 0.34), 0.55, 0.15, Color(0, 0, 0), 0.0, solar_tex)
	_mat("fur", Color(0.68, 0.50, 0.34), 0.0, 0.95, Color(0, 0, 0), 0.0, fur_tex)
	_mat("fur_light", Color(0.90, 0.82, 0.68), 0.0, 0.95, Color(0, 0, 0), 0.0, fur_tex)
	_mat("skin", Color(0.86, 0.66, 0.50), 0.0, 0.8, Color(0, 0, 0), 0.0, skin_tex)
	_mat("skin_dark", Color(0.56, 0.39, 0.27), 0.0, 0.8, Color(0, 0, 0), 0.0, skin_tex)
	# Non-textured materials (flat colors are fine for these).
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
	_mat("hair", Color(0.20, 0.14, 0.10), 0.0, 0.9)
	# Solar-punk palette additions.
	_mat("ivory", Color(0.96, 0.93, 0.84), 0.0, 0.7)
	_mat("paint_blue", Color(0.18, 0.42, 0.62), 0.1, 0.55)
	_mat("terracotta", Color(0.72, 0.36, 0.22), 0.0, 0.8)
	_mat("moss", Color(0.34, 0.52, 0.22), 0.0, 0.95)
	_mat("petal", Color(0.98, 0.72, 0.22), 0.0, 0.7)
	_mat("sunset", Color(0.96, 0.52, 0.24), 0.0, 0.75)
	_mat("bark_light", Color(0.62, 0.48, 0.34), 0.0, 0.9)
	_mat("glass", Color(0.52, 0.86, 0.90), 0.2, 0.15, Color(0.30, 0.75, 0.85), 0.35)
	_mat("sun_glow", Color(1.0, 0.80, 0.32), 0.0, 0.4, Color(1.0, 0.70, 0.25), 1.5)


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
	mesh.radius = maxf(h, r * 2.0)
	mesh.radial_segments = 8
	mesh.rings = 2
	return _add(parent, n, mesh, pos, mat, rot_deg)


func _torus(parent: Node3D, n: String, inner_r: float, outer_r: float, pos: Vector3, mat: StandardMaterial3D, rot_deg: Vector3 = Vector3.ZERO, rings: int = 16, ring_segs: int = 6) -> MeshInstance3D:
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = inner_r
	mesh.outer_radius = outer_r
	mesh.rings = rings
	mesh.ring_segments = ring_segs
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
	# Glowing sun pods: the tree gives light at dusk.
	_sph(m, "SunPodA", 0.16, 0.32, Vector3(0.95, 4.55, 0.85), _mats["sun_glow"], Vector3.ZERO, 6, 3)
	_sph(m, "SunPodB", 0.14, 0.28, Vector3(-0.95, 4.7, 0.45), _mats["sun_glow"], Vector3.ZERO, 6, 3)
	_sph(m, "SunPodC", 0.13, 0.26, Vector3(0.2, 5.1, 1.15), _mats["sun_glow"], Vector3.ZERO, 6, 3)
	_sph(m, "SunPodD", 0.12, 0.24, Vector3(-0.4, 5.05, -1.0), _mats["sun_glow"], Vector3.ZERO, 6, 3)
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
	# Brass sun mark on the control box.
	_sph(m, "SunMark", 0.08, 0.16, Vector3(0.42, 0.68, 0.0), _mats["sun_glow"], Vector3.ZERO, 6, 3)
	return m


func _wind_turbine() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Foundation", Vector3(1.1, 0.24, 1.1), Vector3(0, 0.12, 0), _mats["stone"])
	_cyl(m, "TowerBase", 0.26, 0.34, 0.4, Vector3(0, 0.44, 0), _mats["paint_teal"], Vector3.ZERO, 10)
	_cyl(m, "Tower", 0.10, 0.22, 4.1, Vector3(0, 2.65, 0), _mats["cream"], Vector3.ZERO, 10)
	_cyl(m, "TowerBandA", 0.205, 0.215, 0.18, Vector3(0, 1.25, 0), _mats["paint_teal"], Vector3.ZERO, 10)
	_cyl(m, "TowerBandB", 0.155, 0.165, 0.16, Vector3(0, 3.45, 0), _mats["paint_teal"], Vector3.ZERO, 10)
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


# --- Solar-punk world and decor models --------------------------------------

func _airship() -> Node3D:
	var m: Node3D = Node3D.new()
	# Landing skids and hull.
	for i in 2:
		var sx: float = -0.62 if i == 0 else 0.62
		_box(m, "Skid%d" % i, Vector3(0.16, 0.16, 2.9), Vector3(sx, 0.08, 0), _mats["wood_dark"])
		for j in 2:
			_box(m, "Strut%d_%d" % [i, j], Vector3(0.12, 0.5, 0.12), Vector3(sx, 0.35, -0.85 + float(j) * 1.7), _mats["brass"])
	_box(m, "HullLow", Vector3(1.3, 0.42, 2.7), Vector3(0, 0.72, -0.05), _mats["wood"])
	_box(m, "HullTrim", Vector3(1.42, 0.1, 2.84), Vector3(0, 0.93, -0.05), _mats["brass"])
	_box(m, "Bow", Vector3(0.5, 0.34, 0.7), Vector3(0, 0.78, 1.55), _mats["copper"], Vector3(-18, 0, 0))
	_box(m, "Cabin", Vector3(1.5, 0.62, 2.2), Vector3(0, 1.28, -0.1), _mats["paint_green"])
	_box(m, "CabinStripe", Vector3(1.54, 0.1, 2.24), Vector3(0, 1.02, -0.1), _mats["ivory"])
	_box(m, "Deck", Vector3(1.66, 0.12, 2.4), Vector3(0, 1.64, -0.1), _mats["plank"])
	_box(m, "RailL", Vector3(0.07, 0.34, 2.2), Vector3(-0.78, 1.86, -0.1), _mats["brass"])
	_box(m, "RailR", Vector3(0.07, 0.34, 2.2), Vector3(0.78, 1.86, -0.1), _mats["brass"])
	for i in 3:
		var z: float = -0.85 + float(i) * 0.72
		_box(m, "WinL%d" % i, Vector3(0.05, 0.3, 0.42), Vector3(-0.76, 1.32, z), _mats["glow_warm"])
		_box(m, "WinR%d" % i, Vector3(0.05, 0.3, 0.42), Vector3(0.76, 1.32, z), _mats["glow_warm"])
	_box(m, "BowLamp", Vector3(0.26, 0.26, 0.26), Vector3(0, 1.08, 1.9), _mats["glow_warm"])
	# Envelope with leaf patches and brass bands.
	var env: MeshInstance3D = _sph(m, "Envelope", 2.0, 4.0, Vector3(0, 5.35, -0.2), _mats["ivory"], Vector3.ZERO, 12, 6)
	env.scale = Vector3(0.86, 0.82, 1.95)
	var leaf_a: MeshInstance3D = _sph(m, "LeafPatchA", 0.9, 1.8, Vector3(-0.72, 6.35, 0.7), _mats["leaf_light"], Vector3.ZERO, 9, 4)
	leaf_a.scale = Vector3(0.72, 0.6, 1.5)
	var leaf_b: MeshInstance3D = _sph(m, "LeafPatchB", 0.9, 1.8, Vector3(0.7, 6.42, -0.9), _mats["paint_teal"], Vector3.ZERO, 9, 4)
	leaf_b.scale = Vector3(0.68, 0.58, 1.35)
	var leaf_c: MeshInstance3D = _sph(m, "LeafPatchC", 0.8, 1.6, Vector3(0.55, 6.25, 1.25), _mats["paint_green"], Vector3.ZERO, 9, 4)
	leaf_c.scale = Vector3(0.6, 0.55, 1.2)
	var bands: Array = [[-1.55, 1.42, "paint_teal"], [-0.1, 1.74, "brass"], [1.35, 1.48, "paint_teal"]]
	for i in bands.size():
		var b: Array = bands[i]
		_cyl(m, "Band%d" % i, float(b[1]), float(b[1]), 0.2, Vector3(0, 5.35, -0.2 + float(b[0])), _mats[str(b[2])], Vector3(90, 0, 0), 14)
	# Tail fins and solar wings.
	_box(m, "FinTop", Vector3(0.12, 1.6, 1.5), Vector3(0, 6.7, -3.05), _mats["paint_teal"], Vector3(-18, 0, 0))
	_box(m, "FinTopSolar", Vector3(0.07, 0.7, 1.0), Vector3(0, 6.85, -3.1), _mats["solar"], Vector3(-18, 0, 0))
	_box(m, "FinL", Vector3(1.5, 0.12, 1.4), Vector3(-1.25, 5.35, -3.05), _mats["paint_green"], Vector3(0, 0, 16))
	_box(m, "FinR", Vector3(1.5, 0.12, 1.4), Vector3(1.25, 5.35, -3.05), _mats["paint_green"], Vector3(0, 0, -16))
	_box(m, "FinTipL", Vector3(0.36, 0.16, 1.44), Vector3(-1.95, 5.14, -3.05), _mats["gold"], Vector3(0, 0, 16))
	_box(m, "FinTipR", Vector3(0.36, 0.16, 1.44), Vector3(1.95, 5.14, -3.05), _mats["gold"], Vector3(0, 0, -16))
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		_box(m, "WingFrame%d" % i, Vector3(1.75, 0.07, 1.15), Vector3(side * 1.75, 1.62, -0.2), _mats["frame"], Vector3(0, 0, side * -12.0))
		_box(m, "WingCellA%d" % i, Vector3(0.72, 0.07, 0.96), Vector3(side * 1.45, 1.69, -0.2), _mats["solar"], Vector3(0, 0, side * -12.0))
		_box(m, "WingCellB%d" % i, Vector3(0.72, 0.07, 0.96), Vector3(side * 2.22, 1.52, -0.2), _mats["solar"], Vector3(0, 0, side * -12.0))
		_cyl(m, "WingStrut%d" % i, 0.045, 0.045, 1.1, Vector3(side * 1.25, 1.42, -0.2), _mats["brass"], Vector3(0, 0, side * -58.0), 6)
	# Rigging.
	for i in 4:
		var rx: float = -0.62 if i % 2 == 0 else 0.62
		var rz: float = -0.95 if i < 2 else 0.75
		_cyl(m, "Rig%d" % i, 0.035, 0.045, 2.15, Vector3(rx, 2.72, rz - 0.2), _mats["brass"], Vector3(0, 0, -6.0 if rx > 0.0 else 6.0), 6)
	# Rear propeller.
	var rotor: Node3D = Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0, 1.25, -1.45)
	m.add_child(rotor)
	_sph(rotor, "Hub", 0.16, 0.4, Vector3.ZERO, _mats["brass"], Vector3(90, 0, 0), 8, 4)
	for i in 3:
		var a: float = float(i) * TAU / 3.0
		var d: Vector3 = Vector3(-sin(a), cos(a), 0.0)
		var blade: MeshInstance3D = _box(rotor, "Blade%d" % i, Vector3(0.22, 1.25, 0.06), Vector3.ZERO, _mats["plank"])
		blade.rotation_degrees = Vector3(0, 0, rad_to_deg(a))
		blade.position = d * 0.62
	# Mast flag and tail light.
	_cyl(m, "Mast", 0.035, 0.05, 1.0, Vector3(0, 7.85, 0.9), _mats["wood_dark"], Vector3.ZERO, 6)
	_box(m, "Flag", Vector3(0.62, 0.34, 0.05), Vector3(0.32, 8.15, 0.9), _mats["sunset"])
	_sph(m, "TopLight", 0.14, 0.28, Vector3(0, 8.15, -2.9), _mats["sun_glow"], Vector3.ZERO, 6, 3)
	return m


func _cottage() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Foundation", Vector3(4.5, 0.5, 3.9), Vector3(0, 0.25, 0), _mats["stone"])
	_box(m, "Step", Vector3(1.4, 0.2, 0.6), Vector3(0, 0.1, 2.2), _mats["stone_dark"])
	_box(m, "Walls", Vector3(4.0, 2.2, 3.4), Vector3(0, 1.62, 0), _mats["ivory"])
	var corners: Array = [Vector3(-1.98, 0, -1.68), Vector3(1.98, 0, -1.68), Vector3(-1.98, 0, 1.68), Vector3(1.98, 0, 1.68)]
	for i in corners.size():
		_box(m, "Post%d" % i, Vector3(0.24, 2.3, 0.24), corners[i] + Vector3(0, 1.62, 0), _mats["wood_dark"])
		_box(m, "PostCap%d" % i, Vector3(0.32, 0.14, 0.32), corners[i] + Vector3(0, 2.8, 0), _mats["plank"])
	_box(m, "Beam", Vector3(4.3, 0.18, 3.7), Vector3(0, 2.76, 0), _mats["plank"])
	# Door.
	_box(m, "DoorFrame", Vector3(1.14, 1.9, 0.12), Vector3(0, 1.45, 1.72), _mats["plank"])
	_box(m, "Door", Vector3(0.9, 1.7, 0.14), Vector3(0, 1.4, 1.76), _mats["wood"])
	_box(m, "DoorPanel", Vector3(0.5, 0.7, 0.05), Vector3(0, 1.7, 1.84), _mats["wood_dark"])
	_sph(m, "Knob", 0.07, 0.14, Vector3(0.32, 1.35, 1.86), _mats["brass"], Vector3.ZERO, 6, 3)
	_box(m, "DoorLamp", Vector3(0.22, 0.26, 0.2), Vector3(0.82, 2.05, 1.78), _mats["glow_warm"])
	# Windows with shutters and flower boxes.
	for i in 2:
		var sx: float = -1.25 if i == 0 else 1.25
		_box(m, "WinFrame%d" % i, Vector3(1.1, 0.98, 0.1), Vector3(sx, 1.72, 1.71), _mats["plank"])
		_box(m, "Win%d" % i, Vector3(0.86, 0.74, 0.06), Vector3(sx, 1.72, 1.77), _mats["glow_warm"])
		_box(m, "WinBar%d" % i, Vector3(0.06, 0.78, 0.08), Vector3(sx, 1.72, 1.79), _mats["wood_dark"])
		_box(m, "ShutterL%d" % i, Vector3(0.24, 0.84, 0.08), Vector3(sx - 0.7, 1.72, 1.74), _mats["paint_teal"])
		_box(m, "ShutterR%d" % i, Vector3(0.24, 0.84, 0.08), Vector3(sx + 0.7, 1.72, 1.74), _mats["paint_teal"])
		_box(m, "FlowerBox%d" % i, Vector3(1.08, 0.24, 0.3), Vector3(sx, 1.14, 1.86), _mats["wood_dark"])
		for j in 3:
			_sph(m, "Flower%d_%d" % [i, j], 0.14, 0.28, Vector3(sx - 0.32 + float(j) * 0.32, 1.32, 1.88), _mats["petal"] if j == 1 else _mats["leaf_light"], Vector3.ZERO, 6, 3)
	# Living roof: rounded green canopy with skylight and chimney.
	var roof: MeshInstance3D = _sph(m, "Roof", 2.7, 5.4, Vector3(0, 3.1, -0.1), _mats["leaf"], Vector3.ZERO, 10, 5)
	roof.scale = Vector3(0.94, 0.42, 0.82)
	var roof_a: MeshInstance3D = _sph(m, "RoofA", 1.3, 2.6, Vector3(-1.1, 3.2, 0.55), _mats["leaf_light"], Vector3.ZERO, 8, 4)
	roof_a.scale = Vector3(1.0, 0.6, 0.9)
	var roof_b: MeshInstance3D = _sph(m, "RoofB", 1.25, 2.5, Vector3(1.05, 3.16, -0.5), _mats["leaf_dark"], Vector3.ZERO, 8, 4)
	roof_b.scale = Vector3(1.0, 0.58, 0.95)
	var roof_c: MeshInstance3D = _sph(m, "RoofC", 1.0, 2.0, Vector3(0.3, 3.36, 0.75), _mats["moss"], Vector3.ZERO, 8, 4)
	roof_c.scale = Vector3(1.0, 0.5, 0.85)
	_box(m, "Skylight", Vector3(1.1, 0.12, 0.8), Vector3(-0.7, 3.9, 0.3), _mats["frame"], Vector3(-20, 0, 0))
	_box(m, "SkylightGlass", Vector3(0.92, 0.08, 0.62), Vector3(-0.7, 3.96, 0.3), _mats["solar"], Vector3(-20, 0, 0))
	_box(m, "Chimney", Vector3(0.52, 1.25, 0.52), Vector3(1.35, 3.55, -0.75), _mats["stone_dark"])
	_box(m, "ChimneyCap", Vector3(0.72, 0.12, 0.72), Vector3(1.35, 4.22, -0.75), _mats["copper"])
	_box(m, "ChimneyBand", Vector3(0.6, 0.12, 0.6), Vector3(1.35, 3.72, -0.75), _mats["brass"])
	_cyl(m, "VanePole", 0.03, 0.04, 0.9, Vector3(-0.2, 4.45, -0.2), _mats["brass"], Vector3.ZERO, 6)
	_sph(m, "VaneSun", 0.2, 0.4, Vector3(-0.2, 4.95, -0.2), _mats["sun_glow"], Vector3.ZERO, 7, 3)
	# Porch.
	for i in 2:
		var px: float = -0.75 if i == 0 else 0.75
		_box(m, "PorchPost%d" % i, Vector3(0.14, 2.1, 0.14), Vector3(px, 1.25, 2.28), _mats["wood_dark"])
	_box(m, "PorchRoof", Vector3(1.9, 0.12, 0.9), Vector3(0, 2.3, 2.15), _mats["plank"], Vector3(-12, 0, 0))
	_box(m, "PorchLamp", Vector3(0.2, 0.24, 0.2), Vector3(0, 2.08, 2.5), _mats["glow_warm"])
	return m


func _greenhouse() -> Node3D:
	var m: Node3D = Node3D.new()
	_box(m, "Base", Vector3(4.4, 0.42, 4.4), Vector3(0, 0.21, 0), _mats["stone"])
	_box(m, "BaseTrim", Vector3(4.6, 0.14, 4.6), Vector3(0, 0.44, 0), _mats["stone_dark"])
	_box(m, "Soil", Vector3(3.8, 0.16, 3.8), Vector3(0, 0.56, 0), _mats["soil"])
	# See-through glass dome (the one place where the game uses alpha).
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.resource_name = "glass_pane"
	glass.albedo_color = Color(0.60, 0.90, 0.95, 0.34)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.metallic = 0.25
	glass.emission_enabled = true
	glass.emission = Color(0.35, 0.80, 0.85)
	glass.emission_energy_multiplier = 0.25
	var dome: MeshInstance3D = _sph(m, "GlassDome", 2.0, 4.0, Vector3(0, 1.05, 0), glass, Vector3.ZERO, 14, 7)
	dome.scale = Vector3(1.0, 0.86, 1.0)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Brass ribs that follow the dome.
	_torus(m, "Rib0", 1.93, 2.05, Vector3(0, 0.98, 0), _mats["brass"], Vector3.ZERO, 18, 6)
	_torus(m, "Rib1", 1.86, 1.98, Vector3(0, 1.5, 0), _mats["brass"], Vector3.ZERO, 18, 6)
	_torus(m, "Rib2", 1.59, 1.71, Vector3(0, 2.0, 0), _mats["brass"], Vector3.ZERO, 16, 6)
	_torus(m, "Rib3", 1.09, 1.21, Vector3(0, 2.45, 0), _mats["brass"], Vector3.ZERO, 14, 6)
	_box(m, "DoorFrame", Vector3(1.2, 1.55, 0.16), Vector3(0, 1.2, 1.92), _mats["brass"])
	_box(m, "DoorGlass", Vector3(0.92, 1.3, 0.08), Vector3(0, 1.2, 1.98), _mats["glow_warm"])
	_sph(m, "DoorKnob", 0.07, 0.14, Vector3(0.36, 1.15, 2.04), _mats["brass"], Vector3.ZERO, 6, 3)
	# Plants and a small sun tree inside.
	var spots: Array = [Vector3(-0.9, 0.6, -0.5), Vector3(0.8, 0.6, -0.7), Vector3(0.5, 0.6, 0.8), Vector3(-0.8, 0.6, 0.7), Vector3(0, 0.6, -0.1)]
	for i in spots.size():
		var p: Vector3 = spots[i]
		if i == 4:
			_cyl(m, "TreeTrunk", 0.1, 0.16, 1.5, p + Vector3(0, 0.75, 0), _mats["bark_light"], Vector3.ZERO, 7)
			_sph(m, "TreeCrown", 0.85, 1.5, p + Vector3(0, 1.95, 0), _mats["leaf_light"], Vector3.ZERO, 9, 4)
			_sph(m, "TreePodA", 0.15, 0.3, p + Vector3(0.55, 1.75, 0.4), _mats["sun_glow"], Vector3.ZERO, 6, 3)
			_sph(m, "TreePodB", 0.13, 0.26, p + Vector3(-0.5, 2.05, -0.3), _mats["sun_glow"], Vector3.ZERO, 6, 3)
		else:
			_sph(m, "Plant%d" % i, 0.34, 0.55, p + Vector3(0, 0.3, 0), _mats["leaf"] if i % 2 == 0 else _mats["leaf_light"], Vector3.ZERO, 7, 3)
			_sph(m, "Bloom%d" % i, 0.15, 0.3, p + Vector3(0.05, 0.68, 0.05), _mats["petal"] if i % 2 == 0 else _mats["berry"], Vector3.ZERO, 6, 3)
	_sph(m, "TopFinial", 0.22, 0.44, Vector3(0, 2.9, 0), _mats["sun_glow"], Vector3.ZERO, 7, 3)
	return m


func _solar_lantern() -> Node3D:
	var m: Node3D = Node3D.new()
	_cyl(m, "Base", 0.26, 0.36, 0.28, Vector3(0, 0.14, 0), _mats["stone"], Vector3.ZERO, 8)
	_cyl(m, "BaseTrim", 0.31, 0.31, 0.08, Vector3(0, 0.3, 0), _mats["brass"], Vector3.ZERO, 10)
	_cyl(m, "Post", 0.07, 0.11, 2.3, Vector3(0, 1.48, 0), _mats["wood_dark"], Vector3.ZERO, 8)
	_cyl(m, "PostRingA", 0.12, 0.12, 0.09, Vector3(0, 0.72, 0), _mats["brass"], Vector3.ZERO, 8)
	_cyl(m, "PostRingB", 0.115, 0.115, 0.09, Vector3(0, 1.85, 0), _mats["brass"], Vector3.ZERO, 8)
	# Curved arm with hanging lantern.
	_box(m, "Arm", Vector3(0.95, 0.09, 0.09), Vector3(0.36, 2.62, 0), _mats["brass"])
	_cyl(m, "Hook", 0.025, 0.025, 0.22, Vector3(0.72, 2.5, 0), _mats["brass"], Vector3.ZERO, 5)
	_cone(m, "LanternTop", 0.24, 0.18, Vector3(0.72, 2.36, 0), _mats["brass"], Vector3.ZERO, 8)
	_box(m, "LanternGlow", Vector3(0.3, 0.38, 0.3), Vector3(0.72, 2.12, 0), _mats["glow_warm"])
	_box(m, "LanternFoot", Vector3(0.34, 0.07, 0.34), Vector3(0.72, 1.9, 0), _mats["brass"])
	for i in 4:
		var sx: float = -0.17 if i % 2 == 0 else 0.17
		var sz: float = -0.17 if i < 2 else 0.17
		_box(m, "LanternBar%d" % i, Vector3(0.04, 0.42, 0.04), Vector3(0.72 + sx, 2.12, sz), _mats["brass"])
	# Solar cap on top of the post.
	_box(m, "SolarFrame", Vector3(0.62, 0.07, 0.5), Vector3(0, 2.86, 0), _mats["frame"], Vector3(-16, 0, 0))
	_box(m, "SolarCell", Vector3(0.48, 0.05, 0.36), Vector3(0, 2.91, 0), _mats["solar"], Vector3(-16, 0, 0))
	_sph(m, "CapLight", 0.08, 0.16, Vector3(0, 3.02, -0.1), _mats["sun_glow"], Vector3.ZERO, 6, 3)
	# Flower basket on the other side.
	_box(m, "BasketArm", Vector3(0.5, 0.08, 0.08), Vector3(-0.24, 2.35, 0), _mats["brass"])
	_sph(m, "Basket", 0.24, 0.3, Vector3(-0.5, 2.05, 0), _mats["plank"], Vector3.ZERO, 7, 3)
	_sph(m, "BasketLeaf", 0.29, 0.3, Vector3(-0.5, 2.18, 0), _mats["leaf_light"], Vector3.ZERO, 7, 3)
	_sph(m, "BasketBloomA", 0.09, 0.18, Vector3(-0.4, 2.32, 0.12), _mats["petal"], Vector3.ZERO, 5, 3)
	_sph(m, "BasketBloomB", 0.08, 0.16, Vector3(-0.62, 2.3, -0.08), _mats["berry"], Vector3.ZERO, 5, 3)
	return m


func _solar_flower() -> Node3D:
	var m: Node3D = Node3D.new()
	_cone(m, "Stem", 0.075, 1.35, Vector3(0, 0.675, 0), _mats["paint_green"], Vector3.ZERO, 7)
	var leaf_a: MeshInstance3D = _sph(m, "LeafA", 0.3, 0.6, Vector3(0.3, 0.5, 0.05), _mats["leaf_light"], Vector3(0, 0, -32), 7, 3)
	leaf_a.scale = Vector3(1.5, 0.5, 0.9)
	var leaf_b: MeshInstance3D = _sph(m, "LeafB", 0.28, 0.56, Vector3(-0.28, 0.72, -0.08), _mats["leaf"], Vector3(0, 30, 32), 7, 3)
	leaf_b.scale = Vector3(1.5, 0.5, 0.9)
	# Side bloom.
	_cyl(m, "SideStem", 0.035, 0.045, 0.62, Vector3(-0.22, 0.92, 0.12), _mats["paint_green"], Vector3(0, 0, 34), 6)
	_sph(m, "SideCore", 0.13, 0.26, Vector3(-0.42, 1.18, 0.16), _mats["sun_glow"], Vector3.ZERO, 6, 3)
	for i in 6:
		var a: float = float(i) * TAU / 6.0
		var petal: MeshInstance3D = _sph(m, "SidePetal%d" % i, 0.11, 0.22, Vector3(-0.42 + cos(a) * 0.2, 1.18 + sin(a) * 0.2, 0.16), _mats["petal"], Vector3(0, 0, rad_to_deg(a)), 6, 3)
		petal.scale = Vector3(1.5, 0.55, 1.0)
	# Main flower head, tilted up toward the sun.
	var head: Node3D = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.42, 0)
	head.rotation_degrees = Vector3(-24, 0, 0)
	m.add_child(head)
	_cyl(head, "Collar", 0.18, 0.12, 0.14, Vector3(0, -0.14, 0), _mats["brass"], Vector3.ZERO, 8)
	_sph(head, "Core", 0.21, 0.42, Vector3(0, 0, 0), _mats["sun_glow"], Vector3.ZERO, 8, 4)
	for i in 9:
		var a: float = float(i) * TAU / 9.0
		var petal2: MeshInstance3D = _sph(head, "Petal%d" % i, 0.2, 0.4, Vector3(cos(a) * 0.42, sin(a) * 0.42, 0.0), _mats["petal"] if i % 2 == 0 else _mats["sunset"], Vector3(0, 0, rad_to_deg(a) + 90.0), 7, 3)
		petal2.scale = Vector3(1.7, 0.42, 0.7)
	return m


func _solar_tree() -> Node3D:
	var m: Node3D = Node3D.new()
	_cyl(m, "Trunk", 0.2, 0.36, 3.5, Vector3(0, 1.75, 0), _mats["bark_light"], Vector3.ZERO, 8)
	_cyl(m, "RootA", 0.12, 0.26, 0.5, Vector3(0.34, 0.2, 0.12), _mats["bark_light"], Vector3(0, 0, -42), 6)
	_cyl(m, "RootB", 0.12, 0.26, 0.5, Vector3(-0.34, 0.2, -0.1), _mats["bark_light"], Vector3(0, 0, 42), 6)
	_cyl(m, "RootC", 0.11, 0.24, 0.48, Vector3(0, 0.2, 0.36), _mats["bark_light"], Vector3(42, 0, 0), 6)
	_cyl(m, "RingA", 0.29, 0.31, 0.1, Vector3(0, 1.2, 0), _mats["brass"], Vector3.ZERO, 8)
	_cyl(m, "RingB", 0.23, 0.25, 0.1, Vector3(0, 2.2, 0), _mats["brass"], Vector3.ZERO, 8)
	_cyl(m, "BranchA", 0.07, 0.12, 1.5, Vector3(0.55, 3.05, 0.1), _mats["bark_light"], Vector3(0, 0, -52), 6)
	_cyl(m, "BranchB", 0.06, 0.1, 1.3, Vector3(-0.48, 3.3, -0.1), _mats["bark_light"], Vector3(0, 0, 55), 6)
	var c1: MeshInstance3D = _sph(m, "CanopyMain", 1.6, 2.0, Vector3(0, 4.6, 0), _mats["leaf"], Vector3.ZERO, 9, 5)
	c1.scale = Vector3(1.0, 0.82, 1.0)
	var c2: MeshInstance3D = _sph(m, "CanopyA", 1.2, 1.6, Vector3(1.0, 4.1, 0.3), _mats["leaf_light"], Vector3.ZERO, 8, 4)
	c2.scale = Vector3(1.0, 0.82, 1.0)
	var c3: MeshInstance3D = _sph(m, "CanopyB", 1.15, 1.5, Vector3(-0.95, 4.3, -0.35), _mats["paint_teal"], Vector3.ZERO, 8, 4)
	c3.scale = Vector3(1.0, 0.82, 1.0)
	var c4: MeshInstance3D = _sph(m, "CanopyC", 0.95, 1.3, Vector3(0.1, 5.55, -0.1), _mats["leaf_light"], Vector3.ZERO, 8, 4)
	c4.scale = Vector3(1.0, 0.8, 1.0)
	# Hanging sun lanterns.
	var pods: Array = [Vector3(1.35, 3.55, 0.55), Vector3(-1.3, 3.72, 0.35), Vector3(0.3, 3.45, 1.2), Vector3(-0.35, 3.9, -1.15), Vector3(0.55, 5.1, 0.95)]
	for i in pods.size():
		var p: Vector3 = pods[i]
		_cyl(m, "PodString%d" % i, 0.015, 0.015, 0.3, p + Vector3(0, 0.2, 0), _mats["brass"], Vector3.ZERO, 5)
		_sph(m, "Pod%d" % i, 0.16, 0.32, p, _mats["sun_glow"], Vector3.ZERO, 6, 3)
	return m


func _sun_bench() -> Node3D:
	var m: Node3D = Node3D.new()
	for i in 2:
		var sx: float = -0.74 if i == 0 else 0.74
		_box(m, "Leg%d" % i, Vector3(0.14, 0.56, 0.56), Vector3(sx, 0.28, 0), _mats["paint_green"])
		_box(m, "LegFoot%d" % i, Vector3(0.24, 0.1, 0.64), Vector3(sx, 0.05, 0), _mats["brass"])
		_box(m, "BackPost%d" % i, Vector3(0.12, 0.72, 0.12), Vector3(sx, 0.84, -0.32), _mats["paint_green"], Vector3(-12, 0, 0))
		_box(m, "Arm%d" % i, Vector3(0.16, 0.08, 0.62), Vector3(sx, 0.72, 0.02), _mats["plank"])
	for i in 3:
		_box(m, "SeatSlat%d" % i, Vector3(1.86, 0.07, 0.17), Vector3(0, 0.56, -0.2 + float(i) * 0.2), _mats["plank"])
		_box(m, "BackSlat%d" % i, Vector3(1.86, 0.16, 0.07), Vector3(0, 0.82 + float(i) * 0.22, -0.32 - float(i) * 0.05), _mats["plank"], Vector3(-12, 0, 0))
	# Sun disc on the back and a small lantern on one arm.
	_sph(m, "SunMedallion", 0.17, 0.1, Vector3(0, 1.18, -0.37), _mats["sun_glow"], Vector3(-12, 0, 0), 8, 3)
	_cyl(m, "LampPost", 0.035, 0.035, 0.34, Vector3(0.74, 0.92, 0.24), _mats["brass"], Vector3.ZERO, 6)
	_box(m, "LampGlass", Vector3(0.16, 0.2, 0.16), Vector3(0.74, 1.16, 0.24), _mats["glow_warm"])
	_box(m, "LampRoof", Vector3(0.22, 0.05, 0.22), Vector3(0.74, 1.28, 0.24), _mats["brass"])
	# Side planter with flowers.
	_box(m, "Planter", Vector3(0.5, 0.34, 0.5), Vector3(-1.16, 0.17, 0.1), _mats["terracotta"])
	_sph(m, "PlanterLeaf", 0.34, 0.36, Vector3(-1.16, 0.44, 0.1), _mats["leaf_light"], Vector3.ZERO, 7, 3)
	_sph(m, "PlanterBloomA", 0.1, 0.2, Vector3(-1.08, 0.66, 0.2), _mats["petal"], Vector3.ZERO, 5, 3)
	_sph(m, "PlanterBloomB", 0.09, 0.18, Vector3(-1.26, 0.64, 0.0), _mats["berry"], Vector3.ZERO, 5, 3)
	return m


func _solar_fountain() -> Node3D:
	var m: Node3D = Node3D.new()
	_cyl(m, "Basin", 1.5, 1.68, 0.52, Vector3(0, 0.26, 0), _mats["stone"], Vector3.ZERO, 14)
	_cyl(m, "BasinTrim", 1.7, 1.7, 0.12, Vector3(0, 0.54, 0), _mats["stone_dark"], Vector3.ZERO, 14)
	_torus(m, "BasinRing", 1.56, 1.78, Vector3(0, 0.58, 0), _mats["brass"], Vector3.ZERO, 20, 6)
	_cyl(m, "Water", 1.34, 1.34, 0.08, Vector3(0, 0.56, 0), _mats["glass"], Vector3.ZERO, 16)
	# Stepped brass fountain column.
	_cyl(m, "Column", 0.34, 0.5, 1.0, Vector3(0, 1.05, 0), _mats["stone_dark"], Vector3.ZERO, 10)
	_cyl(m, "BowlLow", 0.86, 0.3, 0.22, Vector3(0, 1.6, 0), _mats["brass"], Vector3.ZERO, 12)
	_cyl(m, "BowlWater", 0.76, 0.76, 0.05, Vector3(0, 1.72, 0), _mats["glass"], Vector3.ZERO, 12)
	_cyl(m, "Stem", 0.15, 0.22, 0.8, Vector3(0, 2.08, 0), _mats["stone_dark"], Vector3.ZERO, 8)
	_cyl(m, "BowlTop", 0.52, 0.2, 0.16, Vector3(0, 2.52, 0), _mats["brass"], Vector3.ZERO, 10)
	_sph(m, "SunOrb", 0.27, 0.54, Vector3(0, 2.86, 0), _mats["sun_glow"], Vector3.ZERO, 9, 4)
	# Brass sun rays around the orb.
	for i in 6:
		var a: float = float(i) * TAU / 6.0
		_box(m, "Ray%d" % i, Vector3(0.08, 0.34, 0.08), Vector3(cos(a) * 0.44, 2.86 + sin(a) * 0.44, 0), _mats["gold"], Vector3(0, 0, rad_to_deg(a) - 90.0))
	# Falling water drops and flowers around the basin.
	for i in 8:
		var a: float = float(i) * TAU / 8.0 + 0.2
		_sph(m, "Drop%d" % i, 0.07, 0.2, Vector3(cos(a) * 1.05, 1.25 - float(i % 3) * 0.22, sin(a) * 1.05), _mats["glass"], Vector3.ZERO, 5, 3)
	for i in 4:
		var a: float = float(i) * TAU / 4.0 + PI * 0.25
		var p: Vector3 = Vector3(cos(a) * 1.9, 0.0, sin(a) * 1.9)
		_box(m, "Planter%d" % i, Vector3(0.56, 0.3, 0.56), p + Vector3(0, 0.15, 0), _mats["terracotta"])
		_sph(m, "PlanterLeaf%d" % i, 0.32, 0.36, p + Vector3(0, 0.42, 0), _mats["leaf_light"], Vector3.ZERO, 6, 3)
		_sph(m, "PlanterBloom%d" % i, 0.11, 0.22, p + Vector3(0, 0.64, 0), _mats["petal"] if i % 2 == 0 else _mats["berry"], Vector3.ZERO, 5, 3)
	return m
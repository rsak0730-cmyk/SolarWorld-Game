class_name Island
extends Node3D
## Procedural floating island: terrain mesh, collision, water, resource nodes,
## distant islands, sun and environment. Runs on desktop and Android.

const GRID: int = 56
const SIZE: float = 90.0
const WATER_Y: float = -1.2
const RESOURCE_TABLE: Dictionary = {
	"tree": {"item": "wood", "amount": 2, "respawn": 45.0, "color": Color(0.16, 0.42, 0.20)},
	"rock": {"item": "stone", "amount": 2, "respawn": 60.0, "color": Color(0.52, 0.53, 0.56)},
	"bush": {"item": "berry", "amount": 2, "respawn": 30.0, "color": Color(0.25, 0.55, 0.26)},
	"fiber_plant": {"item": "fiber", "amount": 2, "respawn": 25.0, "color": Color(0.68, 0.72, 0.30)},
	"ore_rock": {"item": "ore", "amount": 2, "respawn": 90.0, "color": Color(0.45, 0.35, 0.30)},
}

var noise: FastNoiseLite = FastNoiseLite.new()
var sun: DirectionalLight3D
var env_node: WorldEnvironment
var config: Dictionary = {}
var biome: Dictionary = {}
var has_water: bool = true
var _built: bool = false
var _respawn: Array = []  # [{node, time}]
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _decor_spots: Array = []  # Vector2 x,z of placed decor
var _fog_day: Color = Color(0.72, 0.82, 0.92)


func _ready() -> void:
	if not _built:
		build(1337)


func build(seed_value: int, island_config: Dictionary = {}) -> void:
	## Builds the whole island. island_config comes from WorldData.ISLANDS.
	_built = true
	config = island_config
	biome = config.get("colors", {})
	has_water = bool(config.get("water", true))
	_rng.seed = seed_value
	noise.seed = seed_value
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	_decor_spots.clear()
	_build_environment()
	_build_terrain()
	_build_underside()
	if has_water:
		_build_water()
	_scatter_resources()
	_build_clearing()
	_build_floating_islands()


func spawn_point() -> Vector3:
	## Safe standing point at the centre of the island.
	return Vector3(0.0, maxf(height_at(0.0, 0.0), 0.5) + 1.4, 0.0)


func is_near_water(pos: Vector3) -> bool:
	## True on a shore of an island that has water. Used for fishing.
	if not has_water:
		return false
	return height_at(pos.x, pos.z) < 0.6 and pos.y < 2.5


func height_at(x: float, z: float) -> float:
	var d: float = sqrt(x * x + z * z) / (SIZE * 0.5)
	var edge: float = 1.0 - smoothstep(0.72, 1.0, d)
	var h: float = noise.get_noise_2d(x, z) * 7.0 + 3.0 * (1.0 - d)
	return (h - 2.0) * edge


func _build_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	var sky_colors: Dictionary = config.get("sky", {})
	var top: Color = sky_colors.get("top", Color(0.25, 0.50, 0.86))
	var horizon: Color = sky_colors.get("horizon", Color(0.72, 0.84, 0.95))
	mat.sky_top_color = top
	mat.sky_horizon_color = horizon
	mat.sky_curve = 0.12
	mat.sky_energy_multiplier = 1.15
	mat.ground_horizon_color = horizon.lerp(top, 0.25)
	mat.ground_bottom_color = biome.get("grass", Color(0.27, 0.56, 0.28)).darkened(0.45)
	mat.ground_curve = 0.05
	mat.sun_angle_max = 12.0
	mat.sun_curve = 0.08
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = horizon.lerp(Color(1.0, 0.92, 0.78), 0.18)
	env.fog_density = 0.003
	env.fog_sky_affect = 0.0
	_fog_day = env.fog_light_color
	env_node = WorldEnvironment.new()
	env_node.environment = env
	add_child(env_node)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)

	# Soft cool fill light from the other side gives a bright, painted look.
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.rotation_degrees = Vector3(-35, -145, 0)
	fill.light_color = Color(0.62, 0.80, 1.0)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	add_child(fill)


func _build_terrain() -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float = SIZE / float(GRID)
	var faces: PackedVector3Array = PackedVector3Array()
	for iz in GRID:
		for ix in GRID:
			var x0: float = -SIZE * 0.5 + ix * step
			var z0: float = -SIZE * 0.5 + iz * step
			var p00: Vector3 = Vector3(x0, height_at(x0, z0), z0)
			var p10: Vector3 = Vector3(x0 + step, height_at(x0 + step, z0), z0)
			var p01: Vector3 = Vector3(x0, height_at(x0, z0 + step), z0 + step)
			var p11: Vector3 = Vector3(x0 + step, height_at(x0 + step, z0 + step), z0 + step)
			for tri in [[p00, p01, p10], [p10, p01, p11]]:
				for p in tri:
					st.set_color(_terrain_color(p.y, p.x, p.z))
					st.add_vertex(p)
					faces.append(p)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mi.material_override = mat
	add_child(mi)

	var body: StaticBody3D = StaticBody3D.new()
	body.name = "TerrainBody"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var concave: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	concave.backface_collision = true
	concave.set_faces(faces)
	shape.shape = concave
	body.add_child(shape)
	add_child(body)


func _terrain_color(h: float, x: float = 0.0, z: float = 0.0) -> Color:
	var c: Color
	if h < 0.25:
		c = biome.get("sand", Color(0.80, 0.72, 0.52))
	elif h < 5.0:
		var grass: Color = biome.get("grass", Color(0.27, 0.56, 0.28))
		# Gentle light/dark patches so the grass does not look flat.
		var patch: float = noise.get_noise_2d(x * 2.6 + 40.0, z * 2.6 - 30.0)
		c = grass.lightened(0.10).lerp(grass.darkened(0.08), clampf(patch * 0.5 + 0.5, 0.0, 1.0))
		# Blend to rock near the high tops.
		c = c.lerp(biome.get("rock", Color(0.48, 0.46, 0.44)), smoothstep(3.6, 5.0, h))
	else:
		c = biome.get("rock", Color(0.48, 0.46, 0.44))
	# Warm village-green path around the spawn clearing.
	var d: float = sqrt(x * x + z * z)
	if h > 0.3:
		var green: float = 1.0 - smoothstep(4.0, 9.5, d)
		c = c.lerp(Color(0.62, 0.54, 0.38), green * 0.6)
	# Small tonal variation everywhere.
	var tone: float = noise.get_noise_2d(x * 1.3 + 80.0, z * 1.3 + 20.0) * 0.05
	c = c.lightened(tone) if tone > 0.0 else c.darkened(-tone)
	return c


func _build_water() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(SIZE * 2.2, SIZE * 2.2)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = plane
	mi.position.y = WATER_Y
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var wc: Color = biome.get("water", Color(0.12, 0.48, 0.68))
	mat.albedo_color = Color(wc.r * 1.15, wc.g * 1.15, wc.b * 1.15, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic = 0.15
	mat.emission_enabled = true
	mat.emission = Color(wc.r, wc.g, wc.b).lightened(0.25)
	mat.emission_energy_multiplier = 0.22
	mi.material_override = mat
	add_child(mi)


func _scatter_resources() -> void:
	var kinds: Array = RESOURCE_TABLE.keys()
	for i in 90:
		var a: float = _rng.randf() * TAU
		var r: float = sqrt(_rng.randf()) * SIZE * 0.40
		var x: float = cos(a) * r
		var z: float = sin(a) * r
		var y: float = height_at(x, z)
		if y < 0.4:
			continue
		var weights: Dictionary = config.get("weights", {})
		var kind: String = WorldData.pick_weighted(weights, _rng.randf()) if not weights.is_empty() else str(kinds[_rng.randi() % kinds.size()])
		# Keep the central village green clear of resource nodes.
		if r < 11.5:
			continue
		_spawn_resource(kind, Vector3(x, y, z))


func _spawn_resource(kind: String, pos: Vector3) -> void:
	var info: Dictionary = RESOURCE_TABLE[kind]
	var node: StaticBody3D = StaticBody3D.new()
	node.name = kind
	node.position = pos
	node.set_meta("resource", {"kind": kind, "item": info["item"], "amount": int(info["amount"])})
	var model: Node3D = ModelLibrary.spawn(kind)
	if model != null:
		model.name = "Model"
		# Random yaw and size so the forest does not look stamped.
		model.rotation.y = _rng.randf() * TAU
		var s: float = _rng.randf_range(0.88, 1.18)
		model.scale = Vector3(s, s, s)
		node.add_child(model)
	else:
		_add_resource_fallback(node, kind, info)
	node.add_child(_resource_shape(kind))
	add_child(node)


func _resource_shape(kind: String) -> CollisionShape3D:
	var col: CollisionShape3D = CollisionShape3D.new()
	match kind:
		"tree":
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(0.8, 3.0, 0.8)
			col.shape = box
			col.position.y = 1.5
		"rock", "ore_rock":
			var sph: SphereShape3D = SphereShape3D.new()
			sph.radius = 0.9
			col.shape = sph
			col.position.y = 0.5
		_:
			var bshape: SphereShape3D = SphereShape3D.new()
			bshape.radius = 0.7
			col.shape = bshape
			col.position.y = 0.45
	return col


func _add_resource_fallback(node: Node3D, kind: String, info: Dictionary) -> void:
	## Simple primitives, used only when a GLB model is missing.
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = info["color"]
	mat.roughness = 0.85
	mesh.material_override = mat
	match kind:
		"tree":
			var trunk: CylinderMesh = CylinderMesh.new()
			trunk.top_radius = 0.22
			trunk.bottom_radius = 0.32
			trunk.height = 2.4
			mesh.mesh = trunk
			mesh.position.y = 1.2
			var crown: MeshInstance3D = MeshInstance3D.new()
			var cone: CylinderMesh = CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 1.5
			cone.height = 3.4
			crown.mesh = cone
			crown.position.y = 3.6
			var cmat: StandardMaterial3D = StandardMaterial3D.new()
			cmat.albedo_color = Color(0.13, 0.38, 0.18)
			crown.material_override = cmat
			node.add_child(crown)
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(0.8, 3.0, 0.8)
			col.shape = box
			col.position.y = 1.5
		"rock", "ore_rock":
			var sphere: SphereMesh = SphereMesh.new()
			sphere.radius = 0.8
			sphere.height = 1.2
			mesh.mesh = sphere
			mesh.position.y = 0.4
			var sph: SphereShape3D = SphereShape3D.new()
			sph.radius = 0.9
			col.shape = sph
			col.position.y = 0.5
		_:
			var bush: SphereMesh = SphereMesh.new()
			bush.radius = 0.55
			bush.height = 0.9
			mesh.mesh = bush
			mesh.position.y = 0.45
			var bshape: SphereShape3D = SphereShape3D.new()
			bshape.radius = 0.7
			col.shape = bshape
			col.position.y = 0.45
	node.add_child(mesh)
	node.add_child(col)


func _build_underside() -> void:
	## Soil skirt, rock cone and hanging vines make the island read as a floating isle.
	var root: Node3D = Node3D.new()
	root.name = "Underside"
	add_child(root)
	var rock_mat: StandardMaterial3D = StandardMaterial3D.new()
	rock_mat.albedo_color = biome.get("rock", Color(0.48, 0.46, 0.44)).darkened(0.22)
	rock_mat.roughness = 0.95
	var soil_mat: StandardMaterial3D = StandardMaterial3D.new()
	soil_mat.albedo_color = biome.get("grass", Color(0.27, 0.56, 0.28)).darkened(0.35)
	soil_mat.roughness = 0.95
	var skirt: MeshInstance3D = MeshInstance3D.new()
	skirt.name = "Skirt"
	var skirt_mesh: CylinderMesh = CylinderMesh.new()
	skirt_mesh.top_radius = SIZE * 0.455
	skirt_mesh.bottom_radius = SIZE * 0.30
	skirt_mesh.height = 5.5
	skirt_mesh.radial_segments = 24
	skirt_mesh.rings = 2
	skirt.mesh = skirt_mesh
	skirt.material_override = soil_mat
	skirt.position.y = -2.9
	root.add_child(skirt)
	var root_cone: MeshInstance3D = MeshInstance3D.new()
	root_cone.name = "RockRoot"
	var cone_mesh: CylinderMesh = CylinderMesh.new()
	cone_mesh.top_radius = SIZE * 0.31
	cone_mesh.bottom_radius = 2.2
	cone_mesh.height = 24.0
	cone_mesh.radial_segments = 20
	cone_mesh.rings = 4
	root_cone.mesh = cone_mesh
	root_cone.material_override = rock_mat
	root_cone.position.y = -17.2
	root.add_child(root_cone)
	# Rock outcrops around the rim.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7331
	var outcrop_mat: StandardMaterial3D = StandardMaterial3D.new()
	outcrop_mat.albedo_color = biome.get("rock", Color(0.48, 0.46, 0.44)).darkened(0.08)
	outcrop_mat.roughness = 0.95
	for i in 14:
		var a: float = float(i) * TAU / 14.0 + rng.randf_range(-0.12, 0.12)
		var r: float = SIZE * 0.445
		var rock: MeshInstance3D = MeshInstance3D.new()
		rock.name = "RimRock%d" % i
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = rng.randf_range(1.6, 3.0)
		sphere.height = sphere.radius * 1.7
		sphere.radial_segments = 7
		sphere.rings = 4
		rock.mesh = sphere
		rock.material_override = outcrop_mat
		rock.position = Vector3(cos(a) * r, -1.4 + rng.randf_range(-1.2, 0.6), sin(a) * r)
		rock.scale = Vector3(1.0, rng.randf_range(1.1, 1.8), 1.0)
		rock.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		root.add_child(rock)
	# Hanging roots and vines.
	var vine_mat: StandardMaterial3D = StandardMaterial3D.new()
	vine_mat.albedo_color = biome.get("grass", Color(0.27, 0.56, 0.28)).darkened(0.15)
	vine_mat.roughness = 0.9
	for i in 16:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(14.0, 36.0)
		var length: float = rng.randf_range(2.5, 7.0)
		var top_y: float = -1.0 - (SIZE * 0.45 - r) * 0.30
		var vine: MeshInstance3D = MeshInstance3D.new()
		vine.name = "Vine%d" % i
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.22
		cyl.bottom_radius = 0.05
		cyl.height = length
		cyl.radial_segments = 5
		cyl.rings = 1
		vine.mesh = cyl
		vine.material_override = vine_mat
		vine.position = Vector3(cos(a) * r, top_y - length * 0.5, sin(a) * r)
		root.add_child(vine)
	# Two soft waterfalls spill from the shore on islands with water.
	if has_water:
		var fall_mat: StandardMaterial3D = StandardMaterial3D.new()
		fall_mat.albedo_color = Color(0.72, 0.92, 1.0, 0.72)
		fall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fall_mat.roughness = 0.15
		fall_mat.emission_enabled = true
		fall_mat.emission = Color(0.45, 0.80, 1.0)
		fall_mat.emission_energy_multiplier = 0.35
		for i in 2:
			var a: float = 0.95 + float(i) * PI
			var fall: MeshInstance3D = MeshInstance3D.new()
			fall.name = "Waterfall%d" % i
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(1.2, 15.0, 0.16)
			fall.mesh = box
			fall.material_override = fall_mat
			fall.position = Vector3(cos(a) * 43.5, -8.2, sin(a) * 43.5)
			fall.rotation.y = -a + PI * 0.5
			fall.rotation.x = 0.06
			root.add_child(fall)
			var lip: MeshInstance3D = MeshInstance3D.new()
			lip.name = "WaterfallPool%d" % i
			var lip_mesh: CylinderMesh = CylinderMesh.new()
			lip_mesh.top_radius = 2.4
			lip_mesh.bottom_radius = 1.4
			lip_mesh.height = 0.25
			lip_mesh.radial_segments = 10
			lip.mesh = lip_mesh
			lip.material_override = fall_mat
			lip.position = Vector3(cos(a) * 42.5, -0.55, sin(a) * 42.5)
			root.add_child(lip)


func _decor_root() -> Node3D:
	var root: Node3D = get_node_or_null("Decor")
	if root == null:
		root = Node3D.new()
		root.name = "Decor"
		add_child(root)
	return root


func _near_decor(x: float, z: float, dist: float) -> bool:
	for s in _decor_spots:
		var p: Vector2 = s
		if p.distance_to(Vector2(x, z)) < dist:
			return true
	return false


func _add_decor(model_name: String, x: float, z: float, yaw: float = 0.0, scale_value: float = 1.0, lift: float = 0.0) -> Node3D:
	## Places a decorative GLB model on the ground. Decor has no collision.
	var model: Node3D = ModelLibrary.spawn(model_name)
	if model == null:
		return null
	model.name = "Decor_%s_%d" % [model_name, _decor_spots.size()]
	model.position = Vector3(x, height_at(x, z) + lift, z)
	model.rotation.y = yaw
	model.scale = Vector3(scale_value, scale_value, scale_value)
	_decor_root().add_child(model)
	_decor_spots.append(Vector2(x, z))
	return model


func _add_decor_facing(model_name: String, x: float, z: float, target: Vector3, scale_value: float = 1.0) -> Node3D:
	return _add_decor(model_name, x, z, atan2(target.x - x, target.z - z), scale_value)


func _build_clearing() -> void:
	## Solar-punk village green around the spawn: airship, cottage, greenhouse,
	## fountain, benches, lanterns, glowing flowers and sun trees.
	# Docked airship on a wooden landing pad, front-right of the spawn.
	var pad_x: float = 8.6
	var pad_z: float = -9.5
	var pad_y: float = height_at(pad_x, pad_z)
	var pad: MeshInstance3D = MeshInstance3D.new()
	pad.name = "Decor_DockPad"
	var pad_mesh: CylinderMesh = CylinderMesh.new()
	pad_mesh.top_radius = 4.2
	pad_mesh.bottom_radius = 4.6
	pad_mesh.height = 0.34
	pad_mesh.radial_segments = 16
	pad_mesh.rings = 1
	pad.mesh = pad_mesh
	var pad_mat: StandardMaterial3D = StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.56, 0.42, 0.28)
	pad_mat.roughness = 0.9
	pad.material_override = pad_mat
	pad.position = Vector3(pad_x, pad_y + 0.12, pad_z)
	_decor_root().add_child(pad)
	_add_decor("airship", pad_x, pad_z, 0.55, 1.0, 0.26)
	# Buildings face the fountain.
	_add_decor_facing("cottage", -10.0, -7.5, Vector3(0.0, 0.0, -4.2), 1.0)
	_add_decor_facing("greenhouse", 10.0, 6.5, Vector3(0.0, 0.0, -4.2), 1.0)
	_add_decor("solar_fountain", 0.0, -4.2, 0.0, 1.0)
	_add_decor_facing("sun_bench", -3.3, -4.2, Vector3(0.0, 0.0, -4.2), 1.0)
	_add_decor_facing("sun_bench", 3.3, -4.2, Vector3(0.0, 0.0, -4.2), 1.0)
	_add_decor_facing("sun_bench", 0.0, -8.4, Vector3(0.0, 0.0, -4.2), 1.0)
	# Solar lanterns frame the paths from the spawn.
	var lanterns: Array = [
		Vector2(-2.4, 2.2), Vector2(2.4, 2.2),
		Vector2(-2.4, -1.0), Vector2(2.4, -1.0),
		Vector2(-5.6, -4.4), Vector2(5.6, -4.4),
		Vector2(4.8, -7.6), Vector2(-5.2, 4.8),
		Vector2(6.2, 3.4), Vector2(-6.4, 1.0),
	]
	for i in lanterns.size():
		var lp: Vector2 = lanterns[i]
		_add_decor("solar_lantern", lp.x, lp.y, -atan2(lp.x, lp.y) + 0.4, 1.0)
	# Sun trees ring the clearing.
	var tree_spots: Array = [Vector2(-13.0, -2.5), Vector2(13.5, -1.5), Vector2(-8.0, 11.0), Vector2(7.5, 12.5), Vector2(-15.0, 6.0), Vector2(2.0, 15.0)]
	for i in tree_spots.size():
		var tp: Vector2 = tree_spots[i]
		_add_decor("solar_tree", tp.x, tp.y, float(i) * 1.7, 1.05 + 0.07 * float(i % 3))
	# Glowing solar flowers around the edge of the green.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4711
	var placed: int = 0
	var tries: int = 0
	while placed < 18 and tries < 200:
		tries += 1
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(4.6, 14.5)
		var x: float = cos(a) * r
		var z: float = sin(a) * r
		if height_at(x, z) < 0.5:
			continue
		if _near_decor(x, z, 2.6):
			continue
		_add_decor("solar_flower", x, z, rng.randf() * TAU, rng.randf_range(0.8, 1.3))
		placed += 1


func _build_floating_islands() -> void:
	## Distant islets with grass tops, rock roots and small trees frame the sky.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2026
	var grass_col: Color = biome.get("grass", Color(0.27, 0.56, 0.28))
	var rock_col: Color = biome.get("rock", Color(0.48, 0.46, 0.44))
	for i in 5:
		var a: float = float(i) * TAU / 5.0 + 0.4
		var dist: float = 88.0 + float(i % 3) * 26.0
		var radius: float = 9.0 + float(i % 3) * 3.5
		var isle: Node3D = Node3D.new()
		isle.name = "FloatingIsle%d" % i
		isle.position = Vector3(cos(a) * dist, 13.0 + float(i) * 3.5, sin(a) * dist)
		add_child(isle)
		var rock: MeshInstance3D = MeshInstance3D.new()
		rock.name = "IsleRock"
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = radius * 0.92
		cone.bottom_radius = 1.0
		cone.height = radius * 1.9
		cone.radial_segments = 12
		cone.rings = 3
		rock.mesh = cone
		var rmat: StandardMaterial3D = StandardMaterial3D.new()
		rmat.albedo_color = rock_col.darkened(0.12)
		rmat.roughness = 0.95
		rock.material_override = rmat
		rock.position.y = -radius * 0.95
		isle.add_child(rock)
		var cap: MeshInstance3D = MeshInstance3D.new()
		cap.name = "IsleGrass"
		var cap_mesh: CylinderMesh = CylinderMesh.new()
		cap_mesh.top_radius = radius
		cap_mesh.bottom_radius = radius * 0.94
		cap_mesh.height = 1.3
		cap_mesh.radial_segments = 14
		cap_mesh.rings = 1
		cap.mesh = cap_mesh
		var gmat: StandardMaterial3D = StandardMaterial3D.new()
		gmat.albedo_color = grass_col.lightened(0.08)
		gmat.roughness = 0.95
		cap.material_override = gmat
		cap.position.y = -0.55
		isle.add_child(cap)
		for j in 2:
			var model_name: String = "solar_tree" if (i + j) % 2 == 0 else "tree"
			var tree: Node3D = ModelLibrary.spawn(model_name)
			if tree == null:
				continue
			tree.name = "IsleTree%d_%d" % [i, j]
			var s: float = 0.42 + rng.randf_range(0.0, 0.12)
			tree.scale = Vector3(s, s, s)
			tree.position = Vector3(rng.randf_range(-radius * 0.45, radius * 0.45), 0.1, rng.randf_range(-radius * 0.45, radius * 0.45))
			tree.rotation.y = rng.randf() * TAU
			isle.add_child(tree)


func gather(body: Node) -> Dictionary:
	## Removes a resource node and schedules its respawn.
	if body == null or not body.has_meta("resource"):
		return {}
	var info: Dictionary = body.get_meta("resource")
	body.visible = false
	body.process_mode = Node.PROCESS_MODE_DISABLED
	remove_child(body)
	_respawn.append({"node": body, "time": float(info["respawn"])})
	return {"item": info["item"], "amount": int(info["amount"])}


func tick(delta: float) -> void:
	for entry in _respawn:
		entry["time"] = float(entry["time"]) - delta
	var ready_now: Array = _respawn.filter(func(e): return float(e["time"]) <= 0.0)
	for entry in ready_now:
		_respawn.erase(entry)
		var n: Node = entry["node"]
		n.process_mode = Node.PROCESS_MODE_INHERIT
		add_child(n)
		n.visible = true


func update_sky(time_of_day: float) -> void:
	## Rotates the sun with the time of day and tints the fog warm at dusk.
	if sun == null:
		return
	var t: float = clampf((time_of_day - 5.0) / 16.0, 0.0, 1.0)
	var day: float = sin(t * PI)
	sun.rotation_degrees = Vector3(lerpf(-10.0, -70.0, day), lerpf(90.0, -90.0, t), 0.0)
	sun.light_energy = clampf(day * 1.45, 0.05, 1.45)
	sun.light_color = Color(1.0, 0.62, 0.38).lerp(Color(1.0, 0.93, 0.80), day)
	if env_node != null and env_node.environment != null:
		env_node.environment.ambient_light_energy = lerpf(0.28, 0.95, day)
		env_node.environment.fog_light_color = Color(0.08, 0.11, 0.22).lerp(_fog_day, 0.25 + 0.75 * day)

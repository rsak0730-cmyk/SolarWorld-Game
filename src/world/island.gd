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
	_build_environment()
	_build_terrain()
	if has_water:
		_build_water()
	_scatter_resources()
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
	mat.sky_top_color = sky_colors.get("top", Color(0.25, 0.50, 0.86))
	mat.sky_horizon_color = sky_colors.get("horizon", Color(0.72, 0.84, 0.95))
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.82, 0.92)
	env.fog_density = 0.004
	env_node = WorldEnvironment.new()
	env_node.environment = env
	add_child(env_node)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)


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
					st.set_color(_terrain_color(p.y))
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


func _terrain_color(h: float) -> Color:
	if h < 0.2:
		return biome.get("sand", Color(0.80, 0.72, 0.52))  # sand at the shore
	if h < 4.5:
		return biome.get("grass", Color(0.27, 0.56, 0.28))  # grass
	return biome.get("rock", Color(0.48, 0.46, 0.44))  # rock


func _build_water() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(SIZE * 2.2, SIZE * 2.2)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = plane
	mi.position.y = WATER_Y
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var wc: Color = biome.get("water", Color(0.12, 0.48, 0.68))
	mat.albedo_color = Color(wc.r, wc.g, wc.b, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	mat.metallic = 0.2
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
		# Fewer trees near the flat home clearing.
		if r < 9.0 and kind == "tree":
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


func _build_floating_islands() -> void:
	for i in 4:
		var a: float = float(i) * TAU / 4.0 + 0.4
		var dist: float = 95.0 + float(i) * 28.0
		var isle: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 12.0 + float(i) * 3.0
		cyl.bottom_radius = 1.5
		cyl.height = 10.0
		cyl.radial_segments = 16
		isle.mesh = cyl
		isle.position = Vector3(cos(a) * dist, 14.0 + float(i) * 6.0, sin(a) * dist)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.30, 0.55, 0.35) if i % 2 == 0 else Color(0.42, 0.48, 0.52)
		mat.roughness = 0.9
		isle.material_override = mat
		add_child(isle)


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
	## Rotates the sun with the time of day.
	if sun == null:
		return
	var t: float = clampf((time_of_day - 5.0) / 16.0, 0.0, 1.0)
	sun.rotation_degrees = Vector3(lerpf(-10.0, -70.0, sin(t * PI)), lerpf(90.0, -90.0, t), 0.0)
	sun.light_energy = clampf(sin(t * PI) * 1.4, 0.05, 1.4)
	if env_node != null and env_node.environment != null:
		env_node.environment.ambient_light_energy = lerpf(0.25, 0.95, sin(t * PI))

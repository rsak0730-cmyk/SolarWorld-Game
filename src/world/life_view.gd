class_name LifeView
extends Node3D
## Shows the animals and NPCs of the current island as 3D bodies that the
## player can target with the interact ray. Reads state from the game object
## (the Game autoload or a test state) and uses the island for ground height.

var game: Node = null
var world: Island = null
var _signature: String = ""
var _built: bool = false
var _time: float = 0.0
var _animal_nodes: Array = []  # [{body, index, model}]
var _npc_nodes: Array = []     # [{body, index, model}]


func _ready() -> void:
	if game == null:
		game = get_node_or_null("/root/Game")
	sync()


func sync() -> void:
	## Rebuilds the bodies when the island or the herd size changed.
	if game == null:
		game = get_node_or_null("/root/Game")
	if game == null:
		return
	var sig: String = str(game.current_island) + "|" + str(game.animals.size()) + "|" + str(game.npcs.size())
	if sig != _signature or not _built:
		_signature = sig
		_built = true
		_rebuild(str(game.current_island))
	_refresh_positions()


func animal_body_count() -> int:
	return _animal_nodes.size()


func npc_body_count() -> int:
	return _npc_nodes.size()


func _rebuild(island_id: String) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_animal_nodes.clear()
	_npc_nodes.clear()
	for i in game.animals.size():
		var a: Animal = game.animals[i]
		if a.island != island_id:
			continue
		var body: StaticBody3D = StaticBody3D.new()
		body.name = "Animal_%d" % i
		body.set_meta("animal", i)
		var inf: Dictionary = a.info()
		var size: float = float(inf.get("size", 1.0))
		var model: Node3D = ModelLibrary.spawn(str(inf.get("model", "")))
		if model != null:
			model.name = "Model"
			model.scale = Vector3(size, size, size)
			body.add_child(model)
		body.add_child(_sphere_shape(0.5 * size + 0.15))
		body.add_child(_name_tag(a.display_name(), 1.55 * size + 0.35))
		add_child(body)
		_animal_nodes.append({"body": body, "index": i, "model": model})
	for i in game.npcs.size():
		var n: Npc = game.npcs[i]
		if n.island != island_id:
			continue
		var body: StaticBody3D = StaticBody3D.new()
		body.name = "Npc_%d" % i
		body.set_meta("npc", i)
		var model: Node3D = ModelLibrary.spawn(n.model)
		if model != null:
			model.name = "Model"
			body.add_child(model)
		body.rotation.y = atan2(-n.x, -n.z)
		body.add_child(_capsule_shape())
		body.add_child(_name_tag(n.display_name(), 2.3))
		add_child(body)
		_npc_nodes.append({"body": body, "index": i, "model": model})


func _sphere_shape(radius: float) -> CollisionShape3D:
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = radius
	col.shape = shape
	col.position.y = radius
	return col


func _capsule_shape() -> CollisionShape3D:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	return col


func _name_tag(text: String, height: float) -> Label3D:
	## Floating name tag so animals and villagers are easy to find on a phone.
	var label: Label3D = Label3D.new()
	label.name = "NameTag"
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.006
	label.outline_size = 12
	label.outline_modulate = Color(0.09, 0.13, 0.10, 0.92)
	label.modulate = Color(1.0, 0.95, 0.74)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, height, 0)
	return label


func _ground_y(x: float, z: float) -> float:
	if world == null:
		return 0.0
	return world.height_at(x, z)


func _refresh_positions() -> void:
	if game == null:
		return
	for e in _animal_nodes:
		var body: StaticBody3D = e["body"]
		if not is_instance_valid(body):
			continue
		var a: Animal = game.animals[int(e["index"])]
		body.position = Vector3(a.x, _ground_y(a.x, a.z), a.z)
		body.rotation.y = a.angle
	for e in _npc_nodes:
		var body: StaticBody3D = e["body"]
		if not is_instance_valid(body):
			continue
		var n: Npc = game.npcs[int(e["index"])]
		body.position = Vector3(n.x, _ground_y(n.x, n.z), n.z)


func _process(delta: float) -> void:
	_time += delta
	_refresh_positions()
	# Small idle bobbing makes the low-poly animals and villagers feel alive.
	for e in _animal_nodes:
		var model: Node3D = e.get("model")
		if model != null and is_instance_valid(model):
			model.position.y = sin(_time * 2.4 + float(int(e["index"])) * 1.7) * 0.035
	for e in _npc_nodes:
		var npc_model: Node3D = e.get("model")
		if npc_model != null and is_instance_valid(npc_model):
			npc_model.position.y = sin(_time * 1.5 + float(int(e["index"]))) * 0.015

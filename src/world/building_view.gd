class_name BuildingView
extends Node3D
## Shows a 3D model for every placed building and spins moving parts.
## Reads the building list from the game state (Game autoload, or a test state).

const BUILDING_MODELS: Dictionary = {
	"solar_panel": "solar_panel",
	"wind_turbine": "wind_turbine",
	"battery": "battery",
	"farm_plot": "farm_plot",
	"fence": "fence",
}
const FALLBACK_COLORS: Dictionary = {
	"solar_panel": Color(0.08, 0.2, 0.45),
	"wind_turbine": Color(0.9, 0.9, 0.88),
	"battery": Color(0.24, 0.55, 0.40),
	"farm_plot": Color(0.36, 0.25, 0.16),
	"fence": Color(0.48, 0.31, 0.17),
}
const CROP_HEIGHT: float = 0.26

var game: Node = null
var _signature: Array = []
var _views: Array = []  # [{node, type, rotor, speed, plot, crop_holder, crop_kind}]


func _ready() -> void:
	if game == null:
		game = get_node_or_null("/root/Game")
	if game != null and not game.state_changed.is_connected(sync):
		game.state_changed.connect(sync)
	sync()


func _make_signature() -> Array:
	if game == null:
		return []
	var sig: Array = ["island:" + str(game.current_island)]
	for b in game.buildings:
		var p: Array = b.get("pos", [0.0, 0.0, 0.0])
		sig.append("%s|%s|%.2f|%.2f|%.2f" % [str(b.get("type", "")), str(b.get("island", "home")), float(p[0]), float(p[1]), float(p[2])])
	return sig


func sync() -> void:
	## Rebuilds the models only when the placed building list changed.
	if game == null:
		game = get_node_or_null("/root/Game")
	if game == null:
		return
	if not game.state_changed.is_connected(sync):
		game.state_changed.connect(sync)
	var sig: Array = _make_signature()
	if sig == _signature:
		_update_crops()
		return
	_signature = sig
	for v in _views:
		var old: Node3D = v["node"]
		if is_instance_valid(old):
			remove_child(old)
			old.queue_free()
	_views.clear()
	var plot_index: int = 0
	for i in game.buildings.size():
		var b: Dictionary = game.buildings[i]
		var type: String = str(b.get("type", ""))
		# Keep the farm plot order in step even for other islands.
		var plot: Simulation.FarmPlot = null
		if type == "farm_plot" and plot_index < game.farm_plots.size():
			plot = game.farm_plots[plot_index]
			plot_index += 1
		if str(b.get("island", "home")) != str(game.current_island):
			continue
		var p: Array = b["pos"]
		var pos: Vector3 = Vector3(float(p[0]), float(p[1]), float(p[2]))
		var node: Node3D = ModelLibrary.spawn(str(BUILDING_MODELS.get(type, type)))
		if node == null:
			node = _fallback(type)
		node.name = "%s_%d" % [type, i]
		node.position = pos
		# Turn the front (+Z) of the model toward the home clearing centre.
		node.rotation.y = atan2(-pos.x, -pos.z)
		add_child(node)
		var view: Dictionary = {
			"node": node, "type": type,
			"rotor": node.find_child("Rotor", true, false),
			"speed": 0.0, "plot": null, "crop_holder": null, "crop_kind": "",
		}
		if type == "wind_turbine":
			view["speed"] = 4.0
		elif type == "mill":
			view["speed"] = 2.2
		if plot != null:
			view["plot"] = plot
		_views.append(view)
	_update_crops()


func crop_kind(view_index: int) -> String:
	## Crop model name shown on a building view: "", "wheat_sprout" or "wheat_crop".
	if view_index < 0 or view_index >= _views.size():
		return ""
	return str(_views[view_index]["crop_kind"])


func _update_crops() -> void:
	for v in _views:
		var plot = v["plot"]
		if plot == null:
			continue
		var want: String = ""
		if plot.crop != "":
			want = "wheat_crop" if plot.ready else "wheat_sprout"
		if want == v["crop_kind"]:
			continue
		v["crop_kind"] = want
		var old: Node3D = v["crop_holder"]
		if old != null and is_instance_valid(old):
			v["node"].remove_child(old)
			old.queue_free()
		v["crop_holder"] = null
		if want == "":
			continue
		var crop: Node3D = ModelLibrary.spawn(want)
		if crop == null:
			continue
		crop.name = "Crop"
		crop.position = Vector3(0.0, CROP_HEIGHT, 0.0)
		v["node"].add_child(crop)
		v["crop_holder"] = crop


func _process(delta: float) -> void:
	var wind: float = 0.4
	if game != null:
		wind = float(game.wind)
	for v in _views:
		var rotor: Node3D = v["rotor"]
		if rotor != null and is_instance_valid(rotor):
			var s: float = float(v["speed"])
			rotor.rotation.z -= delta * (s * 0.5 + s * wind)
	_update_crops()


func _fallback(type: String) -> Node3D:
	var node: Node3D = Node3D.new()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "FallbackMesh"
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(1.0, 1.0, 1.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = FALLBACK_COLORS.get(type, Color(0.6, 0.6, 0.6))
	mesh.material = mat
	mi.mesh = mesh
	mi.position.y = 0.5
	node.add_child(mi)
	return node

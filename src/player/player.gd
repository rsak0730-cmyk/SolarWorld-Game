class_name Player
extends CharacterBody3D
## Third/first person player controller for keyboard, mouse and touch.

const SPEED: float = 5.5
const RUN_MULT: float = 1.6
const JUMP_VELOCITY: float = 6.5
const LOOK_SENS: float = 0.0025
const MOUSE_SENS: float = 0.0025

var world: Island
var camera: Camera3D
var yaw: float = 0.0
var pitch: float = -0.15
var touch_move: Vector2 = Vector2.ZERO
var _camera_holder: Node3D
var _mouse_captured: bool = false
var _touch_look_id: int = -1
var _last_touch: Vector2 = Vector2.ZERO


func _ready() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	var body_mesh: MeshInstance3D = MeshInstance3D.new()
	var cap_mesh: CapsuleMesh = CapsuleMesh.new()
	cap_mesh.radius = 0.36
	cap_mesh.height = 1.7
	body_mesh.mesh = cap_mesh
	body_mesh.position.y = 0.9
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.62, 0.28)
	body_mesh.material_override = mat
	body_mesh.name = "BodyMesh"
	add_child(body_mesh)

	_camera_holder = Node3D.new()
	_camera_holder.position.y = 1.65
	add_child(_camera_holder)
	camera = Camera3D.new()
	camera.fov = 72.0
	camera.current = true
	_camera_holder.add_child(camera)
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.3


func set_first_person(enabled: bool) -> void:
	var mesh: Node3D = get_node_or_null("BodyMesh")
	if mesh != null:
		mesh.visible = not enabled


func _unhandled_input(event: InputEvent) -> void:
	var sens: float = 1.0
	if has_node("/root/Settings"):
		sens = float(get_node("/root/Settings").mouse_sensitivity)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			Game.first_person = not Game.first_person
			set_first_person(Game.first_person)
		elif event.keycode == KEY_E:
			interact()
		elif event.keycode == KEY_F5:
			if Game.save_game():
				Game.toast.emit("Game saved")
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not _mouse_captured and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_mouse_captured = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and _mouse_captured:
		yaw -= event.relative.x * MOUSE_SENS * sens
		pitch = clampf(pitch - event.relative.y * MOUSE_SENS * sens, -1.3, 1.1)
	elif event is InputEventScreenDrag:
		# Drag on the right half of the screen to look around.
		var w: float = get_viewport().get_visible_rect().size.x
		if event.position.x > w * 0.45:
			yaw -= event.relative.x * LOOK_SENS * 1.6
			pitch = clampf(pitch - event.relative.y * LOOK_SENS * 1.6, -1.3, 1.1)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 14.0 * delta
	else:
		velocity.y = 0.0
		if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_G):
			velocity.y = JUMP_VELOCITY

	var input: Vector2 = touch_move
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input.x += 0.0
		input.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input.x += 1.0
	if input.length() > 1.0:
		input = input.normalized()
	var speed: float = SPEED
	if Input.is_key_pressed(KEY_SHIFT):
		speed *= RUN_MULT
	var basis_yaw: Basis = Basis(Vector3.UP, yaw)
	var dir: Vector3 = basis_yaw * Vector3(input.x, 0.0, input.y)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	move_and_slide()

	if global_position.y < -18.0:
		# Fell off the island: return to the home spawn.
		global_position = Vector3(0.0, 9.0, 0.0)
		velocity = Vector3.ZERO

	rotation.y = yaw
	_camera_holder.rotation.x = pitch
	camera.position = Vector3(0.0, 0.15, 0.0) if Game.first_person else Vector3(0.0, 0.6, 4.2)
	Game.player_pos = [global_position.x, global_position.y, global_position.z]
	Game.player_yaw = yaw


func interact() -> void:
	if world == null or camera == null:
		return
	var from: Vector3 = camera.global_position
	var to: Vector3 = from - camera.global_transform.basis.z * 5.0
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if collider == null or not (collider is Node):
		return
	var node: Node = collider as Node
	if node.has_meta("resource"):
		var got: Dictionary = world.gather(node)
		if not got.is_empty():
			var added: int = Game.inventory.add(got["item"], int(got["amount"]))
			if added > 0:
				var a: Node = get_node_or_null("/root/Audio")
				if a != null and a.has_method("play"):
					a.play("gather")
				Game.toast.emit("+%d %s" % [added, ItemDB.item_name(got["item"])])
	elif node.has_meta("animal"):
		Game.interact_animal(int(node.get_meta("animal")))
	elif node.has_meta("npc"):
		Game.open_dialogue(int(node.get_meta("npc")))

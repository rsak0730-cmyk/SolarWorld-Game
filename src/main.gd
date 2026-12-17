extends Node3D
## Main scene: connects world, player, HUD, menus and game state.
## Starts on the title menu. The world is built behind the menu.

const PlayerScript: GDScript = preload("res://src/player/player.gd")
const HudScript: GDScript = preload("res://src/ui/hud.gd")
const MainMenuScript: GDScript = preload("res://src/ui/main_menu.gd")

var world: Island
var player: Player
var building_view: BuildingView
var life_view: LifeView
var hud: CanvasLayer
var menu: MainMenu
var _playing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var has_save: bool = SaveSystem.load_data() != {}
	if has_save:
		Game.load_game()
	else:
		Game.new_game()

	_create_world(Game.current_island)

	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	_place_player_at_saved()

	building_view = BuildingView.new()
	building_view.name = "Buildings"
	building_view.game = Game
	add_child(building_view)

	life_view = LifeView.new()
	life_view.name = "Life"
	life_view.game = Game
	life_view.world = world
	add_child(life_view)
	life_view.sync()

	hud = HudScript.new()
	hud.name = "HUD"
	hud.player = player
	add_child(hud)
	hud.refresh()
	hud.travel_requested.connect(_on_travel_requested)
	hud.pause_requested.connect(open_pause)

	menu = MainMenuScript.new()
	menu.name = "Menu"
	add_child(menu)
	menu.start_requested.connect(_on_start_requested)
	menu.resume_requested.connect(close_pause)
	menu.save_requested.connect(_on_save_requested)
	menu.main_menu_requested.connect(open_title)
	menu.quit_requested.connect(_on_quit_requested)
	open_title()


func _create_world(island_id: String) -> void:
	world = Island.new()
	world.name = "Island"
	world.build(WorldData.island_seed(island_id), WorldData.get_island(island_id))
	add_child(world)


func _load_island(island_id: String) -> void:
	## Frees the old island and builds the new one. Keeps the player and views.
	if world != null:
		if player != null and player.world == world:
			player.world = null
		remove_child(world)
		world.queue_free()
		world = null
	_create_world(island_id)
	if player != null:
		player.world = world
	if life_view != null:
		life_view.world = world
		life_view.sync()


func _place_player_at_saved() -> void:
	if player == null or world == null:
		return
	player.world = world
	player.global_position = Vector3(float(Game.player_pos[0]), float(Game.player_pos[1]) + 1.0, float(Game.player_pos[2]))
	player.yaw = Game.player_yaw
	player.velocity = Vector3.ZERO
	player.set_first_person(Game.first_person)


# --- Menu flow ----------------------------------------------------------------

func open_title() -> void:
	_playing = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.open_title(SaveSystem.load_data() != {})


func open_pause() -> void:
	if not _playing:
		return
	_playing = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.open_pause()


func close_pause() -> void:
	menu.close_all()
	get_tree().paused = false
	_playing = true


func _on_start_requested(new_game: bool) -> void:
	if new_game:
		Game.new_game()
	elif not Game.load_game():
		Game.new_game()
	_load_island(Game.current_island)
	_place_player_at_saved()
	building_view.sync()
	hud.refresh()
	menu.close_all()
	get_tree().paused = false
	_playing = true
	Game.toast.emit("Welcome to SolarWorld" if new_game else "Save loaded")


func _on_save_requested() -> void:
	if Game.save_game():
		Game.toast.emit("Game saved")


func _on_quit_requested() -> void:
	get_tree().quit()


func _on_travel_requested(island_id: String) -> void:
	_load_island(island_id)
	_place_player_at_saved()
	building_view.sync()
	hud.refresh()


# --- Input and loop -----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _playing:
			open_pause()
		elif menu != null and menu.current_mode() == "pause":
			close_pause()
		elif menu != null and menu.current_mode() == "settings" and menu.current_from() == "pause":
			menu.open_pause()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back button: close the pause menu or open it.
		if _playing:
			open_pause()
		elif menu != null and menu.is_open():
			menu.open_title(SaveSystem.load_data() != {})
			_playing = false


func _process(delta: float) -> void:
	if not _playing:
		return
	Game.tick(delta)
	world.tick(delta)
	world.update_sky(Game.time_of_day)

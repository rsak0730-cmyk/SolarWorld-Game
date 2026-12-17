extends Node3D
## Main scene: connects world, player, HUD and game state.

const PlayerScript: GDScript = preload("res://src/player/player.gd")
const HudScript: GDScript = preload("res://src/ui/hud.gd")

var world: Island
var player: Player
var building_view: BuildingView
var hud: CanvasLayer


func _ready() -> void:
	var has_save: bool = SaveSystem.load_data() != {}
	if has_save:
		Game.load_game()
	else:
		Game.new_game()

	world = Island.new()
	world.name = "Island"
	add_child(world)
	world.build(1337)

	player = PlayerScript.new()
	player.name = "Player"
	player.world = world
	add_child(player)
	player.global_position = Vector3(float(Game.player_pos[0]), float(Game.player_pos[1]) + 1.0, float(Game.player_pos[2]))
	player.yaw = Game.player_yaw
	player.set_first_person(Game.first_person)

	building_view = BuildingView.new()
	building_view.name = "Buildings"
	building_view.game = Game
	add_child(building_view)

	hud = HudScript.new()
	hud.name = "HUD"
	hud.player = player
	add_child(hud)
	hud.refresh()

	if has_save:
		Game.toast.emit("Save loaded")
	else:
		Game.toast.emit("Welcome to SolarWorld")


func _process(delta: float) -> void:
	Game.tick(delta)
	world.tick(delta)
	world.update_sky(Game.time_of_day)

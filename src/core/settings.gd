extends Node
## Settings autoload: master volume, mouse sensitivity, fullscreen and shadows.
## Values are stored in user://settings.cfg and applied right away.

signal changed

const DEFAULT_PATH: String = "user://settings.cfg"
const SENS_MIN: float = 0.3
const SENS_MAX: float = 2.5

var path: String = DEFAULT_PATH
var master_volume: float = 0.8
var mouse_sensitivity: float = 1.0
var fullscreen: bool = false
var shadows: bool = true


func _ready() -> void:
	load_settings()
	apply()


func load_settings() -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	master_volume = clampf(float(cfg.get_value("audio", "master_volume", 0.8)), 0.0, 1.0)
	mouse_sensitivity = clampf(float(cfg.get_value("input", "mouse_sensitivity", 1.0)), SENS_MIN, SENS_MAX)
	fullscreen = bool(cfg.get_value("video", "fullscreen", false))
	shadows = bool(cfg.get_value("video", "shadows", true))
	changed.emit()
	return true


func save_settings() -> bool:
	normalize()
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("input", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "shadows", shadows)
	return cfg.save(path) == OK


func normalize() -> void:
	master_volume = clampf(master_volume, 0.0, 1.0)
	mouse_sensitivity = clampf(mouse_sensitivity, SENS_MIN, SENS_MAX)


func apply() -> void:
	normalize()
	changed.emit()
	var bus: int = AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, master_volume <= 0.001)
		AudioServer.set_bus_volume_db(bus, linear_to_db(clampf(master_volume, 0.001, 1.0)))
	if DisplayServer.get_name() != "headless":
		var want: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
	RenderingServer.directional_shadow_atlas_set_size(2048 if shadows else 0, true)

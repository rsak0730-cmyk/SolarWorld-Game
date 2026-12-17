class_name MainMenu
extends CanvasLayer
## Title screen, pause menu and settings panel. Built in code.
## Emits signals; main.gd owns the game flow (pause, save, load, quit).

signal start_requested(new_game: bool)
signal resume_requested
signal save_requested
signal main_menu_requested
signal quit_requested

var _dim: ColorRect
var _title_panel: PanelContainer
var _pause_panel: PanelContainer
var _settings_panel: PanelContainer
var _continue_btn: Button
var _mode: String = ""        # "", "title", "pause" or "settings"
var _settings_from: String = "title"
var _can_continue: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false
	_build()


func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.04, 0.08, 0.13, 0.72)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_title_panel = _make_panel(Vector2(420, 110), Vector2(440, 0))
	var tv: VBoxContainer = _panel_body(_title_panel, 10)
	var title: Label = Label.new()
	title.text = "SolarWorld"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	tv.add_child(title)
	var sub: Label = Label.new()
	sub.text = "Floating isles. Clean power. Quiet skies."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 17)
	tv.add_child(sub)
	tv.add_child(_spacer(8))
	_continue_btn = _menu_button(tv, "Continue", _on_continue)
	_menu_button(tv, "New Game", _on_new_game)
	_menu_button(tv, "Settings", _on_settings_pressed)
	_menu_button(tv, "Quit", _on_quit)

	_pause_panel = _make_panel(Vector2(440, 140), Vector2(400, 0))
	var pv: VBoxContainer = _panel_body(_pause_panel, 8)
	var ptitle: Label = Label.new()
	ptitle.text = "Paused"
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.add_theme_font_size_override("font_size", 36)
	pv.add_child(ptitle)
	_menu_button(pv, "Resume", _on_resume)
	_menu_button(pv, "Save Game", _on_save)
	_menu_button(pv, "Settings", _on_settings_pressed)
	_menu_button(pv, "Main Menu", _on_main_menu)
	_menu_button(pv, "Quit", _on_quit)

	_settings_panel = _make_panel(Vector2(400, 90), Vector2(480, 0))
	var sv: VBoxContainer = _panel_body(_settings_panel, 10)
	var stitle: Label = Label.new()
	stitle.text = "Settings"
	stitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stitle.add_theme_font_size_override("font_size", 34)
	sv.add_child(stitle)
	# Master volume
	sv.add_child(_row_label("Master volume"))
	var vol: HSlider = HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.custom_minimum_size = Vector2(360, 36)
	vol.value = Settings.master_volume
	vol.value_changed.connect(_on_volume_changed)
	sv.add_child(vol)
	# Mouse sensitivity
	sv.add_child(_row_label("Mouse sensitivity"))
	var sens: HSlider = HSlider.new()
	sens.min_value = Settings.SENS_MIN
	sens.max_value = Settings.SENS_MAX
	sens.step = 0.1
	sens.custom_minimum_size = Vector2(360, 36)
	sens.value = Settings.mouse_sensitivity
	sens.value_changed.connect(_on_sens_changed)
	sv.add_child(sens)
	# Fullscreen
	var full: CheckButton = CheckButton.new()
	full.text = "Fullscreen"
	full.button_pressed = Settings.fullscreen
	full.add_theme_font_size_override("font_size", 18)
	full.toggled.connect(_on_fullscreen_toggled)
	sv.add_child(full)
	# Shadows
	var shad: CheckButton = CheckButton.new()
	shad.text = "Shadows"
	shad.button_pressed = Settings.shadows
	shad.add_theme_font_size_override("font_size", 18)
	shad.toggled.connect(_on_shadows_toggled)
	sv.add_child(shad)
	sv.add_child(_spacer(6))
	_menu_button(sv, "Back", _on_settings_back)

	_title_panel.visible = false
	_pause_panel.visible = false
	_settings_panel.visible = false


func _make_panel(pos: Vector2, min_size: Vector2) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.position = pos
	p.custom_minimum_size = min_size
	add_child(p)
	return p


func _panel_body(panel: PanelContainer, gap: int) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	panel.add_child(v)
	return v


func _spacer(h: int) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _row_label(text: String) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	return l


func _click() -> void:
	var a: Node = get_node_or_null("/root/Audio")
	if a != null and a.has_method("play"):
		a.play("click")


func _menu_button(parent: VBoxContainer, text: String, handler: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(func(): _click(); handler.call())
	parent.add_child(b)
	return b


func _show_only(which: String) -> void:
	_title_panel.visible = which == "title"
	_pause_panel.visible = which == "pause"
	_settings_panel.visible = which == "settings"


# --- Public API (used by main.gd) --------------------------------------------

func open_title(can_continue: bool) -> void:
	_can_continue = can_continue
	if _continue_btn != null:
		_continue_btn.disabled = not can_continue
	_mode = "title"
	visible = true
	_show_only("title")


func open_pause() -> void:
	_mode = "pause"
	visible = true
	_show_only("pause")


func open_settings() -> void:
	_settings_from = _mode if _mode in ["title", "pause"] else "title"
	_mode = "settings"
	visible = true
	_show_only("settings")


func close_all() -> void:
	_mode = ""
	visible = false


func is_open() -> bool:
	return visible


func current_mode() -> String:
	return _mode


func current_from() -> String:
	return _settings_from


# --- Button handlers ----------------------------------------------------------

func _on_continue() -> void:
	start_requested.emit(false)


func _on_new_game() -> void:
	start_requested.emit(true)


func _on_resume() -> void:
	resume_requested.emit()


func _on_save() -> void:
	save_requested.emit()


func _on_main_menu() -> void:
	main_menu_requested.emit()


func _on_quit() -> void:
	quit_requested.emit()


func _on_settings_pressed() -> void:
	open_settings()


func _on_settings_back() -> void:
	if _settings_from == "pause":
		open_pause()
	else:
		open_title(_can_continue)


func _on_volume_changed(v: float) -> void:
	Settings.master_volume = v
	Settings.apply()
	Settings.save_settings()


func _on_sens_changed(v: float) -> void:
	Settings.mouse_sensitivity = v
	Settings.apply()
	Settings.save_settings()


func _on_fullscreen_toggled(on: bool) -> void:
	Settings.fullscreen = on
	Settings.apply()
	Settings.save_settings()


func _on_shadows_toggled(on: bool) -> void:
	Settings.shadows = on
	Settings.apply()
	Settings.save_settings()

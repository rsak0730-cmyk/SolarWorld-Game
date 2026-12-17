extends CanvasLayer
## Gameplay HUD, touch joystick, crafting/building panel, travel list and
## NPC dialogue panel. Built in code.

signal travel_requested(island_id: String)
signal pause_requested

var player: Player
var _status: Label
var _inventory_label: Label
var _toast: Label
var _toast_time: float = 0.0
var _panel: PanelContainer
var _dialogue_panel: PanelContainer
var _joy: Control
var _refresh_timer: float = 0.0


class Joystick:
	extends Control
	var knob: ColorRect
	var player: Player
	var _active: bool = false
	var _touch_index: int = -1

	func _ready() -> void:
		size = Vector2(150, 150)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var bg: Panel = Panel.new()
		bg.size = Vector2(150, 150)
		bg.modulate = Color(1, 1, 1, 0.28)
		add_child(bg)
		knob = ColorRect.new()
		knob.color = Color(1, 1, 1, 0.55)
		knob.size = Vector2(54, 54)
		add_child(knob)
		_reset()

	func _reset() -> void:
		knob.position = Vector2(48, 48)

	func _update_touch(local: Vector2) -> void:
		if player == null:
			return
		var center: Vector2 = size * 0.5
		var v: Vector2 = local - center
		var limit: float = size.x * 0.5 - 27.0
		if v.length() > limit:
			v = v.normalized() * limit
		knob.position = center + v - Vector2(27, 27)
		player.touch_move = Vector2(v.x, v.y) / limit

	func _release() -> void:
		_active = false
		_touch_index = -1
		_reset()
		if player != null:
			player.touch_move = Vector2.ZERO

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed:
				_active = true
				_touch_index = event.index
				_update_touch(event.position)
			elif event.index == _touch_index:
				_release()
		elif event is InputEventScreenDrag and event.index == _touch_index:
			_update_touch(event.position)
		elif event is InputEventMouseButton:
			if event.pressed:
				_active = true
				_update_touch(event.position)
			elif _active:
				_release()
		elif event is InputEventMouseMotion and _active:
			_update_touch(event.position)


func _ready() -> void:
	var top: PanelContainer = PanelContainer.new()
	top.position = Vector2(16, 16)
	add_child(top)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 18)
	top.add_child(_status)

	var inv_panel: PanelContainer = PanelContainer.new()
	inv_panel.position = Vector2(900, 16)
	inv_panel.custom_minimum_size = Vector2(360, 0)
	add_child(inv_panel)
	_inventory_label = Label.new()
	_inventory_label.add_theme_font_size_override("font_size", 16)
	_inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inv_panel.add_child(_inventory_label)

	_toast = Label.new()
	_toast.position = Vector2(360, 100)
	_toast.custom_minimum_size = Vector2(560, 0)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_theme_font_size_override("font_size", 24)
	_toast.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
	add_child(_toast)

	_joy = Joystick.new()
	_joy.player = player
	_joy.position = Vector2(36, 540)
	add_child(_joy)

	var bar: HBoxContainer = HBoxContainer.new()
	bar.position = Vector2(420, 646)
	bar.size = Vector2(830, 60)
	bar.alignment = BoxContainer.ALIGNMENT_END
	add_child(bar)
	_add_action(bar, "Interact", _on_interact)
	_add_action(bar, "Craft", _on_craft_toggle)
	_add_action(bar, "Place", _on_place_menu)
	_add_action(bar, "Work", _on_work_menu)
	_add_action(bar, "Travel", _on_travel_menu)
	_add_action(bar, "Menu", _on_pause)

	_panel = PanelContainer.new()
	_panel.position = Vector2(340, 110)
	_panel.custom_minimum_size = Vector2(600, 480)
	add_child(_panel)
	var scroll: ScrollContainer = ScrollContainer.new()
	_panel.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	scroll.add_child(list)
	_fill_craft_panel(list)
	_panel.visible = false

	if not Game.toast.is_connected(show_toast):
		Game.toast.connect(show_toast)
	if not Game.state_changed.is_connected(refresh):
		Game.state_changed.connect(refresh)
	if not Game.dialogue_opened.is_connected(_open_dialogue):
		Game.dialogue_opened.connect(_open_dialogue)
	if not Game.dialogue_closed.is_connected(_close_dialogue_panel):
		Game.dialogue_closed.connect(_close_dialogue_panel)


func _click() -> void:
	var a: Node = get_node_or_null("/root/Audio")
	if a != null and a.has_method("play"):
		a.play("click")


func _add_action(bar: HBoxContainer, text: String, handler: Callable) -> void:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(126, 56)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(func(): _click(); handler.call())
	bar.add_child(b)


func _on_interact() -> void:
	if player != null:
		player.interact()


func _on_craft_toggle() -> void:
	_panel.visible = not _panel.visible


func _on_pause() -> void:
	pause_requested.emit()


func _fill_craft_panel(list: VBoxContainer) -> void:
	var title: Label = Label.new()
	title.text = "Crafting"
	title.add_theme_font_size_override("font_size", 24)
	list.add_child(title)
	for id in ItemDB.RECIPES:
		var r: Dictionary = ItemDB.RECIPES[id]
		var btn: Button = Button.new()
		btn.text = "%s  (%s)" % [ItemDB.item_name(id), _cost_text(r["input"])]
		btn.custom_minimum_size = Vector2(560, 42)
		btn.add_theme_font_size_override("font_size", 16)
		btn.pressed.connect(craft_recipe.bind(str(id)))
		list.add_child(btn)
	var close: Button = Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(560, 42)
	close.pressed.connect(_on_craft_toggle)
	list.add_child(close)


func craft_recipe(id: String) -> void:
	Game.craft(id)


func _cost_text(costs: Dictionary) -> String:
	var parts: Array = []
	for id in costs:
		parts.append("%d %s" % [int(costs[id]), ItemDB.item_name(str(id))])
	return ", ".join(parts)


func _open_list(title: String, options: Array) -> void:
	## options: [[label, callable], ...]
	var dlg: PanelContainer = PanelContainer.new()
	dlg.position = Vector2(820, 220)
	dlg.custom_minimum_size = Vector2(420, 0)
	add_child(dlg)
	var v: VBoxContainer = VBoxContainer.new()
	dlg.add_child(v)
	var head: Label = Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 20)
	v.add_child(head)
	for opt in options:
		var b: Button = Button.new()
		b.text = str(opt[0])
		b.custom_minimum_size = Vector2(390, 46)
		b.add_theme_font_size_override("font_size", 17)
		var cb: Callable = opt[1]
		var close_dlg: Callable = func(): dlg.queue_free()
		b.pressed.connect(func(): cb.call(); close_dlg.call())
		v.add_child(b)
	var cancel: Button = Button.new()
	cancel.text = "Cancel"
	cancel.custom_minimum_size = Vector2(390, 46)
	cancel.pressed.connect(func(): dlg.queue_free())
	v.add_child(cancel)


func _on_place_menu() -> void:
	_open_list("Place building at your feet", [
		["Solar Panel", _place_building.bind("solar_panel")],
		["Wind Turbine", _place_building.bind("wind_turbine")],
		["Battery", _place_building.bind("battery")],
		["Farm Plot", _place_building.bind("farm_plot")],
		["Fence", _place_building.bind("fence")],
	])


func _place_building(item_id: String) -> void:
	if player == null:
		return
	var pos: Vector3 = player.global_position + (-player.global_transform.basis.z) * 2.0
	Game.place_building(item_id, pos)


func _on_travel_menu() -> void:
	var options: Array = []
	for id in WorldData.ORDER:
		var island_name: String = WorldData.island_name(str(id))
		if str(id) == Game.current_island:
			island_name += "  (here)"
		options.append([island_name, _travel.bind(str(id))])
	_open_list("Airship travel", options)


func _travel(island_id: String) -> void:
	if Game.travel_to(island_id):
		travel_requested.emit(island_id)


func _on_work_menu() -> void:
	_open_list("Work and care", [
		["Plant seeds", Game.plant_nearest],
		["Harvest / water crops", Game.harvest_all],
		["Fish (near water)", _fish],
		["Eat food", Game.eat_best_food],
		["Build mill", Game.add_machine.bind("mill")],
		["Load wheat into mill", _load_mill],
		["Collect machine output", Game.machine_collect_all],
		["Save game", _save_game],
		["Load game", _load_game],
		["Toggle camera (V)", _toggle_view],
	])


func _fish() -> void:
	if player == null:
		return
	if player.world == null or not player.world.is_near_water(player.global_position):
		Game.toast.emit("Stand near the water to fish")
		return
	Game.try_fish()


func _load_mill() -> void:
	if not Game.machine_load("mill"):
		Game.toast.emit("Mill needs wheat in inventory")


func _save_game() -> void:
	if Game.save_game():
		Game.toast.emit("Game saved")


func _load_game() -> void:
	if Game.load_game() and player != null:
		player.global_position = Vector3(float(Game.player_pos[0]), float(Game.player_pos[1]) + 1.0, float(Game.player_pos[2]))


func _toggle_view() -> void:
	Game.first_person = not Game.first_person
	if player != null:
		player.set_first_person(Game.first_person)


# --- NPC dialogue panel -------------------------------------------------------

func _dlg_button(parent: VBoxContainer, text: String) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(560, 44)
	b.add_theme_font_size_override("font_size", 17)
	parent.add_child(b)
	return b


func _close_dialogue_panel() -> void:
	if _dialogue_panel != null and is_instance_valid(_dialogue_panel):
		_dialogue_panel.queue_free()
	_dialogue_panel = null


func _open_dialogue(npc_index: int) -> void:
	if npc_index < 0 or npc_index >= Game.npcs.size():
		return
	_close_dialogue_panel()
	_panel.visible = false
	var npc: Npc = Game.npcs[npc_index]
	var dlg: PanelContainer = PanelContainer.new()
	dlg.position = Vector2(340, 130)
	dlg.custom_minimum_size = Vector2(600, 0)
	add_child(dlg)
	_dialogue_panel = dlg
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	dlg.add_child(v)
	var head: Label = Label.new()
	head.text = "%s - %s" % [npc.display_name(), npc.role()]
	head.add_theme_font_size_override("font_size", 24)
	v.add_child(head)
	var text: Label = Label.new()
	text.text = npc.dialogue_text()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(560, 0)
	text.add_theme_font_size_override("font_size", 17)
	v.add_child(text)
	var q: Dictionary = npc.quest()
	match npc.quest_state:
		"new":
			var accept: Button = _dlg_button(v, "Accept quest: %s (bring %s)" % [npc.quest_title(), _cost_text(q["need"])])
			accept.pressed.connect(_dlg_accept.bind(npc_index))
		"active":
			var info: Label = Label.new()
			info.text = "Quest: %s - bring %s" % [npc.quest_title(), _cost_text(q["need"])]
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.custom_minimum_size = Vector2(560, 0)
			info.add_theme_font_size_override("font_size", 16)
			info.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
			v.add_child(info)
			if Game.npc_can_complete(npc_index):
				var complete: Button = _dlg_button(v, "Complete quest: %s (get %s)" % [npc.quest_title(), _cost_text(q["reward"])])
				complete.pressed.connect(_dlg_complete.bind(npc_index))
		_:
			var done: Label = Label.new()
			done.text = "Quest complete: %s" % npc.quest_title()
			done.add_theme_font_size_override("font_size", 16)
			done.add_theme_color_override("font_color", Color(0.6, 0.95, 0.6))
			v.add_child(done)
	var trades: Array = npc.trades()
	for i in trades.size():
		var offer: Dictionary = trades[i]
		var tb: Button = _dlg_button(v, "Trade: %s -> %s" % [_cost_text(offer["give"]), _cost_text(offer["get"])])
		tb.pressed.connect(_dlg_trade.bind(npc_index, i))
	var bye: Button = _dlg_button(v, "Goodbye")
	bye.pressed.connect(Game.close_dialogue)


func _dlg_accept(npc_index: int) -> void:
	Game.npc_accept_quest(npc_index)
	_open_dialogue(npc_index)


func _dlg_complete(npc_index: int) -> void:
	Game.npc_complete_quest(npc_index)
	_open_dialogue(npc_index)


func _dlg_trade(npc_index: int, offer_index: int) -> void:
	Game.npc_trade(npc_index, offer_index)
	_open_dialogue(npc_index)


func show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = 2.5


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time, 0.0, 1.0)
	else:
		_toast.modulate.a = 0.0
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 0.2
		refresh()


func refresh() -> void:
	var h: int = int(Game.time_of_day)
	var m: int = int((Game.time_of_day - float(h)) * 60.0)
	_status.text = "Day %d  %02d:%02d  %s  |  %s\nHunger %d%%  Power %.0f/%.0f\nSolar %d  Wind %d  Machines %d  Farms %d  Islands %d/%d" % [
		Game.day, h, m, "Rain" if Game.raining else "Clear", WorldData.island_name(Game.current_island),
		int(Game.hunger), Game.energy.stored, Game.energy.battery_capacity,
		Game.energy.solar_count, Game.energy.wind_count, Game.machines.size(), Game.farm_plots.size(),
		_discovered_count(), WorldData.ORDER.size(),
	]
	var parts: Array = []
	for id in Game.inventory.all_items():
		parts.append("%s: %d" % [ItemDB.item_name(id), Game.inventory.count(id)])
	var inv_text: String = ", ".join(parts) if not parts.is_empty() else "empty"
	_inventory_label.text = "Inventory (%d/%d)\n%s" % [Game.inventory.total_count(), Game.inventory.capacity, inv_text]


func _discovered_count() -> int:
	var seen: int = 0
	for id in WorldData.ORDER:
		if bool(Game.discovered.get(str(id), false)):
			seen += 1
	return seen

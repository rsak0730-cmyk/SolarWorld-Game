# SolarWorld Architecture

## Goals

- One interconnected world, not separate toys.
- Pure gameplay rules in plain GDScript classes, so they run headless and can be tested.
- Thin scene layer that only presents state and sends input.
- Save data is plain dictionaries with a version number.

## Layers

| Layer | Files | Job |
|---|---|---|
| Data | `src/core/item_db.gd`, `src/core/world_data.gd` | Items, recipes, island definitions (name, seed, colours, sky, water flag, resource weights) |
| Rules | `src/core/inventory.gd`, `src/core/simulation.gd`, `src/core/animal.gd`, `src/core/npc.gd`, `src/core/save_system.gd` | Pure logic, no scene tree needed |
| State | `src/core/game_state.gd` (autoload `Game`) | Owns inventory, time, weather, buildings, farm, machines, energy, current island, discovery, animals, NPC quest states; ticks simulation; craft/place/travel/interact/trade/save |
| Settings | `src/core/settings.gd` (autoload `Settings`) | Volume, mouse sensitivity, fullscreen, shadows; `user://settings.cfg`; `apply()` |
| Audio | `src/core/audio.gd` (autoload `Audio`) | Plays the four generated WAV effects on three voices; follows the Master bus volume |
| World | `src/world/island.gd` | One island: terrain mesh + collision, optional water, biome colours and sky, weighted resource nodes with GLB models and respawn, `spawn_point()`, `is_near_water()` |
| Views | `src/world/model_library.gd` | Loads and caches GLB models from `assets/models/`; `spawn(name)` returns `null` when missing |
| Views | `src/world/building_view.gd` | One model per placed building on the current island, crop overlays, spins `Rotor` nodes with the wind |
| Views | `src/world/life_view.gd` | Bodies with collision for the animals and NPCs of the current island; reads positions from `Game` and ground height from the island |
| Assets | `assets/models/*.glb`, `tools/build_models.gd`, `assets/audio/*.wav`, `tools/build_audio.py` | 22 low-poly models and 4 sound effects, each built by a deterministic script |
| Player | `src/player/player.gd` | Movement, camera, mouse/touch look, raycast interaction (resource, animal, NPC), sensitivity from Settings |
| UI | `src/ui/hud.gd` | HUD, joystick, craft/place/work/travel lists, NPC dialogue panel, toasts |
| UI | `src/ui/main_menu.gd` | Title screen, pause menu and settings panel (volume, sensitivity, fullscreen, shadows) |
| Wiring | `src/main.gd`, `src/main.tscn` | Creates world, player, views, HUD and menu; title/pause state; island loading on travel; ticks world when playing |

## Contracts

- `Inventory`: `add -> int`, `remove -> bool` (all or nothing), `has_all(dict)`, `remove_all(dict)`.
- `Simulation.FarmPlot`: `plant(crop) -> bool`, `water_plot(amount)`, `tick(delta, raining)`, `harvest() -> Dictionary`; growth needs water and real time.
- `Simulation.EnergyNetwork`: `tick(delta, daylight, wind, demand) -> float` (served fraction 0..1); stored power clamped to capacity.
- `Simulation.Machine`: `load_item(id, n) -> int`, `can_run()`, `tick(delta, energy_fraction)`, `collect(id, n) -> int`; inputs are consumed only when a cycle completes.
- `Animal`: `tick(delta, rng)` wanders inside its radius and builds the product when fed; `feed(item) -> bool`, `collect() -> Dictionary`, `to_dict`/`from_dict`.
- `Npc`: static `DEFS` (name, role, island, position, model, greeting, quest, trades) plus `quest_state` ("new", "active", "done"); `dialogue_text()` follows the state.
- `WorldData`: `ORDER`, `ISLANDS`, `has_island(id)`, `get_island(id)`, `island_seed(id)`, `island_name(id)`, `pick_weighted(weights, roll) -> String`.
- `SaveSystem`: `save_data(dict, path) -> bool` writes temp, checks JSON, keeps `.bak`; `load_data(path)` falls back to `.bak`; `migrate` upgrades v1 and v2 saves to v3.
- `GameState`: `craft(id)`, `place_building(type, pos)`, `plant_nearest()`, `harvest_all()`, `add_machine(kind)`, `machine_load(kind)`, `machine_collect_all()`, `eat_best_food()`, `travel_to(island_id)`, `interact_animal(index)`, `open_dialogue(index)`, `close_dialogue()`, `npc_accept_quest(index)`, `npc_can_complete(index)`, `npc_complete_quest(index)`, `npc_trade(index, offer)`, `try_fish(roll)`, `save_game()`, `load_game()`.
- `ModelLibrary`: `spawn(name) -> Node3D` returns `null` when the GLB is missing, so callers can fall back.
- `BuildingView` / `LifeView`: `game` is the state they read (`Game` autoload or a test state); `sync()` rebuilds after the island or building list changes.
- `MainMenu`: signals `start_requested(new_game)`, `resume_requested`, `save_requested`, `main_menu_requested`, `quit_requested`; methods `open_title(can_continue)`, `open_pause()`, `open_settings()`, `close_all()`, `is_open()`, `current_mode()`.
- `Settings`: `load_settings()`, `save_settings()`, `apply()`, `normalize()`.

## Time and simulation

`Game.tick(delta)` runs every frame while playing:
1. Advance time of day. One game day is 600 real seconds.
2. Compute weather (wind and rain).
3. Machines that can run place power demand.
4. Energy network serves demand; machine progress uses the served fraction.
5. Farm plots grow if watered (or rained on).
6. Animals update hunger, wandering and product timers.
7. Fishing cooldown drops; hunger slowly drops.

## Flow

- `main.gd` builds the world and player, then opens the title menu with the tree paused.
- "Continue" loads the save; "New Game" resets `Game`. Both reload the saved island, unpause and place the player.
- Travel: HUD calls `Game.travel_to(id)` and emits `travel_requested`; main frees the old island, builds the new one, moves the player to its spawn and re-syncs views.
- Pause: Esc, the Menu button or Android back sets `paused`, releases the mouse and opens the pause panel. Settings opened from the pause menu return to it.
- `MainMenu` and `Audio` run with `PROCESS_MODE_ALWAYS` so they work while paused.

## Anti-exploit rules

- Inventory add/remove is clamped; failed removes change nothing.
- Crafting is all-or-nothing; failed crafts consume nothing.
- Building placement consumes the item before adding the building and records the island.
- Machines consume input only on cycle completion and stop when input is gone or the output buffer is full.
- Farm plots cannot be planted twice and cannot be harvested twice.
- Quests: one accept per quest, turn-in needs the items, consumes them once, cannot repeat.
- Trades: items are removed only when the full cost is available.
- Animal products need hunger at or above 70 for the full produce time; collecting clears the product.
- Save writes are atomic with a backup; a broken main file falls back to the backup.

## Open items

- `Game.tick` runs from main's `_process` only while playing; tests call it directly.
- The mill's logic is complete, but the world has no placed machine building yet, so mill sails do not appear in play.
- UI and 3D visuals have been run headless only; layout on a real screen is not checked.

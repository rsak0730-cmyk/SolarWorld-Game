# SolarWorld Architecture

## Goals

- One interconnected world, not separate toys.
- Pure gameplay rules in plain GDScript classes, so they run headless and can be tested.
- Thin scene layer that only presents state and sends input.
- Save data is plain dictionaries with a version number.

## Layers

| Layer | Files | Job |
|---|---|---|
| Data | `src/core/item_db.gd` | Items and recipes as constant tables |
| Rules | `src/core/inventory.gd`, `src/core/simulation.gd`, `src/core/save_system.gd` | Pure logic, no scene tree needed |
| State | `src/core/game_state.gd` (autoload `Game`) | Owns inventory, time, weather, buildings, farm, machines, energy; ticks simulation; craft/place/save |
| World | `src/world/island.gd` | Terrain mesh + collision, water, resources with respawn, sky |
| Player | `src/player/player.gd` | Movement, camera, raycast interaction, touch input |
| UI | `src/ui/hud.gd` | HUD, joystick, crafting panel, menus |
| Wiring | `src/main.gd`, `src/main.tscn` | Creates world, player, HUD; ticks world each frame |

## Contracts

- `Inventory`: `add -> int`, `remove -> bool` (all or nothing), `has_all(dict)`, `remove_all(dict)`.
- `Simulation.FarmPlot`: `plant(crop) -> bool`, `water_plot(amount)`, `tick(delta, raining)`, `harvest() -> Dictionary`; growth needs water and real time.
- `Simulation.EnergyNetwork`: `tick(delta, daylight, wind, demand) -> float` (served fraction 0..1); stored power clamped to capacity.
- `Simulation.Machine`: `load_item(id, n) -> int`, `can_run()`, `tick(delta, energy_fraction)`, `collect(id, n) -> int`; inputs are consumed only when a cycle completes.
- `SaveSystem`: `save_data(dict, path) -> bool` writes temp, checks JSON, keeps `.bak`; `load_data(path)` falls back to `.bak`; `migrate` upgrades old versions.
- `GameState`: `craft(id)`, `place_building(type, pos)`, `plant_nearest()`, `harvest_all()`, `add_machine(kind)`, `machine_load(kind)`, `machine_collect_all()`, `eat_best_food()`, `save_game()`, `load_game()`.

## Time and simulation

`Game.tick(delta)` runs each frame:
1. Advance time of day. One game day is 600 real seconds.
2. Compute weather (wind and rain).
3. Machines that can run place power demand.
4. Energy network serves demand; machine progress uses the served fraction.
5. Farm plots grow if watered or rained on.
6. Hunger slowly drops.

## Anti-exploit rules

- Inventory add/remove is clamped; failed removes change nothing.
- Crafting is all-or-nothing; failed crafts consume nothing.
- Building placement consumes the item before adding the building.
- Machines consume input only on cycle completion and stop when input is gone or the output buffer is full.
- Farm plots cannot be planted twice and cannot be harvested twice.
- Save writes are atomic with a backup; a broken main file falls back to the backup.

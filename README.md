# SolarWorld

A 3D solar-punk open-world survival, farming, building and automation game.
Built with **Godot 4.8** (GDScript), Android-first.

> Status: **M0 complete, M1-M6 vertical slice playable on desktop.**
> This is not yet a complete game. See [FEATURE_PARITY_TRACKER.md](FEATURE_PARITY_TRACKER.md).

## What works now

- Procedural floating island: terrain, collision, water, trees, rocks, bushes, ore, fiber plants, distant floating islands, sun and day/night sky.
- Third- and first-person player (keyboard/mouse and touch joystick + right-side look drag).
- Resource gathering with respawn timers.
- Persistent inventory (stacking, capacity, save/load).
- Crafting (hand and workbench recipes).
- Building placement for solar panels, wind turbines, batteries, farm plots and fences.
- Farming with real time and water growth, watering, rain, harvest.
- Energy network: solar, wind, battery storage, demand and supply.
- Mill machine that needs power and turns wheat into flour.
- Hunger and eating.
- Save system with versioning, backup and corruption recovery.
- Headless test suite (78 checks, all passing).
- HUD built in code: status, inventory, crafting panel, place menu, work menu, touch joystick.

## Not built yet

NPCs, quests, trading, airships, multiple playable islands, fishing, animals,
weather particles, audio, 3D model assets, main menu, settings screen,
Android device testing, release signing. Details are in the tracker.

## Run on desktop

Install Godot 4.8 stable, open `project.godot`, or run `godot --path .`.

Controls: WASD move, Shift run, Space/G jump, mouse look (click to capture,
Esc release), E interact, V toggle camera, F5 save.

## Run tests (headless)

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
```

The exit code is 0 only when every check passes.

## Project structure

```
project.godot          Godot 4.8 project file
src/core/              Items, recipes, inventory, simulation, save system, Game autoload
src/world/             Procedural island, resources, sky
src/player/            Player controller
src/ui/                HUD, touch joystick, menus
src/main.gd/.tscn      Scene wiring
tests/run_tests.gd     Headless test suite
docs/                  QA and build notes
.github/workflows/     CI
```

More: [ARCHITECTURE.md](ARCHITECTURE.md), [ROADMAP.md](ROADMAP.md),
[TOOL_INVENTORY.md](TOOL_INVENTORY.md), [docs/QA_REPORT.md](docs/QA_REPORT.md).

## License

MIT. See [LICENSE](LICENSE).

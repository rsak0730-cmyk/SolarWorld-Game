# SolarWorld

A 3D solar-punk open-world survival, farming, building and automation game.
Built with **Godot 4.8** (GDScript), Android-first.

> Status: **M0 complete, M1–M6 vertical slice playable on desktop.**
> The project is not yet a complete game. See [FEATURE_PARITY_TRACKER.md](FEATURE_PARITY_TRACKER.md).

## What works now

- Procedural floating island with terrain, collision, water, trees, rocks, bushes, ore, fiber plants, distant floating islands, sun and day/night sky.
- 16 low-poly GLB 3D models (resources, buildings, machines, crops) built by a model forge script and loaded by the game. See [docs/ASSETS.md](docs/ASSETS.md).
- Third- and first-person player (keyboard/mouse and touch joystick + right-side look drag).
- Resource gathering with respawn timers.
- Persistent inventory (stacking, capacity, save/load).
- Crafting (hand and workbench recipes).
- Building placement for solar panels, wind turbines, batteries, farm plots and fences, each shown with its 3D model. Wind turbine and mill rotors spin with the wind. Farm plots show sprouts and then ripe wheat.
- Farming with real time/water growth, watering, rain, harvest.
- Energy network: solar, wind, battery storage, demand and supply.
- Mill machine that needs power and turns wheat into flour.
- Hunger and eating.
- Save system with versioning, backup and corruption recovery.
- Automated headless test suite (94 checks, all passing).
- HUD built in code: status, inventory, crafting panel, place menu, work menu, touch joystick.

## Not built yet

NPCs, quests, trading, airships, multiple playable islands, fishing, animals,
weather particles, audio, textures, main menu, settings screen,
Android device testing, release signing. Models for workbench, smelter and
oven exist as assets but are not placed in the world yet. Details are in the tracker.

## Run on desktop

1. Install Godot 4.8 stable.
2. Open `project.godot` in the editor, or run:
   `godot --path .`

Controls: WASD move, Shift run, Space/G jump, mouse look (click to capture,
Esc release), E interact, V toggle camera, F5 save.

## Run tests (headless)

```
godot --headless --path . -s res://tools/build_models.gd   # build GLB models
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
```

CI runs these steps in this order on every push, then commits the built models
to `main`.

Exit code is 0 only when every check passes.

## Project structure

```
project.godot          Godot 4.8 project file
src/core/              Items, recipes, inventory, simulation, save system, Game autoload
src/world/             Procedural island, resources, sky, model library, building view
src/player/            Player controller
src/ui/                HUD, touch joystick, menus
src/main.gd/.tscn      Scene wiring
assets/models/         16 GLB 3D models (built by tools/build_models.gd)
tools/build_models.gd  Model forge: builds the GLB models headless
tests/run_tests.gd     Headless test suite
docs/                  QA, assets and build notes
.github/workflows/     CI
```

More: [ARCHITECTURE.md](ARCHITECTURE.md), [ROADMAP.md](ROADMAP.md),
[TOOL_INVENTORY.md](TOOL_INVENTORY.md), [docs/QA_REPORT.md](docs/QA_REPORT.md),
[docs/ASSETS.md](docs/ASSETS.md).

## License

MIT. See [LICENSE](LICENSE).

# SolarWorld

A 3D solar-punk open-world survival, farming, building and automation game.
Built with **Godot 4.8** (GDScript), Android-first.

> Status: **M0 complete. M1–M12 each have working parts, but none is fully finished.**
> See [FEATURE_PARITY_TRACKER.md](FEATURE_PARITY_TRACKER.md) and
> [ROADMAP.md](ROADMAP.md) for the exact state. This is not yet a complete game.

## What works now

- **Main menu** with Continue, New Game, Settings and Quit. **Pause menu** (Esc or
  Menu button) with Resume, Save, Settings, Main Menu and Quit.
- **Settings**: master volume, mouse sensitivity, fullscreen and shadows. Saved
  in `user://settings.cfg` and applied at once.
- **Four floating islands**: Verdant Home, Amber Highlands, Mistfall Atoll and
  Skyreach. Each has its own seed, ground and sky colours, water flag and
  resource weights. Travel between them from the **Travel** menu (airship
  route); visited islands are saved.
- **Animals**: 3 sunfowl and 2 skydeer on each island. They wander near home,
  get hungry and make eggs or milk when fed. Look at one and press Interact to
  feed it (fiber, berries or wheat) or collect its product.
- **NPCs**: one villager per island (Mira, Odo, Sena, Taro) with dialogue, one
  quest each and barter trades. Look at one and press Interact to talk.
- **Fishing**: stand on a shore of an island with water and use Work > Fish.
- 22 low-poly GLB 3D models (resources, buildings, crops, stations, animals,
  NPCs), built by a headless model forge. See [docs/ASSETS.md](docs/ASSETS.md).
- Four short generated sound effects (click, gather, place, quest complete)
  that follow the master volume setting.
- Procedural floating island with terrain, collision, water, resource nodes
  with respawn, distant floating islands, sun and day/night sky.
- Third- and first-person player (keyboard/mouse and touch joystick + look
  drag). Click the game view to capture the mouse.
- Resource gathering, persistent inventory, crafting (hand and workbench),
  building placement with 3D models, farming, energy (solar, wind, battery),
  mill machine, hunger and eating.
- Save system with version 3, backups, corruption fallback and migration from
  versions 1 and 2.
- 195 automated headless checks, all passing.

## Not built yet

Full list in [FEATURE_PARITY_TRACKER.md](FEATURE_PARITY_TRACKER.md). Main gaps:
free-flying airships, more crops and greenhouses, animal breeding and pens,
more quests and reputation, fishing minigame and events, textures, character
animations, music and ambient audio, storage containers, placement preview,
release signing and AAB, and testing on a real Android device.

## Run on desktop

1. Install Godot 4.8 stable.
2. Build the generated assets once (or let CI do it):
   `godot --headless --path . -s res://tools/build_models.gd`
   and `python3 tools/build_audio.py`
3. Open `project.godot` in the editor, or run `godot --path .`

Controls: WASD move, Shift run, Space/G jump, click view for mouse look,
Esc pause, E interact, V toggle camera, F5 save.

## Run tests (headless)

```
godot --headless --path . -s res://tools/build_models.gd   # build GLB models
python3 tools/build_audio.py                               # build WAV effects
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
```

CI runs these steps in this order on every push, then commits the built models
and audio to `main`. Exit code is 0 only when every check passes.

## Project structure

```
project.godot          Godot 4.8 project file (autoloads: Game, Settings, Audio)
src/core/              World data, items, inventory, simulation, animals, NPCs,
                       save system, settings, audio, Game autoload
src/world/             Island (biomes, resources), model library, building view, life view
src/player/            Player controller
src/ui/                HUD (craft, place, work, travel, dialogue), main/pause/settings menu
src/main.gd/.tscn      Scene wiring and menu flow
assets/models/         22 GLB 3D models (built by tools/build_models.gd)
assets/audio/          4 WAV sound effects (built by tools/build_audio.py)
tools/                 Model forge and audio forge scripts
tests/run_tests.gd     Headless test suite
docs/                  QA, assets and build notes
.github/workflows/     CI
```

More: [ARCHITECTURE.md](ARCHITECTURE.md), [ROADMAP.md](ROADMAP.md),
[TOOL_INVENTORY.md](TOOL_INVENTORY.md), [docs/QA_REPORT.md](docs/QA_REPORT.md),
[docs/ASSETS.md](docs/ASSETS.md).

## License

MIT. See [LICENSE](LICENSE).

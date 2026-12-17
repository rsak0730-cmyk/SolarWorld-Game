# 3D Model and Audio Assets

All 3D models in SolarWorld are low-poly **GLB (glTF 2.0)** files in
`assets/models/`. They are built from simple parts by a headless Godot script,
`tools/build_models.gd` (the "model forge"). Sound effects are short **WAV**
files in `assets/audio/`, built by `tools/build_audio.py`.

> Status: models and sounds load and are wired into the game (tested headless).
> They have **not been seen or heard on a real screen/speaker** because this
> environment has no display, GPU or audio output. Check them in the Godot
> editor before release.

## Model list

| Model | Use | Triangles | Parts | Size |
|---|---|---|---|---|
| `tree` | Resource: wood | 468 | 7 | 21.8 KB |
| `rock` | Resource: stone | 200 | 4 | 12.2 KB |
| `ore_rock` | Resource: iron ore | 332 | 6 | 15.1 KB |
| `bush` | Resource: berries | 384 | 7 | 15.4 KB |
| `fiber_plant` | Resource: plant fiber | 948 | 11 | 16.5 KB |
| `solar_panel` | Building: power from sun | 156 | 11 | 12.7 KB |
| `wind_turbine` | Building: power from wind (Rotor spins) | 308 | 12 | 18.1 KB |
| `battery` | Building: power storage | 204 | 11 | 12.5 KB |
| `farm_plot` | Building: soil bed | 252 | 21 | 9.8 KB |
| `fence` | Building: fence with lamp | 96 | 8 | 7.3 KB |
| `wheat_sprout` | Crop overlay: growing wheat | 450 | 18 | 9.5 KB |
| `wheat_crop` | Crop overlay: ripe wheat | 2088 | 24 | 18.8 KB |
| `sunfowl` | Animal: lays eggs | 502 | 16 | 29.2 KB |
| `skydeer` | Animal: gives milk | 902 | 24 | 39.7 KB |
| `npc_mira` | NPC: Mira the Gardener (home island) | 538 | 18 | 30.0 KB |
| `npc_odo` | NPC: Odo the Airship Trader (Amber Highlands) | 506 | 17 | 26.1 KB |
| `npc_sena` | NPC: Sena the Sky Fisher (Mistfall Atoll) | 506 | 17 | 26.1 KB |
| `npc_taro` | NPC: Taro the Herder (Skyreach) | 542 | 17 | 25.6 KB |
| `workbench` | Crafting station (model only, not placed yet) | 204 | 15 | 16.0 KB |
| `smelter` | Smelting station (model only, not placed yet) | 264 | 12 | 17.4 KB |
| `mill` | Machine: grinds wheat (Rotor sails; model not placed yet) | 524 | 17 | 28.2 KB |
| `oven` | Baking station (model only, not placed yet) | 312 | 11 | 20.1 KB |

Total: 22 models, 10,686 triangles, 329 nodes, about 428 KB.

## Design rules

- **Units:** metres. Origin is the bottom centre, so a model sits on the ground.
- **Front:** +Z is the front of a building, animal or NPC. `BuildingView` turns
  buildings toward the home clearing centre; `LifeView` turns NPCs to the
  centre and animals along their walking direction.
- **Low poly:** cylinders have 5 to 12 sides; spheres have 5 to 10 sides and
  3 to 5 rings. Most models are a few hundred triangles.
- **Shared palette:** 31 named materials (wood, plank, leaf, stone, solar blue,
  copper, brass, cream, glow colors, skin, fur, and so on). Materials are
  reused across models to keep draw calls and memory low on Android.
- **No textures:** flat PBR colours only (roughness and metallic set, a few
  emissive lamps). Textures can be added later without changing the layout.
- **No transparency:** all materials are opaque, so there are no sorting
  problems on mobile GPUs.
- **Moving parts:** wind turbine blades and mill sails sit under a child node
  named `Rotor`, with the spin axis along local Z. `BuildingView` rotates it
  with the game wind value.
- **Crop overlays:** `farm_plot` has no crop in the model. `BuildingView` adds
  `wheat_sprout` when a plot has a crop and `wheat_crop` when the crop is ripe.
- **Animals:** `sunfowl` is sized 0.6 and `skydeer` 0.8 in `Animal.KINDS`; the
  size is set on the model root by `LifeView`.
- **NPCs:** the four villagers share one builder (`_person`) with different
  coat, skin and hat styles (straw hat, cap, hood, beanie).

## Sound effects

| File | Use | Length | Size |
|---|---|---|---|
| `ui_click.wav` | Menu and HUD buttons | 0.09 s | 4.0 KB |
| `gather.wav` | Gathered item, harvest, caught fish | 0.22 s | 9.7 KB |
| `place.wav` | Building placed | 0.24 s | 10.6 KB |
| `success.wav` | Quest complete | 0.50 s | 22.1 KB |

Format: 16-bit mono PCM, 22,050 Hz, total about 46 KB. Built by
`tools/build_audio.py` (Python standard library only, deterministic). The
`Audio` autoload plays them on three voices. Volume follows the Master bus,
which the Settings master volume slider controls.

## How the game uses the models

- `src/world/model_library.gd` (`ModelLibrary`) loads and caches each GLB and
  spawns instances. A missing model returns `null`.
- `src/world/island.gd` spawns the five resource models with a random yaw and
  size (0.88 to 1.18). If a model is missing, it falls back to simple
  primitives. Collision shapes are separate and unchanged.
- `src/world/building_view.gd` (`BuildingView`) shows one model per placed
  building on the current island, adds crop overlays for farm plots, and spins
  `Rotor` nodes. If a model is missing, it shows a colored box.
- `src/world/life_view.gd` (`LifeView`) spawns the animals and NPCs of the
  current island as bodies with collision and a GLB model, and moves them each
  frame from the saved game state and island ground height. The player's
  interact ray reads the body meta (`animal` or `npc`) to feed, collect or talk.

## Rebuild the models and sounds

```
godot --headless --path . -s res://tools/build_models.gd
python3 tools/build_audio.py
godot --headless --path . --import
```

Both forges overwrite their output files and are deterministic: building twice
gives byte-identical files. The model forge prints one line per model and exits
with code 0 only when all exports succeed.

GitHub Actions runs both forges on every push (see `.github/workflows/ci.yml`)
and commits changed `assets/models/*.glb` and `assets/audio/*.wav` files back
to `main`. A fresh clone therefore has the assets after the CI job finishes.
Before the first CI run, run the commands above; without the files the game
uses primitive fallbacks and silent sound effects.

Godot writes `.glb.import` and `.wav.import` files next to the assets; these
are ignored by git and created by `--import` (CI runs `--import` before tests).

To add a model: write a new function in `tools/build_models.gd`, add it to the
`builders` table, add its name to `ModelLibrary.MODEL_NAMES`, and rebuild.

## Checks

- CI runs both forges, then `--import`, then the tests, on every push.
- `tests/run_tests.gd` checks that all 22 models load and instantiate, that the
  wind turbine and mill have a `Rotor`, that the solar panel has frame, cells
  and pole, that a missing model returns `null`, that all 4 WAV effects load as
  `AudioStream` and that the click effect has a short length.
- The same suite checks `BuildingView` (one model per building, island filter,
  crop overlays) and `LifeView` (bodies, model meshes, meta indices per island).
- The test run is headless. It proves loading and wiring, not the visual look
  or the sound.

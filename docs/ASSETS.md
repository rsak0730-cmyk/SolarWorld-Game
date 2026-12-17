# 3D Model Assets

All 3D models in SolarWorld are low-poly **GLB (glTF 2.0)** files in
`assets/models/`. They are built from simple parts by a headless Godot script,
`tools/build_models.gd` (the "model forge"). No binary 3D editor files are
needed, and the models can be rebuilt at any time.

> Status: models load and are placed in the game (tested headless). They have
> **not been viewed on a screen yet** because this environment has no display
> and no GPU. Check the look in the Godot editor before release.

## Model list

| Model | Use | Triangles | Parts | Size |
|---|---|---|---|---|
| `tree` | Resource: wood | 468 | 7 | 22.4 KB |
| `rock` | Resource: stone | 200 | 4 | 12.5 KB |
| `ore_rock` | Resource: iron ore | 332 | 6 | 15.5 KB |
| `bush` | Resource: berries | 384 | 7 | 15.8 KB |
| `fiber_plant` | Resource: plant fiber | 948 | 11 | 16.9 KB |
| `solar_panel` | Building: power from sun | 156 | 11 | 13.0 KB |
| `wind_turbine` | Building: power from wind (Rotor spins) | 308 | 12 | 18.5 KB |
| `battery` | Building: power storage | 204 | 11 | 12.8 KB |
| `farm_plot` | Building: soil bed | 252 | 21 | 10.1 KB |
| `fence` | Building: fence with lamp | 96 | 8 | 7.5 KB |
| `wheat_sprout` | Crop overlay: growing wheat | 450 | 18 | 9.7 KB |
| `wheat_crop` | Crop overlay: ripe wheat | 2088 | 24 | 19.3 KB |
| `workbench` | Crafting station (model only, not placed yet) | 204 | 15 | 16.4 KB |
| `smelter` | Smelting station (model only, not placed yet) | 264 | 12 | 17.8 KB |
| `mill` | Machine: grinds wheat (Rotor sails spin) | 524 | 17 | 28.9 KB |
| `oven` | Baking station (model only, not placed yet) | 312 | 11 | 20.6 KB |

Total: 16 models, 7,190 triangles, about 257 KB.

## Design rules

- **Units:** metres. Origin is the bottom centre, so a model sits on the ground.
- **Front:** +Z is the front of a building. `BuildingView` turns it toward the
  home clearing centre.
- **Low poly:** cylinders have 6 to 12 sides; spheres have 6 to 10 sides and
  3 to 5 rings. Each model is a few hundred triangles, except the wheat patch.
- **Shared palette:** 26 named materials (wood, plank, leaf, stone, solar blue,
  copper, brass, cream, glow colors, and so on). Materials are reused across
  models to keep draw calls and memory low on Android.
- **No textures:** flat PBR colours only (roughness and metallic set, a few
  emissive lamps). Textures can be added later without changing the layout.
- **No transparency:** all materials are opaque, so there are no sorting
  problems on mobile GPUs.
- **Moving parts:** wind turbine blades and mill sails sit under a child node
  named `Rotor`, with the spin axis along local Z. `BuildingView` rotates it
  with the game wind value.
- **Crop overlays:** `farm_plot` has no crop in the model. `BuildingView` adds
  `wheat_sprout` when a plot has a crop and `wheat_crop` when the crop is ripe.

## How the game uses the models

- `src/world/model_library.gd` (`ModelLibrary`) loads and caches each GLB and
  spawns instances. A missing model returns `null`.
- `src/world/island.gd` spawns the five resource models with a random yaw and
  size (0.88 to 1.18). If a model is missing, it falls back to simple
  primitives. Collision shapes are separate and unchanged.
- `src/world/building_view.gd` (`BuildingView`) shows one model per placed
  building, adds crop overlays for farm plots, and spins `Rotor` nodes. If a
  model is missing, it shows a colored box.

## Rebuild the models

```
godot --headless --path . -s res://tools/build_models.gd
godot --headless --path . --import
```

The forge overwrites every `assets/models/*.glb` file. It prints one line per
model and exits with code 0 only when all exports succeed. The output is
deterministic: building twice gives byte-identical files.

GitHub Actions runs the forge on every push (see `.github/workflows/ci.yml`)
and commits changed GLB files back to `main`. A fresh clone therefore has the
models after the CI job finishes. Before the first CI run, run the two commands
above to create them; without the GLB files the game uses primitive fallbacks.

Godot writes `.glb.import` files next to the models; these are ignored by git
and created by `--import` (CI runs `--import` before the tests).

To add a model: write a new function in `tools/build_models.gd`, add it to the
`builders` table, add its name to `ModelLibrary.MODEL_NAMES`, and rebuild.

## Checks

- CI runs the model forge, then `--import`, then the tests, on every push.
- `tests/run_tests.gd` checks that all 16 models load and instantiate, that the
  models contain mesh parts, that wind turbine and mill have a `Rotor`, that
  the solar panel has frame, cells and pole, and that a missing model returns
  `null`.
- The same suite checks `BuildingView`: one model per placed building, sprouts
  and ripe wheat overlays, crop cleared after harvest, and models removed when
  buildings are removed.
- The test run is headless. It proves loading and wiring, not the visual look.

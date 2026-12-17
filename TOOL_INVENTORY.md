# Tool Inventory

Only tools actually inspected or tested are listed with real results.

| Tool | Source | License | Version | Purpose | Result |
|---|---|---|---|---|---|
| Godot Engine | https://github.com/godotengine/godot/releases/tag/4.8-stable | MIT | 4.8.stable.official.6b1d9928d | Game engine, headless import, tests, export | Downloaded Linux editor, ran import, test suite and main scene headless |
| Godot Export Templates | https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz | MIT | 4.8.stable | Android export templates | Downloaded (1.35 GB), see docs/QA_REPORT.md for export test result |
| Git | system package | GPL-2.0 | installed | Version control | Used for local commits |
| GitHub integration | Freebuff connected app | - | - | Repository, commits, CI | Created repo and pushed files |
| Godot built-in FastNoiseLite | Godot module | MIT | 4.8 | Terrain noise | Used in `src/world/island.gd` |
| Godot GLTFDocument | Godot module | MIT | 4.8 | GLB export of models | Used by `tools/build_models.gd`; built 16 GLB files, exit 0 |

## Not used (not available or not needed for M0)

- Blender: not installed in this environment. Models are built from primitive parts by `tools/build_models.gd` and exported with Godot's GLTFDocument.
- Jolt Physics, Terrain3D, Effekseer, Material Maker, Voxel Tools, Recast, meshoptimizer, ozz-animation, BGFX: not evaluated or not integrated.
- AI 3D generators (TRELLIS.2, Hunyuan3D): not evaluated. No generated assets are in the repo.
- Android SDK / emulator / real device: not available here. Android export status is reported in docs/QA_REPORT.md.

No paid tools, paid APIs, or subscriptions are used.

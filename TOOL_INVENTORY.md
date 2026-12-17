# Tool Inventory

Only tools actually inspected or tested are listed with real results.

| Tool | Source | License | Version | Purpose | Result |
|---|---|---|---|---|---|
| Godot Engine | https://github.com/godotengine/godot/releases/tag/4.8-stable | MIT | 4.8.stable.official.6b1d9928d | Game engine, headless import, tests, export | Ran forge, import, 195 tests, flow check and main scene headless |
| Godot Export Templates | https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz | MIT | 4.8.stable | Android export templates | Used earlier to build and check a debug APK |
| Git | system package | GPL-2.0 | installed | Version control | Used for local commits |
| GitHub integration | Freebuff connected app | - | - | Repository, commits, CI | Created repo, pushed files, verified CI runs |
| GitHub Actions | GitHub | - | - | CI: forge, import, tests, commit generated assets | Runs on main pass; commits generated models and audio |
| Godot built-in FastNoiseLite | Godot module | MIT | 4.8 | Terrain noise | Used in `src/world/island.gd` |
| Godot GLTFDocument | Godot module | MIT | 4.8 | GLB export of models | Used by `tools/build_models.gd`; built 22 GLB files, exit 0 |
| Godot AudioStreamWAV importer | Godot module | MIT | 4.8 | WAV import and playback | 4 generated WAV files imported and loaded in tests |
| Python standard library (`wave`, `struct`, `math`) | system Python 3.12.3 | PSF-2.0 | 3.12.3 | Sound-effect generator | `tools/build_audio.py` wrote 4 WAV files, exit 0 |

## Not used

- Blender: not installed in this environment. Models are built from primitive
  parts by `tools/build_models.gd` and exported with Godot's GLTFDocument.
- Music, voice or recorded audio assets: none. Sound effects are generated sine tones.
- Jolt Physics, Terrain3D, Effekseer, Material Maker, Voxel Tools, Recast,
  meshoptimizer, ozz-animation, BGFX: not evaluated or not integrated.
- AI 3D generators (TRELLIS.2, Hunyuan3D): not evaluated. No generated assets are in the repo.
- Android emulator or real device: not available here. APK status is reported in docs/QA_REPORT.md.

No paid tools, paid APIs, or subscriptions are used.

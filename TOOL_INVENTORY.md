# Tool Inventory

Only tools actually inspected or tested are listed with real results.

| Tool | Source | License | Version | Purpose | Result |
|---|---|---|---|---|---|
| Godot Engine | https://github.com/godotengine/godot/releases/tag/4.8-stable | MIT | 4.8.stable.official.6b1d9928d | Game engine, headless import, tests, export | Downloaded Linux editor; ran import, test suite, main scene headless and Android export |
| Godot Export Templates | https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz | MIT | 4.8.stable | Android export templates | Installed; used for the debug APK |
| Temurin JDK | https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse | GPLv2 with Classpath Exception | 17.0.21.1+2 | keytool, apksigner | Used for debug keystore and signature checks |
| Android SDK command-line tools 11076708, platform-tools, platforms;android-36, build-tools;36.1.0 | https://dl.google.com/android/repository/ | Android SDK license | - | APK validation and signing | Installed; export verified |
| Git | system package | GPL-2.0 | installed | Local version control | Used locally |
| GitHub integration | Freebuff connected app | - | - | Repository, commits | Created repo and pushed files |
| Godot built-in FastNoiseLite | Godot module | MIT | 4.8 | Terrain noise | Used in `src/world/island.gd` |

## Not used

- Blender: not installed in this environment.
- Jolt Physics, Terrain3D, Effekseer, Material Maker, Voxel Tools, Recast, meshoptimizer, ozz-animation, BGFX: not evaluated or not integrated.
- AI 3D generators (TRELLIS.2, Hunyuan3D): not evaluated. No generated assets are in the repo.
- Android emulator / real device: not available here.
- No paid tools, paid APIs, or subscriptions are used.

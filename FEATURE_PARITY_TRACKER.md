# Feature Parity Tracker

Legend: **Done** = built and tested. **Partial** = part works. **Not done** = missing.

| Area | Feature | Status | Notes |
|---|---|---|---|
| Player | Movement, run, jump | Done | Keyboard + touch joystick |
| Player | First/third person toggle | Done | V key or Work menu |
| Player | Mouse/touch look | Done | Touch: drag on right side |
| Player | Animations, swimming | Not done | Capsule mesh placeholder |
| World | Procedural island terrain + collision | Done | 90 m island |
| World | Water plane, distant islands | Done | Visual only |
| World | Day/night sun cycle | Done | Driven by game time |
| World | Weather | Partial | Rain + wind values affect farm/energy; no particles |
| World | Multiple playable biomes/islands | Not done | |
| 3D models | Resource and building models | Done | 16 GLB models, 7,190 triangles, built by `tools/build_models.gd`; loads and placement tested headless, not yet viewed on a screen |
| 3D models | Station and machine models | Partial | Workbench, smelter, oven models exist as assets; only placed buildings and the mill visual are wired in |
| 3D models | Textures, animations, character model | Not done | Flat PBR colours, capsule player placeholder |
| Resources | Wood, stone, berry, fiber, ore nodes | Done | Respawn timers |
| Resources | Special exploration resources | Not done | |
| Inventory | Stacking, capacity, persistence | Done | |
| Inventory | Storage containers | Not done | |
| Crafting | Recipes, station locks | Done | Hand + workbench unlocked |
| Building | Placement with item consumption | Done | No preview, grid, or collision check |
| Building | Upgrades, houses, greenhouses | Not done | |
| Farming | Soil, planting, watering, growth, harvest | Done | Real time + water |
| Farming | Rain watering | Done | |
| Farming | Irrigation, greenhouses, crop variety | Not done | Only wheat |
| Animals | Any animal system | Not done | |
| Energy | Solar, wind, battery, demand | Done | |
| Energy | Upgrades, distribution UI | Not done | |
| Automation | Mill with power + buffers | Done | |
| Automation | Scheduler, transport, chains | Not done | |
| Exploration | Airships, travel, discoveries | Not done | |
| NPCs | Dialogue, quests, trading | Not done | |
| Activities | Fishing, events | Not done | Item exists only |
| UI | Gameplay HUD, crafting, place/work menus | Done | Built in code, no main menu yet |
| UI | Main menu, settings, map, journal | Not done | |
| Save | Versioning, backup, corruption fallback | Done | Tested headless |
| Save | Cold-relaunch test on Android | Not done | |
| Audio | Music, sound effects | Not done | |
| Android | Touch controls | Partial | Joystick and drag look, not device-tested |
| Android | APK export | Not verified | Export preset added, build not yet verified |
| QA | Unit/integration tests | Done | 94 checks |
| QA | Device performance/emulator tests | Not done | No Android device in this environment |

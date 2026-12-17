# Feature Parity Tracker

Legend: **Done** = built and tested. **Partial** = part works. **Not done** = missing.
"Tested" means headless tests or headless flow checks; no screen or device test has been done.

| Area | Feature | Status | Notes |
|---|---|---|---|
| Player | Movement, run, jump | Done | Keyboard + touch joystick |
| Player | First/third person toggle | Done | V key or Work menu |
| Player | Mouse/touch look | Done | Click view to capture mouse; touch: drag on right side |
| Player | Animations, swimming | Not done | Capsule mesh placeholder |
| Menu | Title screen, Continue, New Game, Quit | Done | Built in code; start/pause flow checked headless |
| Menu | Pause menu, save, return to title | Done | Esc, Menu button or Android back |
| Settings | Volume, mouse sensitivity, fullscreen, shadows | Done | Saved in `user://settings.cfg`; no key rebinding |
| World | Procedural island terrain + collision | Done | 90 m island per isle |
| World | Four floating islands | Done | Verdant Home, Amber Highlands, Mistfall Atoll, Skyreach; own seed, colours, sky, water flag, resource weights |
| World | Airship travel, discovery tracking | Done | Travel menu teleports to the island spawn; discovery saved |
| World | Free airship flight | Not done | Travel is a menu, not flight |
| World | Day/night sun cycle | Done | Driven by game time |
| World | Weather | Partial | Rain + wind values affect farm/energy; no particles |
| 3D models | Resource, building, crop, station models | Done | 16 models, part of 22 GLB files; loads and placement tested headless, not viewed on screen |
| 3D models | Animal and NPC models | Done | sunfowl, skydeer, npc_mira, npc_odo, npc_sena, npc_taro (22 models, 10,686 triangles, 428 KB) |
| 3D models | Placed station and machine models | Partial | workbench, smelter, oven exist as assets only; mill logic works but its model is not placed in the world; no rotor animation in the world except the wind turbine (BuildingView animates any building of type `mill` if one is added) |
| 3D models | Textures, animations, character model | Not done | Flat PBR colours; player is a capsule |
| Resources | Wood, stone, berry, fiber, ore nodes | Done | Respawn timers; biome-weighted mix per island |
| Resources | Special exploration resources | Not done | |
| Inventory | Stacking, capacity, persistence | Done | |
| Inventory | Storage containers | Not done | |
| Crafting | Recipes, station locks | Done | Hand + workbench unlocked |
| Building | Placement with item consumption | Done | Per-island building lists; no preview, grid, or collision check |
| Building | Upgrades, houses, greenhouses | Not done | |
| Farming | Soil, planting, watering, growth, harvest | Done | Real time + water |
| Farming | Rain watering | Done | |
| Farming | Irrigation, greenhouses, crop variety | Not done | Only wheat |
| Animals | Wandering, hunger, feeding, products | Partial | 3 sunfowl + 2 skydeer per island; feed fiber/berry/wheat; collect egg/milk; no breeding, pens or path finding |
| Energy | Solar, wind, battery, demand | Done | |
| Energy | Upgrades, distribution UI | Not done | |
| Automation | Mill with power + buffers | Done | Logic only; no placed model in the world |
| Automation | Smelter and oven production | Partial | Rules exist in `Simulation.Machine`; no way to build or feed them yet |
| Automation | Scheduler, transport, chains | Not done | |
| Exploration | Airships, travel, discoveries | Partial | Travel menu + discovered islands; no airship model, no flight |
| NPCs | Dialogue, quests, trading | Partial | 4 villagers, 4 quests, barter trades; no reputation, branching or quest chains |
| Activities | Fishing | Partial | Shore fishing with cooldown and miss chances; no minigame |
| Activities | Events | Not done | |
| UI | Gameplay HUD, crafting, place/work menus | Done | Built in code |
| UI | Travel menu, NPC dialogue panel | Done | Built in code; flow checked headless |
| UI | Map, journal/quest log | Not done | Quest state shows in the NPC dialogue |
| Save | Versioning (v3), backup, corruption fallback | Done | Tested headless |
| Save | Migration from v1 and v2 saves | Done | Tested headless |
| Save | Cold-relaunch test on Android | Not done | |
| Audio | Sound effects | Partial | 4 generated WAV effects (click, gather, place, success); no music, ambience or animal sounds |
| Android | Touch controls | Partial | Joystick and drag look; no dedicated touch button for Interact added beyond the HUD bar; not device-tested |
| Android | APK export | Partial | Debug APK rebuilt with the new features (26.7 MiB, arm64-v8a, v2/v3 signed, 22 GLB + 4 WAV inside); not installed or run on a device |
| QA | Unit/integration tests | Done | 195 checks |
| QA | Headless menu/travel/dialogue flow check | Done | Temporary scene drove title, start, travel, dialogue, pause, settings, save, continue, main menu |
| QA | Device performance/emulator tests | Not done | No Android device in this environment |
| QA | View the game or models on a screen | Not done | No display or GPU in this environment |

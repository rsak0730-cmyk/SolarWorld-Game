# Roadmap

Milestones follow the master build prompt. Status is honest: only mark done with evidence.
No milestone below M12 is fully complete yet; each has working, tested parts.

| ID | Milestone | Status |
|---|---|---|
| M0 | Architecture, repo, Godot 4.8 setup, tests, CI, docs | **Done** (project, 195 headless checks, CI runs forge + tests and commits assets, docs) |
| M1 | World and player foundation | **Partial** (island, player, first/third person, touch joystick, title and pause menu, settings; no animations, swimming or key rebinding) |
| M2 | Resources and inventory | **Partial** (5 resource nodes with respawn and biome weights, persistent inventory, animal products; no storage containers or special resources) |
| M3 | Crafting and construction | **Partial** (recipes, per-island placement, 3D building models; no preview, grid mode, collision check, station placement or upgrades) |
| M4 | Farming and animals | **Partial** (farming with water and rain; sunfowl and skydeer with hunger, feeding and products; no greenhouses, irrigation, breeding or pens) |
| M5 | Renewable energy | **Partial** (solar, wind, batteries, demand; no upgrades or distribution UI) |
| M6 | Automation and production | **Partial** (mill with power and buffers; smelter/oven rules exist without a way to build or feed them; no scheduler or transport) |
| M7 | Exploration and transportation | **Partial** (4 islands with own biomes, airship travel menu, discovery tracking saved; no free flight, special resources or airship model) |
| M8 | NPCs and progression | **Partial** (4 villagers, dialogue, one quest each, barter trades, saved quest states; no reputation, branching or quest chains) |
| M9 | Additional activities | **Partial** (shore fishing with cooldown; no minigame or events) |
| M10 | Art and audio production | **Partial** (22 GLB models including animals and NPCs, 4 generated WAV sound effects, coded UI; no textures, animations, character model, music or ambient sound) |
| M11 | Android optimization and QA | **Partial** (low-poly models, opaque shared materials, shadows toggle, debug APK rebuilt with the new features and checked statically; no device run or profiling) |
| M12 | Release preparation | **Partial** (menu, settings, versioned save v3 with migration, docs, CI; no release signing, AAB, store listing or playtest) |

## Next steps

1. Rebuild the Android debug APK with the new features and test on a real device.
2. View the game in the Godot editor: menu layout, island looks, animal and NPC models, dialogue panel.
3. Placement preview and collision check; station placement for workbench, smelter and oven.
4. Animal pens and breeding; more crops and greenhouses.
5. Free-flying airship and special exploration resources on the far islands.
6. More quests, quest log/journal and reputation.
7. Music, ambience and textures; release signing and AAB.

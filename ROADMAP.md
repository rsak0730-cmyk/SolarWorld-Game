# Roadmap

Milestones follow the master build prompt. Status is honest: only mark done with evidence.

| ID | Milestone | Status |
|---|---|---|
| M0 | Architecture, repo, Godot 4.8 setup, tests, CI, docs | **Done** (repo, project, 94 tests pass, CI, docs) |
| M1 | World and player foundation | **Partial** (island, player, camera, controls, interaction; no main menu) |
| M2 | Resources and inventory | **Partial** (5 resource nodes with respawn, persistent inventory; no storage containers) |
| M3 | Crafting and construction | **Partial** (recipes, placement, save/load; no previews, grid mode, workstations, upgrades) |
| M4 | Farming and animals | **Partial** (soil, water, growth, harvest, rain; no animals, greenhouses, irrigation) |
| M5 | Renewable energy | **Partial** (solar, wind, batteries, demand; no upgrades or machine UI) |
| M6 | Automation and production | **Partial** (mill machine with power and buffers; no scheduler, transport, UI) |
| M7 | Exploration and transportation | Not started (distant islands are visual only) |
| M8 | NPCs and progression | Not started |
| M9 | Additional activities (fishing, events) | Not started |
| M10 | Art and audio production | **Partial** (16 low-poly GLB models for resources, buildings and machines; no textures, character model or audio) |
| M11 | Android optimization and QA | Not started (Android config prepared, export not verified) |
| M12 | Release preparation | Not started |

## Next steps

1. Verify the Android debug export and install on one real device.
2. Main menu, pause, settings, save slots.
3. Building placement preview and collision check; station placement for workbench, smelter and oven models.
4. Animals with AI and care.
5. Multiple travelable islands with airship travel and discovery.
6. NPCs, quests and trading.

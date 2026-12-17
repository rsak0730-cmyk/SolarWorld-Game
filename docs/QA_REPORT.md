# QA Report

Date: 2026-12-17
Environment: Linux x86_64 cloud VM, no display, no GPU, no audio device, no Android device.

## Test runs

| Check | Command | Result |
|---|---|---|
| Model forge | `godot --headless --path . -s res://tools/build_models.gd` | Exit 0, 22 GLB files written, 0 failed; second run byte-identical |
| GLB check | Python: magic, glTF version 2, length, triangle count | 22/22 valid, 10,686 triangles, 329 nodes, 428 KB total |
| Audio forge | `python3 tools/build_audio.py` | Exit 0, 4 WAV files, 46 KB total; second run byte-identical |
| WAV check | Python `wave`: channels, width, rate, frames | 4/4 valid: 1 channel, 16-bit, 22,050 Hz, 0.09 to 0.50 s |
| Project import | `godot --headless --path . --import` | Exit 0, no script errors |
| Headless test suite | `godot --headless --path . -s res://tests/run_tests.gd` | **195 passed, 0 failed** |
| Main scene smoke test | `godot --headless --path . --quit-after 180` | Exit 0, no script errors |
| Flow check (temporary scene) | Instantiate `main.tscn`, drive menu, start, travel, dialogue, pause, settings, save, continue | Exit 0; see below |
| Android debug export | `godot --headless --path . --export-debug "Android" build/SolarWorld.apk` | Exit 0 after the new features; 28,029,562 bytes (26.7 MiB) |
| APK signature / manifest | `apksigner verify --verbose`, `aapt2 dump badging`, `unzip -l` | v2 and v3 signatures verify; `com.rsak0730.solarworld` 0.1.0, arm64-v8a; 22 GLB and 4 WAV inside |

## What the test suite covers

- Inventory: add, count, remove all-or-nothing, unknown items, capacity cap, round trip.
- Crafting: cost consumption, failure cases, station lock.
- Farming: no growth without water, growth with water and time, ripening, single harvest, rain water.
- Energy: solar at day, battery cap, stored power serving night demand, wind at night, no battery means no storage.
- Machine: needs power, half cycle vs full cycle, input consumption, buffer limits, full output buffer.
- Building: needs item, consumes item, updates energy network and farm list.
- Save/load: inventory, time, energy, crop growth, machine, unlocks, exploration, player position, current island, visited island, animals, animal state, NPCs and quest state; format version 3.
- Backup and migration: corrupt main file falls back to `.bak`; missing file returns empty; v1 and v2 saves upgrade to v3.
- Integration: place farm, plant, tick, ripen, harvest, mill power at night vs day, eating.
- Models: all 22 GLB models load and instantiate, mesh parts present, wind turbine and mill have a `Rotor`, solar panel parts, missing model returns `null`.
- Building view: one model per placed building, crop overlays (none, sprouts, ripe, cleared), rotor node, home buildings hidden on other islands and shown again at home, removal.
- World data: 4 islands, unique seeds, name/colours/sky/weights, weighted pick, unknown island rejected.
- Travel: starts home with amber undiscovered, travel updates island and discovery, player returns to spawn, same-island and unknown-island travel rejected, all 4 reachable, progress 1.0.
- Island biomes: for all 4 islands, terrain and collision exist, more than 20 resource nodes and every node has a GLB model, water plane matches the water flag, spawn point above ground; near-water check on home shore vs centre; no fishing check on dry island.
- Animals: sunfowl and skydeer data, wrong food rejected, feeding raises hunger, product needs hunger and time, collect once, wandering stays in radius, hunger in range, round trip, 20 animals on new game (5 per island), Game-level no-food / feed / collect and bad index.
- NPCs: 4 villagers, one per island, dialogue open/close, accept once, needs items, turn-in consumes and rewards, cannot repeat, dialogue text changes, trade swaps items, failed trade changes nothing, bad indices rejected.
- Fishing: good roll catches, cooldown blocks, high roll nothing, middle roll miss, new foods (egg, milk) restore hunger.
- Life view: home has 5 animals and 1 NPC body, meta indices point to Mira and a home animal, animal body shows GLB meshes; after travel to amber the view shows amber bodies with Odo and amber animals.
- Settings: save to disk, load, volume and sensitivity round trip, video flags round trip, clamping, `apply()` runs headless.
- Audio assets: all 4 WAV files load as `AudioStream`, click effect has a short length.

## Flow check output (headless, temporary scene, removed after the run)

- Title opens paused: `mode=title visible=true paused=true`.
- New Game: playing, unpaused, `life=6` (5 animals + 1 NPC on home), home has water.
- Travel via HUD to amber: `island=amber life=6 water=false player_world=true npc=true animals=5`.
- Dialogue with Odo and accept quest: `quest_state=active panel=true`.
- Travel to mistfall: `island=mistfall water=true life=6`.
- Pause > Main Menu: `mode=title paused=true playing=false`.
- New Game again after visiting other islands: `island=home life=6 playing=true`.
- Earlier flow run also covered settings open/back (pause -> settings -> pause), save to disk, Continue enabled and resuming play.

## Remote check (downloaded `main` after the push)

- 22 GLB and 4 WAV files present; SHA-256 hashes match the local generated files.
- `--import` exit 0; test suite **195 passed, 0 failed**; main scene smoke exit 0 with 0 error lines.
- GitHub Actions run for commit `d869ffa` concluded success.

## What was NOT verified

- Anything on a screen: main menu layout, HUD layout, island looks, animal and
  NPC models, dialogue panel, day/night colours. Only headless runs were done.
- Sound output: the WAV files import and load, and the play calls run without
  errors, but nothing was heard (no audio device).
- Installation and launch on a real Android device or emulator. The debug APK
  was rebuilt with the new features and checked statically (signature, manifest,
  bundled assets), but it was not installed or run; touch feel and frame rate
  are unknown.
- Long sessions, memory use, battery use, accessibility.

## Android export

A debug APK was exported with the new features and checked statically (signature,
manifest, 22 GLB models and 4 WAV effects inside). See [ANDROID_BUILD.md](ANDROID_BUILD.md).
It has not been installed or launched on a device.

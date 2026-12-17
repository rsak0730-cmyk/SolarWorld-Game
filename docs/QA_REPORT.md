# QA Report

Date: 2026-12-17
Environment: Linux x86_64 cloud VM, no display, no Android device.

## Test runs

| Check | Command | Result |
|---|---|---|
| Project import | `godot --headless --path . --import` | Pass, 16 GLB models imported, no script errors |
| Model forge | `godot --headless --path . -s res://tools/build_models.gd` | Exit 0, 16 GLB files written, 0 failed |
| GLB check | Python: magic, glTF version 2, length, triangle count | 16/16 valid, 7,190 triangles, 257 KB total |
| Headless test suite | `godot --headless --path . -s res://tests/run_tests.gd` | **94 passed, 0 failed** |
| Main scene smoke test | `godot --headless --path . --quit-after 120` | Exit 0, no script errors |
| Android debug export | `godot --headless --path . --export-debug "Android" build/SolarWorld.apk` | Exit 0, APK created |
| APK signature | `apksigner verify --print-certs build/SolarWorld.apk` | Debug key verified |
| APK manifest | `aapt2 dump badging build/SolarWorld.apk` | Package `com.rsak0730.solarworld`, arm64-v8a |

## What the test suite covers

- Inventory: add, count, remove all-or-nothing, unknown items, capacity cap, round trip.
- Crafting: cost consumption, failure cases, station lock.
- Farming: no growth without water, growth with water and time, ripening, single harvest, rain water.
- Energy: solar at day, battery cap, stored power serving night demand, wind at night, no battery means no storage.
- Machine: needs power, half cycle vs full cycle, input consumption, stops when input runs out, buffer limits, full output buffer stops production without eating inputs.
- Building: needs item, consumes item, updates energy network and farm list.
- Save/load: full round trip of inventory, time, energy, crop growth, machine state, unlocks, exploration, player position.
- Backup: corrupt main file recovers from `.bak`; missing file returns empty; v1 migration to v2.
- Integration: place farm, plant seed, tick through `Game.tick`, ripen, harvest to inventory, mill idle at night without power, mill makes flour with solar + battery, eating restores hunger.
- Models: all 16 GLB models load and instantiate, models contain 195 mesh nodes in total, wind turbine has a 3-blade `Rotor`, mill has a `Rotor`, solar panel has frame/cells/pole, missing model returns `null`.
- Building view: one model per placed building, planted plot shows sprouts, ripe plot shows ripe wheat, wind turbine rotor node exists, harvest clears the crop, removed buildings remove their models.

## What was NOT verified

- Installation and launch on a real Android device or emulator. The APK was
  exported and checked, but not run on a device.
- Rendering, frame rate, memory, touch feel, or visuals on a screen. The main
  scene was only run headless. This includes the 3D models: they load and are
  placed correctly in tests, but their look was never viewed on a display.
- Audio, asset pipeline, long-session tests, accessibility tests.

## Android export

Verified. See [ANDROID_BUILD.md](ANDROID_BUILD.md).

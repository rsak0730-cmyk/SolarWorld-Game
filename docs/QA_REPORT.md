# QA Report

Date: 2026-12-17
Environment: Linux x86_64 cloud VM, no display, no Android device.

## Test runs

| Check | Command | Result |
|---|---|---|
| Project import | `godot --headless --path . --import` | Pass, no script errors |
| Headless test suite | `godot --headless --path . -s res://tests/run_tests.gd` | **78 passed, 0 failed** |
| Main scene smoke test | `godot --headless --path . --quit-after 120` | Exit 0, no script errors |
| Android debug export | `godot --headless --path . --export-debug "Android" build/SolarWorld.apk` | Exit 0, APK created (27.6 MB) |
| APK signature | `apksigner verify --print-certs build/SolarWorld.apk` | Verifies, v2 and v3 debug signature |
| APK manifest | `aapt2 dump badging build/SolarWorld.apk` | Package `com.rsak0730.solarworld`, arm64-v8a, version 0.1.0 |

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

## What was NOT verified

- Installation and launch on a real Android device or emulator. The APK was exported and checked, but not run on a device.
- Rendering, frame rate, memory, touch feel, or visuals on a screen. The main scene was only run headless.
- Audio, asset pipeline, long-session tests, accessibility tests.

## Android export

Verified. See [ANDROID_BUILD.md](ANDROID_BUILD.md).

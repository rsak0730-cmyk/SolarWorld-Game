# Android Build Notes

## Verified locally on 2026-12-17

Environment: Linux x86_64 cloud VM, headless.

Tools used: Godot 4.8 stable Linux editor, Godot 4.8 export templates,
Temurin JDK 17, Android SDK platform-tools, platforms;android-36, build-tools;36.1.0.

Steps:

1. Install export templates into `~/.local/share/godot/export_templates/4.8.stable/`.
2. Create a debug keystore with `keytool` (alias `androiddebugkey`, pass `android`).
3. Set Godot editor settings: `export/android/debug_keystore`,
   `export/android/debug_keystore_user`, `export/android/debug_keystore_pass`,
   `export/android/java_sdk_path`, `export/android/android_sdk_path`.
4. Run `godot --headless --path . --export-debug "Android" build/SolarWorld.apk`.

Result: exit code 0. `SolarWorld.apk` (27.6 MB) was aligned, signed with the
debug key, and verified with `apksigner` (v2/v3 signatures) and `aapt2`
(package `com.rsak0730.solarworld`, arm64-v8a, version 0.1.0).

Checksum of the local artifact:
`c5333fcabe1ba96b9dcd016924bcfff2e1fa5673c18abeacf9ba4655433861ad`

The APK is not committed to git (see `.gitignore`).

Not verified: installation and launch on a real device or emulator. No device
was available in this environment.

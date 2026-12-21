# NOVA BRAWL • Sky Rush

Phase 1 offline lobby for Godot 4.7.2 stable. Open project.godot and press F5. Drag Pip to turn the model. Tap the mode panel to change the lobby selection. Select three distinct modes to unlock the local quest reward. The season panel gives one welcome reward. Spend local coins on a third avatar in the shop. Online services and battles are unavailable.

## Project
- main.gd handles the camera, display safe area, lobby pages, audio and user://nova.cfg.
- model.gd builds cross-section meshes grouped into rigid skeletal attachments and animates the pose. The arena mixes a painted skyline with 3D towers, lighting and a platform.
- tile.gd draws the controls. art.py generates the icons, backdrop and WAVs with Python, Pillow and NumPy. Imported source assets are included.
- Luckiest Guy and Lilita One are licensed fonts. See LICENSE-font.txt and OFL.txt. Godot is MIT licensed. See https://godotengine.org/license/ and https://godotengine.org/license/#thirdparty for engine notices.

## Checks
Run from a Linux shell in the project directory with Godot on PATH. Tests change the local profile, so isolate the test data.

```sh
godot --headless --import
export XDG_DATA_HOME=$(mktemp -d)
godot --headless -s checks.gd
godot --headless -s checks.gd -- reload
godot --headless -s input_test.gd
```

With an OpenGL display, run `godot -- test` to write test screenshots under /tmp.

## Android build
Install Godot 4.7.2 Android release templates and configure Java 21 and Android SDK paths. Set GODOT_ANDROID_KEYSTORE_RELEASE_PATH, GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD and GODOT_ANDROID_KEYSTORE_RELEASE_USER (nova). Run `godot --headless --export-release Android ../Nova.apk`. Keep the same application ID and signing key and increase versionCode for updates. Clearing data or uninstalling can erase the profile.

The GitHub Actions workflow builds on manual dispatch and creates a release on a version tag beginning with v. Set NOVA_KEYSTORE_BASE64 to the base64 encoded keystore and NOVA_PASSWORD to its password as repository secrets. Keep both private. Use manual builds for Android device QA before tagging. The workflow has not been run on GitHub.

## Release checks still needed
Install on Android using adb install -r Nova.apk, test physical cutouts and gesture navigation, verify the keyboard, sound and vibration, profile CPU/GPU and memory on Snapdragon 6s Gen 3, and confirm an in-place update retains save data. No multiplayer or matchmaking is included.

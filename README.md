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
Install Godot 4.7.2 Android release templates and configure Java 21 and Android SDK paths. Set GODOT_ANDROID_KEYSTORE_RELEASE_PATH, GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD and GODOT_ANDROID_KEYSTORE_RELEASE_USER (nova). Run `godot --headless --export-release Android ../NOVA-BRAWL.apk`. Keep the same application ID and signing key and increase versionCode for updates. Clearing data or uninstalling can erase the profile.

The GitHub Actions workflow builds on manual dispatch and creates an unpublished draft on a future version tag beginning with v (v0.1.0 uses the original binary). Set NOVA_KEYSTORE_BASE64 to the base64 encoded keystore and NOVA_PASSWORD to its password as repository secrets. Keep both private. Use manual builds for Android device QA before tagging. Signing requires repository secrets. Never publish until physical device testing is confirmed.

## Release checks still needed
Install on Android using adb install -r Nova.apk, test physical cutouts and gesture navigation, verify the keyboard, sound and vibration, profile CPU/GPU and memory on Snapdragon 6s Gen 3, and confirm an in-place update retains save data. No multiplayer or matchmaking is included.

## Phase 1 release continuity

The v0.1.0 binary comes from original commit 417e16c. Its SHA-256 is `a61ec10d6fddfbd14a9e2bdca3b4af22ad9fff45967b74a02ce9a6e9248b26b5`. Keep the asset name `NOVA-BRAWL.apk`. Mark the approved stable release as latest when publishing. The anonymous download verification workflow runs on publication.

Keep `games.novabrawl.lobby`, the existing certificate, and the user://nova.cfg lobby/v1 schema. Increment versionCode over the previous release. Migrate existing saves before changing fields. Test an in-place upgrade without uninstalling and compare profile, progression, mode, balances and settings before approval.

## 0.1.1 candidate

Start with [NOVA ID operations](service/README.md). The lobby now requires email verification. No guest mode is available. Run ANDROID_HOME set to your Android SDK and execute `bash native/prepare.sh` before the Android export to package the Android Keystore bridge. This step modifies the local Godot Android template and saves the original in base.apk. Use an isolated build environment. Run gate_test.gd in a separate empty XDG_DATA_HOME. Releases require explicit approval.

## 0.1.2 lobby and economy

New per-ID device profiles start at zero Coins and Gems. Opening a v0.1.1 profile retains both existing balances and claim flags and removes only the retired currency field. Selecting a mode unlocks the 150-Coin season claim. The three-mode quest still pays 100 Coins. Progress remains local to each profile.

Drag the character on Home or the preview to spin it. Settings includes a Music switch and volume control. Run `godot --headless -s music_test.gd` with a clean XDG_DATA_HOME to check two full loops. The Android template preparation script now packages both the original vault and the audio focus bridge.

Before approving the draft, install over 0.1.1 without clearing data. Check sign-in, saved balances, music after reboot, interruption by another audio app, and two-direction drags while idle animations run on the target phone.

## 0.1.3 • Brawler collection

Open Brawlers to browse the roster. Preview rotates the character and plays animations. Try opens a practice area with auto-aim, a movement pad, Attack, Super and Reset. Practice has no progression rewards. Customization is unavailable.

Per-account saves retain Coins, Gems, settings and the prior selection. Each profile stores a roster keyed by brawler name. Level zero denotes a locked character. A new profile starts with PIP alone at level 1. Stats, costs and tuning are in roster.gd. No new Gem grants are included.

[Collection](docs/phase14/Collection.png) · [Locked characters](docs/phase14/Unlock.png) · [Details](docs/phase14/SHADOW.png) · [Practice](docs/phase14/Practice.png) · [Automated results](docs/phase14/automated.txt)

Run the isolated Godot suite on Linux with `XDG_DATA_HOME=$(mktemp -d) godot --headless -s native/tools/verify.gd`. The test uses four swipes per direction, each 460 layout pixels. It sends touch and drag events through the root viewport and sums signed angles from the character pivot basis between events. The five HP values in each result are four dummies and an ally. The local fixtures are excluded from Android exports. The screenshots are Godot desktop renders. Physical Android rotation, in-place upgrade and Redmi performance require on-device testing.

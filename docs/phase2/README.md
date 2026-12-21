# NOVA BRAWL 0.2.0 • Android test candidate

Public stable remains 0.1.3. The candidate needs physical Android testing and separate publication approval. No live matchmaking, rewards or account writes from combat. All opponents and teammates are local bots.

## Captures

Godot desktop at 1280 × 720, compatibility renderer, low graphics. The overview captures use a pulled-back debug camera. Action shots use the normal follow camera, with automated input during capture. Open any image for full resolution.

| Mode | Overview | Teams | Action |
| --- | --- | --- | --- |
| **Gem Battle**<br>Crystal Mine | ![Crystal Mine](map0.png) | ![Intro](intro0.png) | ![Fight](fight0.png) |
| **Solo Survival**<br>Toxic Desert | ![Toxic Desert](map1.png) | ![Intro](intro1.png) | ![Fight](fight1.png) |
| **Duo Survival**<br>Jungle Ruins | ![Jungle Ruins](map2.png) | ![Intro](intro2.png) | ![Fight](fight2.png) |
| **Battle Ball**<br>Nova Stadium | ![Nova Stadium](map3.png) | ![Intro](intro3.png) | ![Fight](fight3.png) |
| **Vault Raid**<br>Iron Vault | ![Iron Vault](map4.png) | ![Intro](intro4.png) | ![Fight](fight4.png) |
| **Knockout**<br>Frozen Fortress | ![Frozen Fortress](map5.png) | ![Intro](intro5.png) | ![Fight](fight5.png) |
| **Control Zone**<br>Neon District | ![Neon District](map6.png) | ![Intro](intro6.png) | ![Fight](fight6.png) |
| **Bounty Hunt**<br>Outlaw Town | ![Outlaw Town](map7.png) | ![Intro](intro7.png) | ![Fight](fight7.png) |

| Settings → Controls → Edit Controls | Tune a selected control |
| --- | --- |
| ![Edit](editor.png) | ![Tune](tune.png) |

## Playing

Choose a lobby mode and press PLAY. Use the blue stick to move. Tap the red control to auto-aim or drag to aim and release to fire. Drag over CANCEL or into the top strip to cancel. Charge the yellow control with hits. With the ball, aim the red control toward a teammate or goal. Use the pause button to confirm leaving a match.

Settings → Controls changes bot skill and 3D resolution. Edit Controls lets you move each button, select it for tuning and test a temporary layout. Save commits to the current local NOVA ID profile. Cancel discards edits. Match boosts, gems, scores and statistics disappear at exit.

## Engineering and validation

- `battle/match.gd` handles a fixed 30 Hz simulation, combat, AI decisions, objectives, scoring and respawns. The test driver enables automatic input for slot zero. Interactive games leave this disabled.
- `battle/maps.gd` supplies collision and A* navigation. Breaking a crate updates the grid. `battle/field.gd` batches static geometry with MultiMesh and reuses the existing skeletons and meshes. Dynamic boxes and characters have separate transforms.
- `battle/view.gd` handles camera, screens, HUD, sound channels and pooled effects. `battle/controls.gd` routes touch indices in safe-area coordinates. `battle/audio.py` generates the new audio.
- [Recorded automated checks](tests.txt) include all eight screen flows, touch routing, rule fixtures, 40 full simulations at varying power and difficulty, and prior regression checks. Scores use zero-based team indices. The headless timings measure elapsed execution of accelerated simulations including UI updates, excluding GPU rendering.
- Automated UI checks emit button signals and inject Godot touch events. They cannot establish device gesture reliability, thermal stability or real-world balance. Some automated Solo games finish in under 15 seconds. Review match pace, crossfire readability, HUD placement and bot navigation on the target phone.
- NOVA ID tests use isolated fixtures. Live email, Android Keystore and production accounts are outside the automated test suite.

Run from the repository root with Godot 4.7.2 and isolated data.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --import
for test in rules matrix battle_test; do
  godot --headless -s "native/tools/$test.gd"
done
```

## Device acceptance

Install over 0.1.3 without clearing data. Check signing compatibility, login restoration, saved progression and balances. Play each mode through results, replay and exit. Test concurrent controls, Super aiming, cancellation, background interruption, rotation in the lobby, menu music and layout persistence after restart and account changes. Check 30 and 60 FPS settings under sustained load, battery and temperature on a Redmi 15 5G. Keep the candidate in draft until the owner approves.

## Rendering sample

The 30-frame Solo Survival sample on CPU-only Mesa llvmpipe at 1280 × 720 Low measured 176.858 ms median and 412.545 ms p95 with 215 draw calls and 108,109 primitives in the sampled frame. V-sync was unavailable. This desktop software renderer missed both frame budgets. No phone GPU or thermal results are available. The sample advances simulation at a fixed 1/30 second per rendered frame. It also exits directly during a match to exercise audio shutdown.

The eight automated flow cycles returned to 130 nodes with zero orphan nodes after each exit. Godot static allocations ranged from 48.63 to 49.43 MB. This short check excludes driver memory and cannot rule out a long-session leak.

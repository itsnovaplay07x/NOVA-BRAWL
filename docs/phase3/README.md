# NOVA BRAWL 0.3.0 • Shop and wallet


[Economy correction checks](correction-tests.txt) • Daily Drop grants 25 Coins only. The isolated QA wallet has a one-time opening entry and separate history.
Android testing candidate, versionCode 6. Public stable remains 0.2.0. Desktop captures at 1280 × 720 use isolated local D1 fixtures. The large balances in box and history captures are disposable test data. No real or merchant sandbox payments were attempted.

## Shop

| Special offers | Daily deals |
| --- | --- |
| ![Special offers](shop0.png) | ![Daily deals](shop1.png) |
| **Skin collection** | **Fixed boxes** |
| ![Skins](shop2.png) | ![Boxes](shop3.png) |
| **Gem to Coin exchanges** | **Disabled Gem products** |
| ![Resources](shop4.png) | ![Unavailable payments](resources.png) |

## Style Studio

| Skin | 3D preview |
| --- | --- |
| Golden PIP • 29 Gems | ![Golden PIP](style0.png) |
| Inferno TITAN • 79 Gems | ![Inferno TITAN](style1.png) |
| Cyber VOLT • 79 Gems | ![Cyber VOLT](style2.png) |
| Galaxy SHADOW • 199 Gems | ![Galaxy SHADOW](style3.png) |
| Angel MEDIX • 149 Gems | ![Angel MEDIX](style4.png) |

## Fixed box openings

Each purchase credits the posted contents once in the same server transaction as the debit. The animation is cosmetic. Randomized drops are absent.

| Confirmation | History |
| --- | --- |
| ![Confirm](confirm.png) | ![History](ledger.png) |
| **Nova • 19 Gems • 300 Coins** | **Ultra • 49 Gems • 950 Coins** |
| ![Nova](open0.png) | ![Ultra](open1.png) |
| **Legend • 99 Gems • 2,100 Coins** | |
| ![Legend](open2.png) | |

## Test coverage and release gates

[Automated evidence](tests.txt) and [recovery and merchant instructions](../../service/RECOVERY.md).

Local D1 tests use the actual Worker module and isolated test sessions. Test provider responses are fixtures. The production Worker deploys only worker.mjs and economy.mjs. Run Node tests from service using npm ci, node check.mjs and GALLERY=/workspace/phase3/fixture node wallet_test.mjs after creating /workspace/phase3. The two shop test scripts read these temporary snapshots. Run Godot tests with isolated XDG_DATA_HOME. Do not use a real player save.

Before publication test installation over 0.2.0 on a physical phone, check legacy review, account changes, re-login and second-device wallet sync. Test purchases only with approved test accounts. Check interruption and retry, repeated taps, UTC rollover, skin rotation, equipped models, all battles and music. Live money, randomized purchases, full cloud saves and online multiplayer remain outside this build.

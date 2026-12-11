# Skyline Blitz

## Project Tagline

Ship code. Dodge bugs. Fuel the jet. A pixel-art arcade shooter for one or two players, built with Godot 4, JetBrains Rider, and Junie.

## Inspiration

We wanted to turn the shared language of competitive gaming and software development into something you can play immediately. Arcade run-and-gun games supplied the pace; developer life supplied the enemies, equipment, and jokes. Cloud9's skyward energy became a battlefield of sunset streets, elevated skyways, and a red-alert server core.

Skyline Blitz takes inspiration from the arcade rhythm of Metal Slug while using original characters and visual designs. Programming jokes are playable mechanics: dependencies take time to load, garbage collection clears danger, and a Git revert can save your teammate.

## What it does

- **1P SOLO or local 2P CO-OP:** Choose Cloud Striker, Hyper Runner, or Iron Coder. Two players share a keyboard and camera, with separate HUDs, equipment, and a teammate revival system.
- **Three Acts + Endless:** Fight through Sunset Street, Night Skyway, and Red Alert Core. After the final boss, a mission summary leads into another mission with tougher enemies and higher score multipliers, carrying health, bombs, weapons, and ammunition forward. Endless is the continuing mission loop, rather than a separate menu mode.
- **Three original bosses:** Deploy Server Tank uses telegraphed mortars and charges; Cloud Carrier combines aerial sweeps with parachuting enemies; Legacy Mainframe Mech has destructible weapon parts and an **OVERHEAT PHASE 2**, with alternating high/low laser warnings that demand ducking or jumping. Boss armor, recoil, exhaust, and destruction effects give each machine its own weight.
- **Engineer-themed weapons and Cloud9-flavored arcade energy:** FOR LOOP rapid fire, NEST split shots, WHILE(TRUE) beams, and the C++ Rail Cannon turn code into firepower. C++ shots add a `MEMORY LEAK!` gag.
- **Py-Slug:** The Python pickup puts you inside a snake-themed tank with its own health, gun, and bomb-powered cannon.
- **Java Loading Dependencies:** A brief `LOADING DEPENDENCIES...` sequence grants JVM armor and shields, followed by a `SYSTEM.GC()` wave that clears enemy bullets.
- **GIT REVERT:** Restore up to two health points, clear nearby hostile projectiles, trigger a rewind flash, and revive a downed co-op teammate.
- **VIBE CODING!:** Charge and activate an AI-drone overdrive. This is an in-game combat ability; the development workflow separately uses Junie.
- **Burnout Zombie:** Toxic overtime or a last-stand transformation replaces normal movement and combat with a zombie state and a coffee-and-bug beam. A PTO pickup provides a cure.
- **FTJ — FUEL THE JET!:** Clearing regular combat zones produces the arcade prompt to push forward. Rescue overworked engineer POWs, destroy server towers, build hit combos, and chase esports-style ranks on a local leaderboard.
- **Browser-ready presentation:** Pixel art at a 640 × 360 base resolution, optional CRT filtering, heavy-metal music, arcade announcer calls, pause controls, and separate music/effects volume sliders.

## How we built it

The game uses **Godot 4**, developed and exported with **Godot 4.7.2**, GDScript, scene-based gameplay, and the Compatibility renderer. The Web release uses WebGL 2 and a **single-threaded** export. The first browser interaction unlocks audio.

**JetBrains Rider + Junie** supported the iterative implementation workflow. The retained `.junie/plans/skyline-blitz-core-upgrades.md` records the requirements, agreed controls, acceptance criteria, and checked delivery steps for three upgrades: presentation and game feel, the three boss encounters, and local co-op with C++/Git Revert equipment. The repository preserves shareable `.idea/` settings and the `.junie/` plan so reviewers can inspect the workflow artifacts.

Gameplay is split across player, weapon, power-up, enemy, boss, and UI scripts. Shared game state handles scoring, mission carry-over, and scene routing. Art-generation scripts bake pixel assets; shader effects add palette changes, hit flashes, and CRT presentation.

We paired these changes with scene-based automated regression suites. `./tools/run_tests.sh` runs Phases 1–11 headlessly, including movement, pickups, weapons, scoring, persistence, mission progression, co-op, and boss behavior. Browser verification uses `tools/web/smoke_test.mjs`, Chrome, and a local HTTP server to capture the menu, character selection, gameplay, and pause state, and inspect audio-context state before and after interaction.

## Challenges we ran into

Local co-op touches much more than a second character: input routing, camera tracking, separate HUD state, downed-player recovery, and equipment carry-over all need to agree. We made these interactions explicit in the implementation and regression tests.

Boss spectacle also has to communicate danger. We combined attack warnings and readable lanes with segmented armor motion, recoil, smoke, and the mech's overheat transition. Tests check behavior and positioning; visual review is still needed to judge readability and feel.

Web delivery introduces a separate runtime constraint: audio must start after browser interaction. We exported without thread support and checked the actual browser build instead of relying solely on headless engine tests.

## Accomplishments

We brought a complete arcade loop together: menu, agent selection, solo/co-op combat, three Acts, three bosses, continuing missions, result screens, ranks, and local score persistence. The developer jokes are integrated into combat and recovery rather than confined to flavor text.

The release validation results are recorded below after the final local run. Automated checks establish specific behaviors; they do not replace human playtesting or demonstrate every browser and hosting configuration.

Final local validation on December 11, 2026:

| Phase | Passed checks | Failures |
|---|---:|---:|
| 1 | 107 | 0 |
| 2 | 65 | 0 |
| 3 | 56 | 0 |
| 4 | 106 | 0 |
| 5 | 122 | 0 |
| 6 | 75 | 0 |
| 7 | 61 | 0 |
| 8 | 125 | 0 |
| 9 | 68 | 0 |
| 10 | 62 | 0 |
| 11 | 39 | 0 |
| **Total** | **886** | **0** |

The full runner exited successfully. Some suites report ObjectDB instances still allocated at shutdown; no script errors or failed checks appeared in the final run. This remains a cleanup warning rather than a claim of warning-free execution.

The Godot 4.7.2 Web release exported successfully. The Chrome smoke test exited successfully, and its console identified a single-threaded WebGL 2 build. Visual inspection confirmed the menu, character selection, level entry, and pause screen. The recorded audio context changed from `suspended` before interaction to `running` afterward, with no captured console errors or exceptions. This smoke pass does not establish full browser co-op or end-to-end boss coverage.

The itch.io archive is `dist/skyline-blitz-web.zip`: **20,723,972 bytes (19.76 MiB)**, containing nine files with `index.html` at the ZIP root. ZIP CRC validation passed. itch.io hosting and YouTube publication have not been performed.

## What we learned

AI-assisted development works best when the requested behavior is concrete and the result can be checked. The Junie plan links upgrades to acceptance criteria and tests, making large changes easier to assess. Automated regression checks protect existing mechanics, while browser play and captured frames expose presentation and integration issues that headless tests cannot judge.

We also learned to keep the technical joke connected to a useful action: garbage collection clears bullets, a revert restores a teammate, and burnout changes how the player fights. That relationship makes the theme understandable through play.

## What's next

We want to tune difficulty and weapon balance through more human co-op sessions, improve control accessibility, and expand browser coverage. Controller support and additional encounters are possible future work. The current release focuses on keyboard-based solo and local co-op play.

## Bonus Category: Best AI-Powered Workflow Story

Skyline Blitz used **JetBrains Rider + Junie** to turn concrete gameplay requirements into incremental, testable upgrades. The retained Junie plan divides the work into presentation and feel, three boss encounters, and local co-op with new equipment. Each stage specifies acceptance criteria and requires old and new tests to pass before proceeding. The implementation is checked by a headless Godot regression runner, followed by a single-threaded Web export and Chrome smoke test that captures real gameplay states and checks audio unlock. The `.idea/` configuration and `.junie/` plan are preserved as inspectable workflow evidence. Junie supported implementation; automated checks and human review remained responsible for deciding whether the game behaved as intended.

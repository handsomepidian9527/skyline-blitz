# Skyline Blitz (v1.2) — Demo Video Script

Total runtime: **2:30 maximum (150 seconds)**. Gameplay occupies **0:00–1:30 (90s)**; JetBrains Rider, Junie, and real verification occupy **1:30–2:30 (60s)**.

## Shot List

| Time | What to Record / Cut | Short English Narration / Caption |
|---|---|---|
| 0:00–0:08 | New v1.2 Main Menu (vertical list, flame cursor, TOP 3), hover & click **2P CO-OP**, Agent Select showing Cloud Striker, Hyper Runner, Iron Coder gear & `CHARGE` rates. | "Skyline Blitz. Ship code. Dodge bugs. Fuel the jet." |
| 0:08–0:20 | 2P CO-OP parachute drop, symmetrical 1P/2P HUDs, simultaneous movement, shooting, and BREAK bomb (`docs/demo_clips/v12_web_coop_combat.webm`). | "Local co-op on one keyboard—separate HUDs, weapons, and shared chaos." |
| 0:20–0:35 | Quick weapon cuts: FOR LOOP, NEST split shot, WHILE beam, C++ Rail Cannon multi-target blue-white electric arc & `MEMORY LEAK!`. | "FOR, NEST, WHILE, and C++—every language packs a punch." |
| 0:35–0:50 | Py-Slug tank driving & main cannon, Java `LOADING DEPENDENCIES...` + `SYSTEM.GC()` bullet clear, Burnout Zombie coffee beam. | "Ride the Py-Slug, collect garbage, and survive burnout." |
| 0:50–1:05 | `GIT REVERT` rewind flash & afterimages reviving downed 2P teammate; `VIBE CODING!` drone overdrive + 10/20/30 combo callouts (`GOOD!`, `EXCELLENT!`). | "Git revert saves your teammate. Chain kills for arcade multipliers." |
| 1:05–1:18 | Deploy Server Tank mortar/charge, Cloud Carrier diagonal sweep & bug drops, quick **ARCADE DEMO** clip (clearly labeled `DEMO` on-screen: `docs/demo_clips/v12_web_arcade_demo.webm`). | "Three Acts, three bosses—plus a 90-second playable Arcade Demo." |
| 1:18–1:30 | Legacy Mainframe Mech destructible parts, **OVERHEAT PHASE 2** red core, `DUCK!`/`JUMP!` laser dodge, slow-motion explosion & `BOSS DOWN` score. | "Break the mainframe. Survive overheat. Endless missions await." |
| 1:30–1:44 | JetBrains Rider open on `scenes/ui/hud.gd`, `scripts/world/arcade_demo.gd`, and `scripts/player/agent_gear.gd`. | "Built in Godot 4.7.2 with JetBrains Rider and Junie." |
| 1:44–1:58 | Show `.junie/plans/skyline-blitz-core-upgrades.md` and real Git milestone commits (`v1.0 → v1.0.1 → v1.1 → v1.2`). | "Staged specs turned into verifiable milestones with full history." |
| 1:58–2:14 | Terminal running `./tools/run_tests.sh` showing **Phases 1–14: 957 passed checks, 0 failures**. | "Fourteen suites check combat, progression, and leaderboard isolation." |
| 2:14–2:24 | Real Chrome WebGL 2 single-threaded build running from extracted `dist/skyline-blitz-web-v1.2.zip` + `smoke_test.mjs` JSON (`bombs 10→9`, `audio running`). | "Single-threaded Web export verified live in Chrome with zero exceptions." |
| 2:24–2:30 | Return to v1.2 Main Menu with CRT toggle flash; end card. | "Skyline Blitz v1.2. Fuel the jet." |

## Available Raw Clips & Captures

- Silent Web 1280×720 clips. Record the co-op drop separately and add audio in the edit. Available footage includes `docs/demo_clips/v12_web_coop_combat.webm` (7.36 s of 2P CO-OP combat, BREAK bomb, CRT toggle), `docs/demo_clips/v12_web_arcade_demo.webm` (labeled `ARCADE DEMO` on-screen).
- Real screenshots: `docs/screenshots/v12_*.png` (12 native 640×360 captures + 5 live Chrome 1280×720 captures).
- Full test & browser verification numbers live in `docs/submission/VERIFICATION_REPORT_v1.2.md`.

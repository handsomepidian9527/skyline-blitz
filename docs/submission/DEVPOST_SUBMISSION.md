# Skyline Blitz (v1.2)

## Project Tagline

Ship code. Dodge bugs. Fuel the jet. A Neo-Geo-inspired pixel-art arcade shooter for one or two players, built with Godot 4, JetBrains Rider, and Junie.

## Inspiration

Skyline Blitz fuses the frantic rhythm of classic run-and-gun arcades with everyday developer humor. Dependencies take time to load, `SYSTEM.GC()` wipes hostile bullets, a `git revert HEAD` rescues a downed teammate, and burnout turns your agent into a coffee-spewing zombie.

## What It Does

- **1P SOLO, Local 2P CO-OP & 90-Second ARCADE DEMO:** Jump straight into 1P or shared-keyboard 2P co-op with symmetrical HUDs, or launch the 90-second playable **ARCADE DEMO** (and 25-second idle attract showcase) from the arcade main menu—completely isolated from the official leaderboard.
- **Three Distinct Agents:** **Cloud Striker** (crimson headband & tactical vest), **Hyper Runner** (blue visor goggles & light armor, 1.5X AI charge), and **Iron Coder** (heavy shoulder pauldrons & cybernetic arm, 6 life & 15 bombs).
- **Three Acts + Endless Loop:** Fight through Sunset Street, Night Skyway, and Red Alert Core, facing **Deploy Server Tank**, **Cloud Carrier**, and the multi-part **Legacy Mainframe Mech** with **OVERHEAT PHASE 2** high/low laser sweeps.
- **Developer Arsenal & Combat Juice:** FOR LOOP rapid fire, NEST split shot, WHILE(TRUE) beam, C++ Rail Cannon (with multi-target electric arcs & `MEMORY LEAK!`), Py-Slug tank, Java JVM armor + `SYSTEM.GC()`, `GIT REVERT` rewind afterimages & revive, `VIBE CODING!` drone overdrive, and 10/20/30-kill combo callouts (`GOOD!`, `EXCELLENT!`, `GODLIKE!`).
- **Browser-Ready Arcade Polish:** Crisp 640×360 pixel art, optional `F2` CRT scanlines, `HOW TO PLAY` / `LEADERBOARD` / `SETTINGS` menus, separate BGM/SFX volume sliders, and single-threaded WebGL 2 export.

## How We Built It

Developed in **Godot 4.7.2** (GDScript, Compatibility renderer, single-threaded Web export) using **JetBrains Rider + Junie**. Every upgrade from v1.0 through v1.2 was validated incrementally with headless scene-based regression suites (`./tools/run_tests.sh`, 14 phases, 957 passing checks, 0 failures) and real Chrome WebGL smoke testing. See `docs/submission/VERIFICATION_REPORT_v1.2.md` for full test tables, ObjectDB diagnostics, and browser verification details.

## Bonus Category: Best AI-Powered Workflow Story

Using **JetBrains Rider + Junie**, we turned concrete specifications into staged, verifiable deliveries (`v1.0 → v1.0.1 → v1.1 → v1.2`), preserving `.idea/` and `.junie/` workflow artifacts. Automated headless suites caught subtle state-isolation regressions early, while real Chrome WebGL verification and screenshot inspection caught HUD overlap, sprite-gear alignment, and web input priority edge cases before packaging `dist/skyline-blitz-web-v1.2.zip`.

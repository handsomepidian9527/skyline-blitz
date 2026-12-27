# Skyline Blitz — Devpost Submission Package (v1.2.1)

> Concise summary version. For the complete field-by-field manual copy-paste guide (with character/word counts, itch.io, YouTube, and checklist), see [`docs/submission/DEVPOST_MANUAL_SUBMISSION_GUIDE.md`](DEVPOST_MANUAL_SUBMISSION_GUIDE.md).

---

## Project Title

**Skyline Blitz**

## Elevator Pitch / Tagline

Ship code. Dodge bugs. Fuel the jet. A Neo-Geo-inspired pixel-art arcade shooter for 1–2 players, built with Godot 4, JetBrains Rider, and Junie.

## Target Track & Bonus Category

- **Primary Track:** Category 3 — Event Minigame (Playable Fan Experience)
- **Bonus Category:** Best AI-Powered Workflow Story

## Built With

`godot`, `gdscript`, `webgl`, `html5`, `jetbrains-rider`, `junie`, `pixel-art`, `node.js`, `python`

## Submission Links

- **GitHub Repository (Public, MIT License):** https://github.com/handsomepidian9527/skyline-blitz
- **Bonus Case Study (`Best AI-Powered Workflow Story`):** https://github.com/handsomepidian9527/skyline-blitz/blob/main/AI_SHOWCASE.md
- **Live Playable Demo (itch.io HTML5 WebGL):** `[TO FILL — upload dist/skyline-blitz-web-v1.2.1.zip (19.88 MiB)]`
- **Demo Video (YouTube Public, ≤ 3 min):** `[TO FILL — upload dist/film/Skyline-Blitz-v1.2.mp4 (v1.2 Gameplay & Workflow Demo, 2:21, 1080p H.264/AAC, English SRT)]`

---

## Inspiration

We wanted to build a booth-ready arcade mini-game that fans can pick up in seconds while making developers laugh out loud. Classic run-and-gun arcades give instant adrenaline; pairing that rhythm with everyday engineering pain points—dependency loading bars, garbage collection wiping hostile bullets, `git revert HEAD` rescuing a downed teammate, and burnout turning your agent into a coffee-spewing zombie—made **Skyline Blitz** feel right at home at a Cloud9 × JetBrains event.

## What It Does

- **1P SOLO, Local 2P CO-OP & 90-Second ARCADE DEMO:** Jump straight into solo play or shared-keyboard 2P co-op with symmetrical HUDs, independent weapons/health/bombs, and zone-clear or `GIT REVERT` revives. Short on time? Launch the 90-second playable **ARCADE DEMO** directly from the menu (it also auto-runs after 25 seconds idle as a booth attract showcase), strictly isolated from the official leaderboard.
- **Three Distinct Agents:** **Cloud Striker** (balanced, crimson headband & tactical vest), **Hyper Runner** (speed +15%, 1.5X AI charge, visor goggles), and **Iron Coder** (6 life, +5 bombs, heavy shoulder pauldrons & cybernetic arm). Each shares consistent `AgentGear` silhouettes across Agent Select and live gameplay.
- **Three Acts + Endless Loop:** Battle across *ACT 1 // SUNSET STREET*, *ACT 2 // NIGHT SKYWAY*, and *ACT 3 // RED ALERT CORE*, facing three original bosses with procedural 2D `BossRig` motion: **Deploy Server Tank** (parabolic mortar shells & charge), **Cloud Carrier** (diagonal strafing & bug drops), and the multi-part **Legacy Mainframe Mech** (destructible missile pod & aux cannon, **OVERHEAT PHASE 2** high/low laser sweeps, and slow-motion explosions). Clearing Mission 1 loops into *MISSION n+1* with carry-over score, tougher enemies, and rising multipliers.
- **Developer-Themed Arsenal & Power-Ups:**
  - **Weapons:** Pistol (`INF`), `FOR` rapid fire, `NEST` split shot, `WHILE` piercing laser, and `C++ RAIL CANNON` (multi-target blue-white electric arcs & `MEMORY LEAK!` callouts).
  - **Skills & Pickups:** `Q` `BREAK!` digital glitch bomb, `E` `VIBE CODING!` AI drone overdrive, `Py-Slug` rideable tank, `Java` *Loading Dependencies...* armor + `SYSTEM.GC()` bullet wipe, `Kotlin` speed/score/drone boost, `GIT REVERT` rewind afterimages + heal + bullet clear + co-op revive, tied POW engineers (`CLOCK OUT!`), Burnout Zombie coffee-beam second chance, and 10/20/30-kill combo milestones (`GOOD!`, `EXCELLENT!`, `GODLIKE!`).
- **Arcade Polish & Browser Readiness:** Crisp 640×360 pixel art, vertical arcade main menu with `HOW TO PLAY` / `LEADERBOARD` / `SETTINGS` modals, optional `F2` CRT scanlines, `K` pause menu with independent BGM/SFX volume sliders, `M` mute hotkey, 5 original heavy-metal BGM tracks, 12 arcade announcer voice lines, and local leaderboard persistence (IndexedDB on Web).

## How We Built It

- **Engine & Export:** **Godot 4.7.2** (GDScript, GL Compatibility renderer, single-threaded WebGL 2 export for itch.io without cross-origin isolation requirements).
- **IDE & AI Coding Workflow:** **JetBrains Rider + Junie**, driven by staged specs preserved under `.junie/plans/skyline-blitz-core-upgrades.md` alongside `.idea/` project configuration.
- **Original Assets & Audio:** 100% original pixel art (including procedurally baked tiles/FX and custom boss sprites integrated via headless Godot scripts), 5 original BGM tracks, and 12 announcer voice lines—no Riot or SNK official assets.
- **Automated Verification Pipeline:** A 14-phase headless Godot regression suite (`./tools/run_tests.sh`, **960 passing checks, 0 failures** on v1.2.1) plus automated Chrome CDP WebGL smoke testing (`tools/web/smoke_test.mjs`) verifying input, bomb decrement, pause/resume, and browser audio unlocking on the actual exported ZIP.

## Challenges We Ran Into

- **Godot 4 Single-Threaded Web Compatibility:** Browser audio policies block playback until user interaction, requiring deferred BGM startup and gesture-driven `AudioContext` unlocking (`suspended` → `running`). We also diagnosed headless `ObjectDB` shutdown warnings via `--verbose` as `AudioDriverDummy` playback queues rather than gameplay node leaks.
- **Local 2P Input & HUD Tightness at 640×360:** Sharing one keyboard cleanly meant dynamically swapping P1's arrow-key fallbacks out during `2P CO-OP` so P1 (`WASD`) and P2 (`Arrows`) never collide, and redesigning the top HUD into symmetrical beveled panels so long weapon names (`C++ RAIL CANNON`), 7-digit scores, `DOWN!` states, and `HIT COMBO` callouts never overlap.
- **Strict Demo & State Isolation:** Ensuring the 90-second playable and 25-second idle attract demos never leak scores into the leaderboard, never leave synthetic inputs pressed, and restart back into `ARCADE DEMO` rather than a soft-locked level when pausing and pressing `R`.
- **Animating High-Detail Static Boss Art:** Splitting generated pixel-art boss sprites into upper/lower `BossRig` layers with overlap seams, recoil kicks, hydraulic breathing, muzzle guide beams, and pulsing overheat cores kept the visuals lively without breaking fair crouch/jump dodge lanes.

## Accomplishments That We're Proud Of

- Built a complete, replayable 1P/2P arcade experience from scratch with **100% original** art, music, voices, and developer humor—packaged as a clean 19.88 MiB single-threaded HTML5 ZIP ready for instant browser play.
- Maintained **960 passing checks with 0 failures** across 14 automated test phases from v1.0 through v1.2.1, catching subtle regressions early.
- Verified live WebGL gameplay end-to-end in Google Chrome (including IndexedDB leaderboard persistence across page reloads and a full 2P clear from Mission 1 into Mission 2 on v1.2, plus fresh smoke testing on v1.2.1).
- Caught and resolved real pre-submission defects during integration acceptance (`Pause + R` demo soft-lock, `SETTINGS` mouse hitbox offset, and Boss HP bar / banner overlap).

## What We Learned

- Treating an AI coding agent (**Junie in Rider**) like a staged teammate—locking down concrete specs, splitting upgrades into discrete milestones, and backing every change with deterministic headless tests—prevents drift and makes iteration fast and fearless.
- Headless tests alone are never enough for Web games: real Chrome CDP smoke tests and visual screenshot inspection caught audio unlock edge cases, HUD overlaps, and mouse-hitbox offsets that automated state assertions missed.

## What's Next for Skyline Blitz

- Online global & booth-event leaderboard backend with player-verified run codes.
- Full gamepad button-glyph UI and customizable keybindings.
- Additional developer-themed acts, hazards, and co-op combo finishers.
- Trimming unused `.import` artifacts from the `dist/` folder during Web export to shave ~3 MB off `index.pck`.

---

## Bonus Category: Best AI-Powered Workflow Story

We built **Skyline Blitz** around a disciplined, verifiable loop inside **JetBrains Rider + Junie**—keeping `.idea/` and `.junie/plans/skyline-blitz-core-upgrades.md` right inside the repository so judges can inspect the workflow directly.

1. **Spec Before Code:** Rather than asking for vague "make the game better" rewrites, we wrote concrete Stage A (visual polish, CRT, intro drop, server towers, combo, audio controls), Stage B (mid-bosses & multi-part mech), and Stage C (local 2P co-op, `C++` railgun, `GIT REVERT`) requirements with explicit contracts, edge cases, and non-functional constraints (Godot 4 single-threaded Web, zero `.idea/`/`.junie/` ignoring).
2. **Test-First Verification Gates:** Every feature became a deterministic check inside `tools/run_tests.sh`—for example, asserting that `GIT REVERT` heals, clears bullets, and revives a downed 2P teammate; that `ARCADE DEMO` keeps the leaderboard byte-identical across 3 consecutive loops; and that `1P`/`2P` HUD rects never intersect under worst-case 7-digit scores.
3. **Iterative Milestones (`v1.0 → v1.0.1 → v1.1 → v1.2 → v1.2.1`):** Each milestone was landed on its own commit/branch and verified with **all 14 headless suites (960 checks, 0 failures)** plus real Google Chrome WebGL smoke tests. When pre-submission integration testing spotted a demo `Pause + R` soft-lock, a `SETTINGS` mouse-row misalignment, and a Boss HP bar overlapping the demo bottom strip, we patched them cleanly on an isolated branch (`fix/v1.2-acceptance`) with new regression assertions covering every fix.

The result is a fast-moving solo hackathon project that didn't sacrifice engineering discipline: verifiable code, reproducible builds, and an authentic record of how JetBrains Rider + Junie turned ambitious arcade ideas into a shippable browser game.

---

## Media & Gallery Checklist (Before Submitting)

- [ ] Upload **video**: `dist/film/Skyline-Blitz-v1.2.mp4` to YouTube (Public, 2:21, with `dist/film/Skyline-Blitz.en.srt` captions)
- [ ] Upload **Web build**: `dist/skyline-blitz-web-v1.2.1.zip` (19.88 MiB) to itch.io (HTML5, `1280 × 720`, Fullscreen enabled)
- [ ] Confirm `main` on GitHub includes v1.2.1 + `AI_SHOWCASE.md` + `DEVPOST_MANUAL_SUBMISSION_GUIDE.md`
- [ ] Attach **Gallery screenshots** (pick 4–6):
  - `docs/screenshots/v12_menu.png` (Main Menu)
  - `docs/screenshots/v12_char_select.png` (3 Agents w/ gear silhouettes & CHARGE rates)
  - `docs/screenshots/v12_hud_coop_stress.png` (2P CO-OP symmetrical HUD)
  - `docs/screenshots/v12_boss_tank.png` (ACT 1 Deploy Server Tank)
  - `docs/screenshots/v12_boss_carrier.png` (ACT 2 Cloud Carrier)
  - `docs/screenshots/v12_boss_mech_overheat.png` (ACT 3 Legacy Mainframe Mech Overheat)
  - **+ 1 fresh screenshot of JetBrains Rider open with Junie / `.junie/plans/` visible** (strongest proof of JetBrains tool usage)

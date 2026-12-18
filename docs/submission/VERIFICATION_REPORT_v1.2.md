# Skyline Blitz v1.2 — Verification & Acceptance Report

Date: 2026-12-18  
Engine: Godot 4.7.2.stable (Compatibility renderer, single-threaded WebGL 2 export)  
Git Branch: `feature/v1.2` (branched from v1.0 release commit `665a0b3`; `main` & `dist/skyline-blitz-web.zip` preserved untouched)

## 1. Automated Headless Regression (`./tools/run_tests.sh`)

All 14 test suites pass with exit code `0` and **0 failures** (**957 ok checks**, up from the v1.0 baseline of 886 ok checks):

| Phase | Scope | Passed Checks | Failures |
|---|---|---:|---:|
| 1 | Core movement, crouch, melee, shooting, damage, Burnout Zombie | 107 | 0 |
| 2 | Weapons, BREAK bomb, Kotlin / Java / Python pickups | 65 | 0 |
| 3 | Enemies, shields, boss phase 1, hitstop & callouts | 56 | 0 |
| 4 | Project settings, BGM, menu, char select, level layout, bot run | 106 | 0 |
| 5 | Scoring, endless mission carry-over, leaderboard persistence, pause | 122 | 0 |
| 6 | Art frames, Py-Slug tank, POWs, Burnout Zombie & PTO, boss lanes | 75 | 0 |
| 7 | Voice interfaces (12), audio unlock, BGM set, pause & UI | 61 | 0 |
| 8 | Stage A: CRT, intro drop, server towers, HIT COMBO, volume, UI | 125 | 0 |
| 9 | Stage B: Deploy Server Tank, Cloud Carrier, Legacy Mainframe Mech | 68 | 0 |
| 10 | Stage C: 2P CO-OP, input isolation, camera, revive, C++, GIT REVERT | 62 | 0 |
| 11 | Boss armor motion rigs (Mech / Tank / Carrier) & COMBO clearance | 39 | 0 |
| 12 | **v1.0.1**: 1P/2P HUD zero-overlap stress, shortened banner, restarts, telemetry | 22 | 0 |
| 13 | **v1.1**: Vertical menu & modals, AgentGear parity, 10/20/30 milestones, PierceArc, rewind ghosts, Mech overheat/hitstop | 26 | 0 |
| 14 | **v1.2**: 90 s ARCADE DEMO timeline, pause freeze, 25 s idle attract, 3-loop leaderboard & state isolation | 23 | 0 |
| **Total** | **Phases 1–14** | **957** | **0** |

### ObjectDB Exit Warning Investigation (`--verbose`)
- Verbose inspection of Phases 1 and 9 confirmed **0 leaked game nodes, timers, or scene resources**.
- The earlier verbose inspection of Phases 1 and 9 identified `AudioStreamPlayback*` / `AudioStreamOggVorbis` / `OggPacketSequence` instances queued inside Godot 4.7's headless `AudioDriverDummy` (which never runs an audio mix callback to drain stopped playbacks before process exit).
- `AudioManager` now explicitly stops voices before reassigning streams and frees loop players in `release_audio_resources()`. Warnings are left enabled (never suppressed).
- Repeated level restart / menu cycling (`test_phase12`) verified flat node counts across 3 cycles and guaranteed restoration of `Engine.time_scale = 1.0` and `get_tree().paused = false`.

## 2. Real Chrome WebGL Smoke & Recording Verification

- Browser: Google Chrome (isolated profiles, configurable CDP ports, 1280×720)
- Build verified: Extracted contents of `dist/skyline-blitz-web-v1.2.zip` served over `http://127.0.0.1:8765`
- Single-thread confirmed: `variant/thread_support=false`, Chrome console logs `Build configuration: Emscripten 4.0.20, single-threaded, no GDExtension support.`
- `tools/web/smoke_test.mjs` verified:
  - Blank-space click unlocks audio without starting a run.
  - Clicking `1P SOLO` enters `CharSelect`, picking agent starts `GameLevel`.
  - Waits for `introActive === false && controlsEnabled === true` (no blind sleep).
  - Pressing `Q` decrements bombs from **10 → 9** (`bombsBefore: 10, bombsAfter: 9`) with visible grenade frame.
  - `K` pauses (`paused: true`) and resumes (`paused: false`).
  - `AudioContext` transitions `suspended` → `running`, **0 page exceptions**.
- The regression rerun completed with exit code 0. ObjectDB shutdown warnings remain. The earlier verbose diagnosis covered two phases only.
- Chrome replayed ordinary keyboard and mouse events against the extracted release, with no gameplay state injection or time skipping. A solo run reached Night Skyway. After game over, the test entry BBB scored 19,705 and remained fourth in the leaderboard after reloading the page. This verifies persistence in the same profile and origin. The native file tests alone cannot establish browser persistence.
- A subsequent two-player run cleared all three Acts and bosses, including Cloud Carrier and the final mech. P1 went down during the final fight and returned at zone clear. Mission 1 ended with 75,075 points and 2/1 health. Mission 2 opened with 75,075 points, 4/3 health, both pistols and 10 bombs each. That matches the two-point heal and starting bomb minimum. Neither player ended with a special weapon, so this run cannot establish special-ammo carry-over.

### Continuous Web replay and recording

The title screen started attract mode without input three times in the same browser session. From demo entry to title return, the runs took 92.775, 92.580 and 92.699 seconds of wall time. Each returned with score 0 and demo mode off. No page exceptions were captured. No timeline seeks or speed changes were used. Phase 14 separately checks that the leaderboard stays byte-identical across exit paths.

The playable run used ordinary browser inputs from menu selection to automatic return. Reviewed footage shows the drop, FOR, NEST, C++, Py-Slug, Java garbage collection, zombie beam, drone overdrive and the overheated mech firing its laser. A WHILE pickup briefly replaced NEST during this take. The game schedules 90 seconds of simulation. Recording length includes transitions and hit pauses.

| Silent WebGL canvas footage | Decoded frames | Last frame timestamp | Largest frame gap |
|---|---:|---:|---:|
| v12_web_arcade_demo.webm | 2,781 | 92.956 s | 313 ms |
| v12_web_coop_combat.webm | 212 | 7.358 s | 253 ms |

Both clips decoded in FFmpeg as VP9 at 1280 × 720. No black intervals of 0.3 s or more or freezes of 1 s or more were detected (blackdetect and freezedetect at -55 dB). Use a separate soundtrack for the final edit. To reproduce, use a dedicated Chrome profile with one tab and remote debugging on port 9333, or set CDP_PORT. Run node tools/web/record_web_clips.mjs http://127.0.0.1:8765/index.html docs/demo_clips.

## 3. Delivery and remaining coverage

- Upload only skyline-blitz-web-v1.2.zip to itch.io. Its nine root files match the HTTP test directory byte for byte. The larger submission pack contains supporting material.
- Two solo attempts reached Act 2 and ended in defeat. Solo completion, a pickup-triggered GIT REVERT revival, special-weapon carry-over and browser leaderboard comparison across demo loops remain unverified in Chrome. Native checks cover the underlying mechanics. A zone-clear revival cannot establish pickup behavior.
- The two clips are raw footage. The final narrated YouTube edit and external publication are pending.

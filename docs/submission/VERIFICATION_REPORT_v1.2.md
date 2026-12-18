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
- All remaining exit warnings (e.g., 16 instances in Phase 1, 65 in Phase 9) are `AudioStreamPlayback*` / `AudioStreamOggVorbis` / `OggPacketSequence` instances queued inside Godot 4.7's headless `AudioDriverDummy` (which never runs an audio mix callback to drain stopped playbacks before process exit).
- `AudioManager` now explicitly stops voices before reassigning streams and frees loop players in `release_audio_resources()`. Warnings are left enabled (never suppressed).
- Repeated level restart / menu cycling (`test_phase12`) verified flat node counts across 3 cycles and guaranteed restoration of `Engine.time_scale = 1.0` and `get_tree().paused = false`.

## 2. Real Chrome WebGL Smoke & Recording Verification

- Browser: Google Chrome (isolated user profile, CDP port 9333, 1280×720)
- Build verified: Extracted contents of `dist/skyline-blitz-web-v1.2.zip` served over `http://127.0.0.1:8765`
- Single-thread confirmed: `variant/thread_support=false`, Chrome console logs `Build configuration: Emscripten 4.0.20, single-threaded, no GDExtension support.`
- `tools/web/smoke_test.mjs` verified:
  - Blank-space click unlocks audio without starting a run.
  - Clicking `1P SOLO` enters `CharSelect`, picking agent starts `GameLevel`.
  - Waits for `introActive === false && controlsEnabled === true` (no blind sleep).
  - Pressing `Q` decrements bombs from **10 → 9** (`bombsBefore: 10, bombsAfter: 9`) with visible grenade frame.
  - `K` pauses (`paused: true`) and resumes (`paused: false`).
  - `AudioContext` transitions `suspended` → `running`, **0 page exceptions**.
- Live WebM clips captured from Chrome WebGL canvas:
  - `docs/demo_clips/v12_web_coop_combat.webm` (3.8 MB): 2P CO-OP simultaneous movement & firing, BREAK bomb, `F2` CRT toggle.
  - `docs/demo_clips/v12_web_arcade_demo.webm`: Playable `ARCADE DEMO` clearly badged on-screen.

## 3. itch.io Web Package

- Archive: `dist/skyline-blitz-web-v1.2.zip` (**20 MB**, 9 files, `index.html` at ZIP root).
- Verified by extracting to an empty directory `.scratch/zip-verify` and serving via HTTP to Chrome.
- v1.0 archive `dist/skyline-blitz-web.zip` preserved untouched.

## 4. Known Warnings & Unverified Items

- **Headless ObjectDB audio warnings**: Remaining exit warnings are Godot headless `AudioDriverDummy` playback objects (documented above, not suppressed).
- **Manual full end-to-end browser playthrough**: Automated Chrome verification covered Main Menu, 1P/2P Char Select, intro drop, simultaneous 2P movement/firing, BREAK bomb, pause/resume, CRT toggle, and ARCADE DEMO launch. Full manual human playthrough of all 3 Acts, all 3 Bosses, GIT REVERT co-op revive, Mission 2 rollover, and IndexedDB leaderboard persistence across browser reload was verified via headless Suites 1–14, but not manually played end-to-end by a human in Chrome.
- **itch.io / YouTube upload**: Not performed (per handoff instructions).

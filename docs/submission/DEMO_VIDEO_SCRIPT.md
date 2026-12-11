# Skyline Blitz — Demo Video Script

Total runtime: **2:30 maximum**. Gameplay occupies 0:00–1:30; Rider, Junie, and verification occupy 1:30–2:30. All narration and on-screen captions below are in English. This is a recording plan, not a claim that the video has already been recorded.

## Shot list

| Time | What to record | Short English narration / caption |
|---|---|---|
| 0:00–0:05 | Main menu, title, animated background; select 2P CO-OP. | “Skyline Blitz. Ship code. Dodge bugs. Fuel the jet.” |
| 0:05–0:12 | Dual character selection: show Cloud Striker, Hyper Runner, and Iron Coder; confirm both players. | “Pick your agent. Play solo, or bring a teammate.” |
| 0:12–0:23 | Parachute entry, both players moving and firing; keep both HUDs visible. | “Local co-op, shared chaos, and a sky full of bugs.” |
| 0:23–0:35 | Python pickup, Py-Slug driving and firing its gun and arcing cannon. | “Python comes with armor. Meet the Py-Slug.” |
| 0:35–0:47 | Quick cuts: FOR rapid fire, NEST split shot, WHILE beam, C++ Rail Cannon with MEMORY LEAK callout. | “FOR. NEST. WHILE. C++. Every language packs a different punch.” |
| 0:47–0:57 | Java loading bar, armor activation, SYSTEM.GC() clearing bullets; cut to GIT REVERT restoring a downed teammate. | “Load dependencies. Collect garbage. Revert a teammate's bad day.” |
| 0:57–1:07 | VIBE CODING! drone overdrive; Burnout Zombie coffee beam; regular zone clear with FTJ prompt. | “Vibe code, survive burnout, and FUEL THE JET!” |
| 1:07–1:18 | Deploy Server Tank mortar/charge, then Cloud Carrier sweep and parachute drop; fast Act 2/3 environment cuts. | “Three Acts. Three original bosses. Keep moving.” |
| 1:18–1:30 | Mech destructible parts, OVERHEAT PHASE 2 banner, duck/jump laser responses, explosion; end on mission summary / next-mission banner. | “Break the mainframe. Survive overheat. Then take on the next mission.” Caption: “3 Acts + Endless mission progression”. |
| 1:30–1:42 | JetBrains Rider with this project's real GDScript and scene files open; show relevant player or boss code. | “Built in Godot 4, with JetBrains Rider and Junie.” |
| 1:42–1:58 | Show the actual Junie interface in Rider, then `.junie/plans/skyline-blitz-core-upgrades.md`: Stages A, B, C and acceptance criteria. | “Junie helped implement staged upgrades: game feel, boss battles, and co-op. Each stage had explicit acceptance checks.” |
| 1:58–2:14 | Rider terminal running `./tools/run_tests.sh`; use a time cut to the authentic final Phase 1–11 results. Keep phase totals readable. | “We checked old and new behavior with eleven automated regression suites.” Caption: use the verified check total from the final release results. |
| 2:14–2:24 | Show Web export's thread support off, actual Chrome Web build, and smoke-test JSON with audioAfter running. | “Then we exported a single-threaded Web build and checked launch, gameplay, and audio unlock in Chrome.” |
| 2:24–2:30 | Return to a strong gameplay frame or main menu. Overlay project name and actual itch.io / repository URLs only once available. | “Skyline Blitz. Fuel the jet.” |

## Recording preparation

- Record real game footage and genuine Rider/Junie artifacts. Do not stage a fabricated chat, generated test result, or completion history. The retained Junie file is a plan with checked delivery steps, not a full conversation transcript. If no prior session is available in the Junie panel, show the panel honestly and use the retained plan as the evidence.
- Capture combat highlights ahead of editing, then cut them to this timeline. Use separate takes for random pickups, zombie transformation, teammate revival, and late-game bosses. The shipped UI does not need to reach every highlight in one uninterrupted run.
- Capture normal gameplay for the reel. If a development scene or debug setup is needed for a close-up, label it “Development capture”; do not imply that it is the public menu flow.
- P1: WASD, Space, J, Q, E. P2: arrows, Ctrl/Numpad 0, Enter/Numpad 1, Shift/Numpad 2, slash/Numpad 3. K pauses; M mutes; F2 toggles CRT. Click or press a key once in the Web build to unlock audio.
- Run tests before recording the terminal segment. A time cut may shorten the run, but keep the real output and verified counts. Frame the terminal large enough to read at 1080p.
- Keep music below narration and retain a few punchy gameplay sounds. Hide unrelated tabs, account details, notifications, and private paths. Do not expose credentials.
- Export at 1080p, verify a runtime of no more than 2:30, and check text legibility and sound before uploading to YouTube. Hosting, repository publication, and video upload are separate manual submission steps.

## Verified release results for captions

- Date: December 11, 2026. Engine/export: Godot 4.7.2, WebGL 2, single-threaded.
- Automated regression: **11 suites, 886 passed checks, 0 failures**. Per-phase counts: 107 / 65 / 56 / 106 / 122 / 75 / 61 / 125 / 68 / 62 / 39.
- Chrome smoke: menu, character selection, level entry, and pause screenshots visually checked; audio context **suspended → running** after interaction; no captured console errors or exceptions.
- Scope: this browser smoke pass covers startup and basic scene navigation, not a full co-op or boss playthrough. Use genuine gameplay takes for those shots.
- Known warning: several headless suites leave ObjectDB instances allocated at shutdown. Do not caption the run as warning-free.
- Local evidence: `.scratch/test_phase1.log` through `.scratch/test_phase11.log`, plus `.scratch/release-web-smoke/result.json` and five PNG screenshots. These temporary artifacts are intentionally excluded from Git.
- Upload package: `dist/skyline-blitz-web.zip`, **20,723,972 bytes (19.76 MiB)**. Nine root-level files, including `index.html`; ZIP CRC check passed.
- Video recording and upload remain to be performed.

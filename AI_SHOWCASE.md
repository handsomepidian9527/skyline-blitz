# AI-Powered Workflow Story — Skyline Blitz

**Bonus Category Entry:** Best AI-Powered Workflow Story  
**Hackathon:** Cloud9 × JetBrains: Sky's the Limit Hackathon 2026  
**Repository:** https://github.com/handsomepidian9527/skyline-blitz  
**Version Covered:** v1.0 → v1.0.1 → v1.1 → v1.2 → v1.2.1 (Godot 4.7.2, GDScript, Single-Threaded WebGL 2)

---

## 1. Overview & Tools Actually Used

**Skyline Blitz** is a solo-developed, 2D pixel-art run-and-gun arcade shooter built for the Event Minigame track. Rather than treating AI as a black-box code generator, we used a spec-first, test-gated workflow combining:

- **JetBrains Rider + Junie:** Used for staged architecture planning and implementation across Stages A–C. Project configuration and the original upgrade plan are preserved directly in this repository under [`.idea/`](.idea/) (with local `workspace.xml` excluded via `.idea/.gitignore`) and [`.junie/plans/skyline-blitz-core-upgrades.md`](.junie/plans/skyline-blitz-core-upgrades.md) (session ID `session-261210-134327-18te`).
- **Additional AI-Assisted Engineering & QA Passes:** Follow-up iterations (`v1.0.1` through `v1.2.1`) used AI-assisted coding, code review, screenshot inspection, and automated verification scripts to harden HUD layouts, Web export compatibility, and pre-submission stability.
- **Deterministic Verification Harness:** A 14-phase headless Godot regression suite ([`tools/run_tests.sh`](tools/run_tests.sh)) and a Chrome CDP WebGL smoke test ([`tools/web/smoke_test.mjs`](tools/web/smoke_test.mjs)).

> **Disclosure:** No JetBrains Air or GRID esports data API was used in this project; all claims below come strictly from files, commits, and test logs preserved in this repository.

---

## 2. Four Real Development Problems: AI Assistance, Human Verification & Outcome

### Case 1 — Staged Core Upgrades (Stages A → B → C)
- **Problem:** Upgrading a playable prototype with CRT shaders, parachute intro drop, destructible server towers, hit combos, three bosses (including a multi-part Mech with Overheat Phase 2), local 2P co-op, a `C++` railgun, and `GIT REVERT` revives in one prompt risks breaking existing mechanics.
- **How AI Assisted:** Inside JetBrains Rider, we wrote a structured specification in [`.junie/plans/skyline-blitz-core-upgrades.md`](.junie/plans/skyline-blitz-core-upgrades.md) defining exact data contracts, keybindings, non-functional rules (single-threaded Godot 4 Web export, keeping `.idea/` and `.junie/` tracked), and explicit test gates. Junie implemented each stage sequentially with matching test suites (`test_phase8.gd`, `test_phase9.gd`, `test_phase10.gd`).
- **How We Verified:** Each stage had to pass all prior and new headless checks before moving on.
- **Outcome:** Landed cleanly at v1.0 (`665a0b3`) with **886 passing checks, 0 failures** across Phases 1–11 (after adding procedural boss motion rigs).

### Case 2 — Local 2P Input Collisions & 640×360 HUD Tightness (`v1.0.1` / `v1.1`)
- **Problem:** On a single shared keyboard, P1's arrow-key fallbacks collided with P2's arrow-key movement. At the same time, long weapon names (`C++ RAIL CANNON`), 7-digit scores, and `ACT` banners risked overlapping at the native `640×360` viewport.
- **How AI Assisted:** Commits `cde406f` (`v1.0.1`) and `7c13a8a` (`v1.1`) implemented dynamic arrow-key detachment when entering `2P CO-OP`, symmetrical beveled HUD panels, shared `AgentGear` silhouettes across Agent Select and live gameplay, and 10/20/30-kill combo milestones.
- **How We Verified:** Added bounding-box intersection stress tests ([`tests/test_phase12.gd`](tests/test_phase12.gd)) and menu/gear/combat tests ([`tests/test_phase13.gd`](tests/test_phase13.gd)), plus visual inspection of native `640×360` and Chrome `1280×720` screenshots (`docs/screenshots/v12_*.png`).
- **Outcome:** Zero HUD panel overlaps under worst-case 7-digit scores, long weapon names, and dual `DOWN!` states; verified in live Chrome WebGL.

### Case 3 — 90-Second Arcade Demo & Strict Leaderboard Isolation (`v1.2`)
- **Problem:** Event booth visitors need an immediate showcase, yet attract demos and playable demos must never pollute the official arcade leaderboard or leave synthetic inputs stuck after exiting.
- **How AI Assisted:** Commit `46e01f1` / `c49a5bf` introduced a shared 90-second `ArcadeDemo` timeline (`scripts/world/arcade_demo.gd`) supporting both manual menu launch and 25-second idle attract mode, with explicit `Game.demo_mode` guards inside `Leaderboard` (`autoload/leaderboard.gd`).
- **How We Verified:** Automated 3 consecutive demo loops (Esc exit, any-key exit, natural finish) asserting byte-identical leaderboard state and zero leaked key presses ([`tests/test_phase14.gd`](tests/test_phase14.gd)), complemented by continuous Chrome replay documented in [`docs/submission/VERIFICATION_REPORT_v1.2.md`](docs/submission/VERIFICATION_REPORT_v1.2.md) (3 natural attract loops lasting 92.775 s, 92.580 s, and 92.699 s, zero page exceptions, plus IndexedDB persistence across reload and a full 2P Mission 1 → Mission 2 clear).
- **Outcome:** **957 passing checks, 0 failures** across 14 phases on v1.2, with verified VP9 WebGL footage (`docs/demo_clips/v12_web_arcade_demo.webm`, `v12_web_coop_combat.webm`).

### Case 4 — Human-Driven Integration Acceptance Catching AI Blind Spots (`v1.2.1`)
- **Problem:** Even with 957 passing checks, automated suites only catch what they assert. Pre-submission integration auditing examined actual UI code paths, rendered screenshots, and exported ZIP contents.
- **Defects Found:**
  1. **Demo `Pause + R` soft-lock (`scenes/ui/pause_menu.gd`):** Pressing `K` → `R` during `ARCADE DEMO` routed to `SCENE_LEVEL` with `demo_mode` still `true`, disabling normal game-over and mission-clear transitions.
  2. **`SETTINGS` mouse hitbox offset (`scenes/ui/main_menu.gd`):** Rows were drawn at `54.0 + row * 34.0` but hit-tested at `46.0 + row * 30.0`, preventing mouse clicks from hitting `CRT FILTER`.
  3. **HUD overlap in Demo/Banners (`scenes/ui/hud.gd`):** The Boss HP bar at `y=338` overlapped the `ARCADE DEMO` bottom bar, and `MISSION START` banners overlapped announcer callouts visually.
  4. **Stale `.import` bloat in Web export (`export_presets.cfg`):** Export preset did not exclude `dist/*`, adding ~3.4 MB of submission-pack `.import` files into `index.pck`.
- **How We Fixed & Verified:** Applied minimal, isolated fixes on branch `fix/v1.2-acceptance` (`b4f1625`), added 3 targeted regression checks in `test_phase13.gd` and `test_phase14.gd`, excluded `dist/*`, `build/*`, `.agents/*`, `.scratch/*`, and `.backups/*` from `export_presets.cfg`, re-exported the single-threaded WebGL ZIP, and ran both `./tools/run_tests.sh` (**960 passing checks, 0 failures**) and live Chrome WebGL smoke testing (`smoke_test.mjs`). Details are logged in [`MAINTENANCE_LOG.md`](MAINTENANCE_LOG.md).
- **Outcome:** Clean ~19.88 MiB WebGL ZIP (`index.pck` trimmed from ~14.6 MB back down to ~11.3 MB with zero `res://dist/` leaks), zero failing checks, and a clear audit trail for every fix.

---

## 3. Verifiable Evidence Index

| Artifact | What It Proves |
|---|---|
| [`.idea/`](.idea/) | JetBrains Rider project metadata (with local `workspace.xml` ignored via `.idea/.gitignore`) |
| [`.junie/plans/skyline-blitz-core-upgrades.md`](.junie/plans/skyline-blitz-core-upgrades.md) | Staged specification created during Rider + Junie development (`Stages A–C`) |
| [`tools/run_tests.sh`](tools/run_tests.sh) | 14-phase headless regression runner (`960 ok checks, 0 failures` on v1.2.1) |
| [`tools/web/smoke_test.mjs`](tools/web/smoke_test.mjs) | Chrome CDP WebGL verification (`bombs 10→9`, `audio suspended→running`, `0 exceptions`) |
| [`docs/submission/VERIFICATION_REPORT_v1.2.md`](docs/submission/VERIFICATION_REPORT_v1.2.md) | Full v1.2 browser replay, IndexedDB persistence, ObjectDB diagnosis, and WebM validation |
| [`MAINTENANCE_LOG.md`](MAINTENANCE_LOG.md) | Reverse-chronological integration acceptance log documenting v1.2.1 fixes & exact verified output |

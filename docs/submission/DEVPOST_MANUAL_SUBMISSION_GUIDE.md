# Skyline Blitz — Devpost Manual Submission Guide (v1.2.1)

> **Purpose:** Field-by-field manual copy-paste guide for submitting **Skyline Blitz** to **Cloud9 × JetBrains: Sky's the Limit Hackathon 2026** (`https://cloud9.devpost.com/`).  
> **Safety Note:** The participant fills, verifies, checks declarations, and submits Devpost manually. Do **not** automate form submission.  
> **Path Privacy:** All paths below are **repository-relative** (`<repo-root>/...`) so no local machine paths are published to GitHub. Local absolute paths are kept only in the gitignored file `dist/LOCAL_DELIVERABLE_PATHS.txt`.

---

## Submission Status & Official Rules Summary

- **Current Devpost Submission Status:** **`UNKNOWN`** *(Local tools cannot inspect authenticated Devpost forms. Verify directly in your logged-in browser whether a draft or submission already exists.)*
- **Official Portal:** https://cloud9.devpost.com/
- **Deadline:** **January 12, 2027, 11:00 AM PST**
- **Core Requirement:** Build or significantly update a working project using **at least one JetBrains tool** (we used **JetBrains Rider + Junie**), with a public open-source repo, working demo/accessible build, public demo video (under 3 minutes), and methodology/tool write-up.
- **Target Category:** **Category 3 — Event Minigame** (Playable Fan Experience; original names/art/assets required).
- **Optional Bonus Prize:** **Best AI-Powered Workflow Story** (case study URL: `https://github.com/handsomepidian9527/skyline-blitz/blob/main/AI_SHOWCASE.md`).
- **Judging Criteria (from Devpost overview):**
  1. Technological Implementation
  2. Design
  3. Potential Impact
  4. Quality of the Idea

> **Important Note on Form Labels & Limits:** Because authenticated Devpost submission form pages are not publicly readable, exact field labels, optional/required flags, and character limits marked `UNCONFIRMED` below **must be checked live in the Devpost editor**. Standard Devpost fields verified from Devpost Help Center are labeled accordingly.

---

## Part A — Field-by-Field Devpost Manual Fill Guide

### 1. `Project name` *(Devpost Step 2: Project Overview)*
- **中文說明**：專案名稱（必填）。
- **Limit & Count**：Standard short text field (`UNCONFIRMED exact max`; typically ≤ 100 chars) — **Current: `13` chars / `2` words**
- **Suggested English Copy**:
```text
Skyline Blitz
```
- **Attachments / Links**：None
- **User Must Verify**：Confirm spelling matches GitHub, itch.io, and YouTube.

### 2. `Elevator pitch` *(also called Project Tagline on Devpost Step 2)*
- **中文說明**：一句話介紹，會顯示在作品卡片上（必填）。
- **Limit & Count**：One-sentence summary (`UNCONFIRMED exact max`; recommended ≤ 120–200 chars) — **Current: `119` chars / `21` words**
- **Suggested English Copy**:
```text
Ship code. Dodge bugs. Fuel the jet. A pixel-art 1–2 player arcade shooter built with Godot 4, JetBrains Rider & Junie.
```
- **Attachments / Links**：None
- **User Must Verify**：Verify it fits cleanly without truncation on the live Devpost form.

### 3. `Inspiration` *(Devpost Step 3: Project Details / Story)*
- **中文說明**：創作靈感（建議使用清楚簡潔的段落）。
- **Limit & Count**：`UNCONFIRMED — verify on live Devpost form` — **Current: `463` chars / `66` words**
- **Suggested English Copy**:
```text
We wanted a fast, booth-friendly arcade mini-game that fans can pick up in seconds and developers immediately relate to. Classic run-and-gun shooters deliver instant action, and pairing that rhythm with everyday engineering humor—dependency loading bars, garbage collection wiping enemy bullets, git revert HEAD rescuing a downed teammate, and burnout turning your agent into a coffee-spewing zombie—made Skyline Blitz fit naturally at a Cloud9 × JetBrains event.
```
- **Attachments / Links**：None
- **User Must Verify**：Adjust "we" to "I" if submitting strictly solo and you prefer first-person singular.

### 4. `What it does` *(Devpost Step 3: Project Details / Story)*
- **中文說明**：完整說明遊戲功能、模式、武器、Boss 與彩蛋。
- **Limit & Count**：`UNCONFIRMED — verify on live Devpost form` — **Current: `1547` chars / `239` words**
- **Suggested English Copy**:
```text
Skyline Blitz is an original 2D pixel-art run-and-gun arcade shooter running at a crisp 640×360 virtual resolution (scaled cleanly to 1280×720 in the browser):

- 1P SOLO, Local 2P CO-OP & 90s ARCADE DEMO: Play solo or share one keyboard in local 2P co-op with symmetrical HUDs, independent weapons/health/bombs, and zone-clear or GIT REVERT revives. Launch the 90-second playable ARCADE DEMO from the menu (or let it auto-start after 25 seconds idle as a booth attract loop), strictly isolated from the leaderboard.
- Three Distinct Agents: Cloud Striker (balanced), Hyper Runner (speed +15%, 1.5X AI charge), and Iron Coder (6 life, +5 bombs), each with matching silhouettes across Agent Select and live gameplay.
- Three Acts & Three Original Bosses: Fight across Sunset Street, Night Skyway, and Red Alert Core against Deploy Server Tank, Cloud Carrier, and the multi-part Legacy Mainframe Mech with Overheat Phase 2 high/low laser sweeps. Clearing Mission 1 loops into endless MISSION n+1 runs with carry-over score.
- Developer Arsenal & Polish: Pistol (INF), FOR rapid fire, NEST split shot, WHILE piercing laser, C++ Rail Cannon (multi-target electric arcs & MEMORY LEAK!), Py-Slug tank, Java dependency loading + SYSTEM.GC() bullet clear, Kotlin multiplier, VIBE CODING! drone overdrive, Burnout Zombie coffee beam, 10/20/30 combo milestones, F2 CRT scanlines, HOW TO PLAY / LEADERBOARD / SETTINGS modals, K pause with BGM/SFX sliders, 5 original BGM tracks, 12 announcer voice lines, and local leaderboard persistence (IndexedDB on Web).
```
- **Attachments / Links**：Link itch.io live demo once uploaded.
- **User Must Verify**：Confirm you tested itch.io in your own browser before submitting.

### 5. `How we built it` *(Devpost Step 3: Project Details / Story)*
- **中文說明**：技術架構、引擎、素材來源與驗證管線，並如實揭露 AI 輔助開發。
- **Limit & Count**：`UNCONFIRMED — verify on live Devpost form` — **Current: `868` chars / `115` words**
- **Suggested English Copy**:
```text
- Engine & Web Export: Godot 4.7.2 (GDScript, GL Compatibility renderer, single-threaded WebGL 2 export) so the game runs directly on itch.io without requiring SharedArrayBuffer or cross-origin isolation headers.
- AI-Assisted Development: Developed in JetBrains Rider with Junie using staged specifications preserved under .idea/ and .junie/plans/skyline-blitz-core-upgrades.md (Stages A–C), followed by additional AI-assisted polish, code review, and browser QA passes from v1.0.1 through v1.2.1.
- Original Assets: 100% original pixel art, procedural FX, 5 BGM tracks, and 12 arcade announcer voice lines (no Riot or SNK official IP assets).
- Verification: A 14-phase headless Godot regression suite (./tools/run_tests.sh, 960 passing checks, 0 failures) plus live Chrome CDP WebGL smoke testing (tools/web/smoke_test.mjs) against the exported single-threaded ZIP.
```
- **Attachments / Links**：Repo link `https://github.com/handsomepidian9527/skyline-blitz`
- **User Must Verify**：Verify AI disclosure matches Hackathon rules and your personal comfort.

### 6. `Challenges we ran into` *(Devpost Step 3: Project Details / Story)*
- **中文說明**：實際開發與驗收中遇到的真實技術挑戰。
- **Limit & Count**：`UNCONFIRMED — verify on live Devpost form` — **Current: `861` chars / `129` words**
- **Suggested English Copy**:
```text
- Single-Threaded Web Audio & Headless Diagnostics: Browsers block audio until user interaction, so we deferred BGM start and unlocked AudioContext on the first gesture. We also traced Godot headless ObjectDB exit warnings to AudioDriverDummy playback queues rather than gameplay node leaks.
- Shared-Keyboard 2P & Tight 640×360 HUD: Entering 2P CO-OP dynamically detaches arrow-key fallbacks from P1 (WASD) so P2 (Arrows) never collides, and symmetrical HUD panels keep long weapon names, 7-digit scores, and DOWN! badges overlap-free.
- Pre-Submission Bugs Caught in Acceptance (v1.2.1): Manual review and screenshot inspection caught an ARCADE DEMO Pause + R soft-lock, a SETTINGS mouse hitbox Y-offset, Boss HP bar/banner visual overlap, and ~3.4 MB of stale dist/ .import files leaking into the Web PCK. All four were fixed minimally with regression tests.
```
- **Attachments / Links**：Link `MAINTENANCE_LOG.md`
- **User Must Verify**：No action required unless trimming for a character limit.

### 7. `Accomplishments` *(Devpost form label: `Accomplishments that we're proud of`)*
- **中文說明**：可查證的真實成果，不捏造玩家數或獲獎宣稱。
- **Limit & Count**：`UNCONFIRMED — verify on live Devpost form` — **Current: `528` chars / `79` words**
- **Suggested English Copy**:
```text
- Shipped a complete, original 1P/2P browser-playable arcade shooter in a compact 19.88 MiB single-threaded HTML5 ZIP with clean Web export filtering.
- Reached 960 passing checks with 0 failures across 14 automated Godot test phases, backed by real Chrome WebGL smoke testing (audio suspended→running, bomb decrement 10→9, zero page exceptions).
- Verified 2P Mission 1 → Mission 2 progression, IndexedDB leaderboard persistence across page reloads, and strict 3-loop Arcade Demo isolation on v1.2 prior to final v1.2.1 polish.
```
- **Attachments / Links**：Link `docs/submission/VERIFICATION_REPORT_v1.2.md`
- **User Must Verify**：Keep exact numbers aligned with the pushed `main` branch (`960`, `19.88 MiB`).

### 8. `What we learned` *(Devpost Step 3: Project Details / Story)*
- **中文說明**：實際從這次開發流程學到的經驗。
- **Limit & Count**：`UNCONFIRMED — verify on live Devpost form` — **Current: `400` chars / `57` words**
- **Suggested English Copy**:
```text
- Spec-first, test-gated AI collaboration works far better than open-ended prompts: keeping concrete contracts in .junie/plans/ and verifying each milestone with headless tests prevented drift across big feature additions.
- Headless tests alone are never enough for Web games. Real Chrome smoke tests, visual screenshot review, and ZIP content checks caught issues that pure logic assertions missed.
```
- **Attachments / Links**：None
- **User Must Verify**：None

### 9. `What's next` *(Devpost form label: `What's next for Skyline Blitz`)*
- **中文說明**：未來規劃（明確標示為未來方向，非現有功能）。
- **Limit & Count**：`UNCONFIRMED — verify on live Devpost form` — **Current: `259` chars / `35` words**
- **Suggested English Copy**:
```text
- Online booth leaderboard with replay-verified run codes.
- Full gamepad glyph prompts and customizable keybindings.
- Additional developer-themed acts, hazards, and co-op combo mechanics.
- Automated cross-platform desktop exports (macOS / Windows / Linux).
```
- **Attachments / Links**：None
- **User Must Verify**：None

### 10. `Built with` *(Devpost Step 3: Tech Tags)*
- **中文說明**：技術標籤（Devpost 官方上限為 **25 個 tags**）。
- **Limit & Count**：**Confirmed max 25 tags** (Devpost Help Center) — **Current: `9` tags**
- **Suggested Tags** *(enter one by one)*:
```text
godot, gdscript, webgl, html5, jetbrains-rider, junie, pixel-art, node.js, python
```
- **Attachments / Links**：None
- **User Must Verify**：Check tag autocomplete spelling inside Devpost.

### 11. `Category` *(Devpost Step 4: Additional Details)*
- **中文說明**：選擇主要競賽軌道與選配獎項。
- **Limit & Count**：Radio / checkbox selection (`UNCONFIRMED exact wording`)
- **Suggested Selection**:
  - Primary Track: **Category 3 — Event Minigame** (Playable Fan Experience)
  - Optional Bonus Prize *(if selectable)*: **Best AI-Powered Workflow Story** → paste `https://github.com/handsomepidian9527/skyline-blitz/blob/main/AI_SHOWCASE.md`
- **User Must Verify**：Verify exact checkbox names on live Devpost Step 4.

### 12. `Methodology` *(if requested as a separate field on Step 4)*
- **中文說明**：若表單有獨立 `Methodology` 欄位可貼此段（若無則已涵蓋於 `How we built it`）。
- **Limit & Count**：`UNCONFIRMED — verify on live Devpost form` — **Current: `469` chars / `65` words**
- **Suggested English Copy**:
```text
We built Skyline Blitz iteratively using spec-first milestones: prototype core combat and assets, expand in three gated stages inside JetBrains Rider + Junie (Stages A–C), refine 2P input isolation and 640×360 HUD layouts (v1.0.1–v1.1), add a leaderboard-isolated 90-second Arcade Demo (v1.2), and execute an independent pre-submission acceptance pass (v1.2.1). Every code change was gated by ./tools/run_tests.sh (14 phases, 960 checks) and Chrome WebGL smoke testing.
```
- **Attachments / Links**：`MAINTENANCE_LOG.md`, `docs/submission/VERIFICATION_REPORT_v1.2.md`
- **User Must Verify**：Only paste if the live form has a dedicated `Methodology` field.

### 13. `JetBrains tools and workflow` *(if requested as a separate field on Step 4)*
- **中文說明**：說明實際使用的 JetBrains 工具與工作流（**未使用的 JetBrains Air、GRID API 等絕不虛構**）。
- **Limit & Count**：`UNCONFIRMED — verify on live Devpost form` — **Current: `474` chars / `57` words**
- **Suggested English Copy**:
```text
We used JetBrains Rider alongside Junie during staged feature development (Stages A–C). Project metadata is preserved in .idea/ (with local workspace.xml excluded via .idea/.gitignore), and the staged upgrade plan lives at .junie/plans/skyline-blitz-core-upgrades.md. Subsequent v1.0.1–v1.2.1 hardening passes combined AI-assisted edits with human review, screenshot checks, 960 automated headless checks, and real Chrome WebGL verification. Full case study: AI_SHOWCASE.md.
```
- **Attachments / Links**：`https://github.com/handsomepidian9527/skyline-blitz/blob/main/AI_SHOWCASE.md`
- **User Must Verify**：Capture **1 real screenshot of JetBrains Rider open with Junie / `.junie/plans/` visible** for the Gallery!

### 14. `GitHub URL` *(Public Code Repository field)*
- **中文說明**：公開原始碼儲存庫連結（含 MIT License）。
- **Limit & Count**：URL field — **Current: `51` chars**
- **Suggested Value**:
```text
https://github.com/handsomepidian9527/skyline-blitz
```
- **User Must Verify**：Open in an incognito window to verify it is Public, shows v1.2.1 on `main`, and includes `LICENSE`, `README.md`, `AI_SHOWCASE.md`, `.idea/`, and `.junie/`.

### 15. `Try it out` *(Live Demo URLs)*
- **中文說明**：評審可直接點開試玩的網址。
- **Limit & Count**：URL fields
- **Suggested Values**:
  1. itch.io HTML5 Playable Link: `[TO FILL after Step 2]`
  2. GitHub Repository (optional second link): `https://github.com/handsomepidian9527/skyline-blitz`
- **User Must Verify**：Click the itch.io link in an incognito window, press a key/click to unlock audio, and verify it loads and plays.

### 16. `YouTube Demo` *(Video Demo Link — Devpost Step 3)*
- **中文說明**：公開示範影片連結（必須為 Public 或 Unlisted 且 **< 3 分鐘**）。
- **Limit & Count**：Video URL (max 3 min per rules) — Existing video length: **2:21 (141 seconds)**
- **Suggested Value**: `[TO FILL after Step 3]`
- **Note on Version Labeling**：The existing `dist/film/Skyline-Blitz-v1.2.mp4` video is explicitly labeled **`v1.2 Gameplay & Workflow Demo`** (records 957 checks on v1.2; v1.2.1 adds 3 acceptance checks for 960 total, fixes `Pause + R` in demo, `SETTINGS` mouse click offset, minor Demo Boss HP bar/banner overlap, and trims stale `dist/` `.import` files from the Web export). No re-record is required unless you choose the optional Throughline experiment video after reviewing both.
- **User Must Verify**：Verify YouTube visibility is **Public**, captions (`Skyline-Blitz.en.srt`) display properly, and audio plays clearly.

### 17. `Project Gallery` *(Thumbnail + Gallery Images — Devpost Step 2/3)*
- **中文說明**：縮圖（建議 3:2、JPG/PNG/GIF、≤ 5 MB）與多張實機截圖。
- **Recommended Order & English Captions**：
  1. **Thumbnail / Gallery #1** — `docs/screenshots/v12_menu.png`  
     Caption: `Skyline Blitz v1.2 main menu with 1P SOLO, 2P CO-OP, 90s ARCADE DEMO, and arcade modals.`
  2. **Gallery #2** — `docs/screenshots/v12_char_select.png`  
     Caption: `Three distinct agents—Cloud Striker, Hyper Runner (1.5X charge), and Iron Coder—sharing AgentGear silhouettes.`
  3. **Gallery #3** — `docs/screenshots/v12_hud_coop_stress.png`  
     Caption: `Local 2P CO-OP symmetrical HUDs under worst-case 7-digit score and long weapon name stress test.`
  4. **Gallery #4** — `docs/screenshots/v12_boss_tank.png`  
     Caption: `ACT 1 boss: Deploy Server Tank with procedural suspension bounce, mortar shells, and charge attacks.`
  5. **Gallery #5** — `docs/screenshots/v12_boss_carrier.png`  
     Caption: `ACT 2 boss: Cloud Carrier sweeping over the skyline while dropping parachute bugs.`
  6. **Gallery #6** — `docs/screenshots/v12_boss_mech_overheat.png`  
     Caption: `ACT 3 boss: Legacy Mainframe Mech in Overheat Phase 2 with pulsing core and high/low laser sweeps.`
  7. **Gallery #7 *(Strongly Recommended)*** — **`[USER TO CAPTURE]`** Fresh screenshot of **JetBrains Rider** open on this project with **Junie / `.junie/plans/skyline-blitz-core-upgrades.md`** visible.  
     Caption: `JetBrains Rider workspace showing preserved .idea/ configuration and the Junie staged upgrade plan.`
- **User Must Verify**：Check image framing on Devpost preview cards and attach the fresh Rider + Junie screenshot.

---

## Part B — itch.io Copy-Paste Upload Kit

- **Project Title:** `Skyline Blitz`
- **Project URL slug (suggested):** `skyline-blitz`
- **Short description / tagline:** `Ship code. Dodge bugs. Fuel the jet. A 1–2 player pixel-art arcade shooter built with Godot 4, Rider & Junie.`
- **Classification:** `Games` → **Kind of project:** `HTML`
- **Genre:** `Action` (or `Shooter`)
- **Tags:** `arcade`, `pixel-art`, `run-and-gun`, `co-op`, `godot`, `retro`, `local-multiplayer`, `hackathon`
- **File to Upload:** `dist/skyline-blitz-web-v1.2.1.zip` *(19.88 MiB, 9 root files, single-threaded WebGL 2)*
- **Embed / Display Settings:**
  - Check **`This file will be played in the browser`**
  - Viewport dimensions: **`1280` × `720`**
  - Check **`Fullscreen button`**
  - Check **`Enable scrollbars`**: **OFF**
  - **`SharedArrayBuffer support`**: **OFF** *(not needed; project uses single-threaded export)*
  - **`Automatically start on page load`**: optional (OFF recommended so browser audio unlocks cleanly on user click)
- **Full Description (copy-paste):**
```markdown
**Skyline Blitz** is an original 2D pixel-art run-and-gun arcade shooter built for the **Cloud9 × JetBrains: Sky's the Limit Hackathon 2026** (Category 3: Event Minigame).

Pick one of three agents—**Cloud Striker**, **Hyper Runner**, or **Iron Coder**—and battle through three acts (**Sunset Street**, **Night Skyway**, **Red Alert Core**) against three bosses: **Deploy Server Tank**, **Cloud Carrier**, and the multi-part **Legacy Mainframe Mech** with **Overheat Phase 2**.

### Modes
- **1P SOLO** — Classic arcade progression + endless `MISSION n+1` loop
- **2P CO-OP** — Local shared-keyboard co-op with symmetrical HUDs & revives
- **ARCADE DEMO** — 90-second playable showcase (also auto-plays after 25s idle), isolated from the leaderboard

### Controls
| Action | 1P | 2P |
|---|---|---|
| Move / Aim | `WASD` (Arrows also work in Solo) | `Arrow Keys` |
| Jump | `Space` | `Right Ctrl` / `Numpad 0` |
| Shoot | `J` / `Left Click` | `Enter` / `Numpad 1` |
| BREAK Bomb | `Q` / `Right Click` | `Right Shift` / `Numpad 2` |
| AI Drone Overdrive | `E` | `/` / `Numpad 3` |

Shortcuts: **`K`** Pause (BGM/SFX volume sliders) · **`M`** Mute · **`F2`** CRT Scanlines · **`Esc`** Back

*Click once inside the game frame to unlock Web Audio. All art, music, voices, and names are original. Source code (MIT License): https://github.com/handsomepidian9527/skyline-blitz*
```

---

## Part C — YouTube Copy-Paste Upload Kit

- **Video File:** `dist/film/Skyline-Blitz-v1.2.mp4` (`1920×1080`, H.264/AAC, `2:21` / 141s)
- **Caption File (SRT):** `dist/film/Skyline-Blitz.en.srt` (English)
- **Visibility:** **`Public`** (required for judges)
- **Recommended Thumbnail:** `docs/screenshots/v12_boss_mech_overheat.png` or `docs/screenshots/v12_menu.png`
- **English Title:**
```text
Skyline Blitz — v1.2 Gameplay & Workflow Demo (Cloud9 x JetBrains Hackathon 2026)
```
- **English Description (copy-paste):**
```text
Skyline Blitz is an original 1–2 player pixel-art run-and-gun arcade shooter built in Godot 4.7.2 with JetBrains Rider and Junie for the Cloud9 × JetBrains: Sky's the Limit Hackathon 2026 (Category 3: Event Minigame).

Play in browser (itch.io): [TO FILL]
Source code (MIT License): https://github.com/handsomepidian9527/skyline-blitz
AI Workflow Case Study: https://github.com/handsomepidian9527/skyline-blitz/blob/main/AI_SHOWCASE.md

Timestamps:
0:00 Intro & Agent Select
0:10 Local 2P Co-op & 90s Arcade Demo
0:23 Developer Weapons (FOR, NEST, WHILE, C++ Rail Cannon)
0:38 Py-Slug Tank, Java SYSTEM.GC() & Burnout Zombie
1:00 AI Drone Overdrive & Combos
1:06 Bosses: Server Tank, Cloud Carrier & Mainframe Mech Overheat
1:22 Mission 1 Clear → Mission 2 Carry-Over
1:30 JetBrains Rider, Junie Workflow & Automated Tests

Note: This video was recorded on v1.2 (14 suites, 957 passing checks). The submitted repository & itch.io Web build are v1.2.1 (960 passing checks, 0 failures), adding fixes for ARCADE DEMO Pause+R restart, SETTINGS mouse hitbox alignment, minor Demo Boss HP bar/banner overlap, and a cleaner Web export (~19.88 MiB).
```

---

## Part D — Final Deliverables Reference (Repo-Relative)

| Deliverable | Repo-Relative Path | Notes |
|---|---|---|
| Final WebGL ZIP (for itch.io) | `dist/skyline-blitz-web-v1.2.1.zip` | Clean export, 20,849,240 bytes (19.88 MiB), 9 root files |
| Fallback WebGL ZIP | `dist/skyline-blitz-web-v1.2.zip` | Preserved untouched (21,191,750 bytes) |
| Demo Video (v1.2) | `dist/film/Skyline-Blitz-v1.2.mp4` | 1920×1080, H.264/AAC, 141s (2:21) |
| Demo Subtitles (EN SRT) | `dist/film/Skyline-Blitz.en.srt` | Synced English subtitles |
| Bonus Case Study | `AI_SHOWCASE.md` | Best AI-Powered Workflow Story |
| Maintenance Log | `MAINTENANCE_LOG.md` | Integration acceptance & fix record |
| v1.2 Verification Report | `docs/submission/VERIFICATION_REPORT_v1.2.md` | Full browser replay & ObjectDB diagnosis |
| Local Absolute Paths | `dist/LOCAL_DELIVERABLE_PATHS.txt` | Gitignored; contains local machine paths only |

---

## Part E — 6-Step Manual Submission Checklist

### Step 1 — 確認 GitHub
- [ ] 無痕視窗開啟 https://github.com/handsomepidian9527/skyline-blitz
- [ ] 確認 `main` 分支顯示 `v1.2.1`（`README.md`、`LICENSE`、`AI_SHOWCASE.md`、`MAINTENANCE_LOG.md`、`.idea/`、`.junie/` 皆可見且公開）
- [ ] 確認沒有誤傳個人敏感資訊

### Step 2 — 上傳 itch.io
- [ ] 上傳 `dist/skyline-blitz-web-v1.2.1.zip`（`Kind: HTML`、`1280×720`、勾選 `Fullscreen button`、`SharedArrayBuffer: OFF`）
- [ ] 貼上 Part B 標題、簡介、操作表與標籤，設為 **Public**（或確保評審可直接開啟）
- [ ] 用無痕視窗點開試玩，點擊畫面確認 **BGM／SFX 正常解鎖播放**、移動射擊與炸彈正常

### Step 3 — 上傳 YouTube
- [ ] 上傳 `dist/film/Skyline-Blitz-v1.2.mp4`，字幕上傳 `dist/film/Skyline-Blitz.en.srt`
- [ ] 貼上 Part C 標題（標明 `v1.2 Gameplay & Workflow Demo`）與描述，補上 Step 2 的 itch.io 連結
- [ ] 設為 **Public**，上傳自訂縮圖，播放確認長度為 `2:21`（< 3:00）且音畫正常

### Step 4 — 填寫 Devpost
- [ ] 先確認是否已存在草稿或提交紀錄（目前本機盤點狀態為 `UNKNOWN`）
- [ ] 依 Part A 逐欄複製貼上，確認實際欄位字數上限與必填標記
- [ ] 填入 GitHub URL、itch.io URL、YouTube URL、Bonus Case Study URL（`AI_SHOWCASE.md`）
- [ ] 上傳 Gallery 圖片（含 **1 張現場截圖的 JetBrains Rider + Junie 畫面**）
- [ ] 親自勾選參賽資格、條款與原創聲明

### Step 5 — 檢查所有公開連結
- [ ] 無痕視窗依序點擊測試：**GitHub Repo**、`AI_SHOWCASE.md`、**itch.io HTML5**、**YouTube Demo**
- [ ] 確認 Devpost 預覽頁標題、縮圖、影片嵌入、類別（Event Minigame + Bonus）全部正確

### Step 6 — 先生本人送出並確認提交成功
- [ ] 確認仍在截止時間 **2027-01-12 11:00 AM PST** 內
- [ ] 本人點擊 **Submit project**
- [ ] 確認畫面顯示提交成功狀態並截圖留存

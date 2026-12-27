# Skyline Blitz (v1.2.1)

**Cloud9 × JetBrains: Sky's the Limit Hackathon 2026 — Category 3: Event Mini Game**

繁體中文｜[English](#english)

## 遊戲介紹

《Skyline Blitz》是一款致敬《Metal Slug》街機節奏的原創 2D 像素風橫向射擊遊戲。選擇三位具獨立裝備剪影與數值的特務、空降戰場，穿越夕陽街區、夜間高架與紅色警戒核心，迎戰三場 Boss 戰：Deploy Server Tank、Cloud Carrier 與具備過熱二階段的 Legacy Mainframe Mech。

- **1P SOLO / 2P CO-OP / ARCADE DEMO**：支援單人、同機雙人合作（獨立 HUD 與復活機制），以及主選單可直接啟動的 90 秒可玩 **ARCADE DEMO**（待機 25 秒亦會自動進入展示模式，與正式排行榜完全隔離）。
- **街機主選單與設定**：內建 `HOW TO PLAY`、`LEADERBOARD` 與 `SETTINGS` 彈窗（含 BGM／SFX 獨立音量條、靜音與 CRT 濾鏡切換）。
- **開發者主題武器與彩蛋**：FOR、NEST、WHILE、C++ 軌道砲（多目標電弧與 `MEMORY LEAK!`）、Python 戰車（Py-Slug）、Java 裝甲與 `SYSTEM.GC()` 清彈、Kotlin 倍率、`GIT REVERT` 倒帶復活、`VIBE CODING!` 無人機過載，以及 10/20/30 連殺里程碑。
- **爆肝殭屍與爆肝工程師 POW**：過勞變身黑咖啡雷射殭屍、救援被綁的工程師 POW，搭配無限循環 `MISSION n+1`、電競段位與本機排行榜（Web 版保存於瀏覽器 IndexedDB）。
- **原創音訊與視覺**：五首原創重金屬背景音樂、十二句街機播報語音、程序化 Boss 裝甲動態與可選 `F2` CRT 掃描線濾鏡。

## 操作方式 / Controls

| 動作 / Action | 1P | 2P |
|---|---|---|
| 移動、瞄準 / Move, aim | WASD（單人亦可用方向鍵 / arrows also work in solo） | 方向鍵 / Arrow keys |
| 跳躍 / Jump | Space | Ctrl 或 / or Numpad 0 |
| 射擊 / Shoot | J 或滑鼠左鍵 / or left mouse | Enter 或 / or Numpad 1 |
| BREAK 炸彈 / bomb | Q 或滑鼠右鍵 / or right mouse | Shift 或 / or Numpad 2 |
| AI 無人機技能 / drone | E | / 或 / or Numpad 3 |

選單確認 / Confirm: Enter；返回 / Back: Esc。快捷鍵 / Shortcuts: **K** 暫停 / pause、**M** 靜音 / mute、**F2** CRT 濾鏡 / filter。暫停選單與主選單 `SETTINGS` 皆可調整音樂與音效音量。

## 啟動與 Web

安裝 Godot 4.7（開發環境為 4.7.2），在 Godot 開啟本資料夾的 `project.godot`，按 F5 執行專案，或執行 `godot --path .`。執行 `./tools/run_tests.sh` 可跑 14 階段自動回歸測試（v1.2.1 共 **960 項通過、0 failures**）。

安裝對應 Godot Web 匯出範本後，執行：

```sh
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
python3 -m http.server 8765 --directory build/web
```

在瀏覽器開啟 `http://localhost:8765/`；網頁版使用單執行緒 WebGL 2 匯出，首次點擊或按鍵後啟用音訊。

## 素材與授權

美術、音樂、語音與遊戲命名為本專案原創；本作未使用 Riot 或 SNK 官方素材。`Metal Slug` 僅作為風格致敬的文字參考。專案以 [MIT License](LICENSE) 授權。

## JetBrains 與 AI 工作流

本作在 **JetBrains Rider** 中結合 **Junie** 採分階段規格驅動開發（Stage A–C 與 v1.0 → v1.2.1 迭代），並搭配自動化回歸測試（14 階段、960 項通過）與真實 Chrome WebGL 煙測驗證。`.idea/` 與 `.junie/` 保留於專案目錄作為工作流證明（本機 `workspace.xml` 等私人環境檔已透過 `.idea/.gitignore` 排除）；完整案例請見 [AI_SHOWCASE.md](AI_SHOWCASE.md)。

<a id="english"></a>
## English

Skyline Blitz is an original 2D pixel-art side-scrolling arcade shooter inspired by the pace of Metal Slug. Pick from three distinct agents with unique silhouettes and stats, drop into three acts, and face three original bosses: Deploy Server Tank, Cloud Carrier, and the multi-part Legacy Mainframe Mech with Overheat Phase 2.

- **1P SOLO, Local 2P CO-OP & ARCADE DEMO:** Play solo, share a keyboard in 2P co-op with symmetrical HUDs and revival rules, or jump into the 90-second playable **ARCADE DEMO** (and 25-second idle attract showcase), strictly isolated from the official leaderboard.
- **Arcade Menu & Modals:** Includes `HOW TO PLAY`, `LEADERBOARD`, and `SETTINGS` modals (separate BGM/SFX volume bars, mute toggle, and CRT filter toggle).
- **Developer-Themed Arsenal & Gags:** FOR, NEST, WHILE, and C++ Rail Cannon (multi-target electric arcs & `MEMORY LEAK!`), Py-Slug tank, Java dependency loading + `SYSTEM.GC()` bullet wipe, Kotlin multiplier, `GIT REVERT` rewind & co-op revive, `VIBE CODING!` drone overdrive, 10/20/30 combo milestones, overworked engineer POWs, and the Burnout Zombie coffee beam.
- **Endless Loop & Browser-Ready Audio/Visuals:** Endless `MISSION n+1` carry-over loop, esports rank badges, local leaderboard (persisted via IndexedDB on Web), five original heavy-metal tracks, twelve announcer lines, procedural boss armor rigs, and optional `F2` CRT scanlines.

See the bilingual control table above. Open `project.godot` with Godot 4.7 (developed with 4.7.2), run `./tools/run_tests.sh` for the 14-phase headless regression suite, or use the Web export and local server commands above. The Web preset is single-threaded; interact with the page to unlock audio. The project's art, music, voices, and naming are original, with no official Riot or SNK assets; Metal Slug is mentioned only as an inspiration. The project is available under the MIT License.

Developed in **JetBrains Rider** with **Junie** using staged, spec-driven iterations (Stages A–C and v1.0 → v1.2.1), backed by automated regression suites (14 phases, 960 passing checks, 0 failures) and real Chrome WebGL smoke testing. The `.idea/` and `.junie/` directories are retained as workflow evidence, with local IDE state excluded via `.idea/.gitignore`. See [AI_SHOWCASE.md](AI_SHOWCASE.md) for the full workflow case study.

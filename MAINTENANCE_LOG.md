# MAINTENANCE_LOG.md — Skyline Blitz

> 記錄原則：逆時間序，新紀錄永遠置頂，不改寫既有歷史紀錄。**驗證結果只寫實際執行過的結果；程式已寫但未實測、未重錄、未推送或未人工驗收的項目一律標明未驗證／待處理。**

---

## [2026-12-27] 最終交件前整合驗收與最小必要修正 v1.2.1（已完成隔離分支修正且驗證，未推送遠端／未提交 Devpost）

### 摘要
於隔離分支 `fix/v1.2-acceptance`（自 `feature/v1.2` `c49a5bf` 切出；`main` `665a0b3` 與 `feature/v1.2` `c49a5bf` 皆未改動）完成《Skyline Blitz》交件前整合驗收。針對盤點與實測截圖中發現的 P1／P2 真實缺陷完成 4 項最小可回退修正與 3 項針對性回歸斷言，並重新匯出單執行緒 WebGL 版 `dist/skyline-blitz-web-v1.2.1.zip`、完成 14 階段自動回歸與 Chrome WebGL 煙測，且已整理可直接送審的 Devpost 英文交件文案供 Jarvis 審閱。

### 新增與變更
- **程式最小修正（僅限 3 檔）**
  - [pause_menu.gd](scenes/ui/pause_menu.gd)：`[P1]` 修正 `ARCADE DEMO` 期間按 `K` → `R` 重開會帶着 `Game.demo_mode = true` 進入一般關卡，導致死亡／通關提早 return 的軟鎖缺陷；改為 `demo_mode` 時呼叫 `Game.start_demo(Game.demo_attract)`。
  - [main_menu.gd](scenes/ui/main_menu.gd)：`[P1/P2]` 修正 `SETTINGS` 彈窗 `_handle_settings_click()` 命中列座標（原 `46.0 + row * 30.0`）與繪製位置（`54.0 + row * 34.0`）不一致，導致滑鼠無法點到 `CRT FILTER` 列、且點 `MUTE AUDIO` 下緣會誤切 CRT 之缺陷。
  - [hud.gd](scenes/ui/hud.gd)：`[P2]` 新增 `_boss_bar_rect()`，使 `ARCADE DEMO` 模式下的 Boss 血條上移至 `y=290` 避開底部提示列與 DEMO 狀態條；並於 `_process()` 加上 `_callout_t <= 0.0` 條件，避免 `MISSION START` 等 banner 與大字 announcer callout 視覺重疊（保留 `is_banner_showing()` 與文字內容不相容破壞）。
- **回歸測試補強（2 檔，+3 checks）**
  - [test_phase13.gd](tests/test_phase13.gd)：新增 `SETTINGS` 滑鼠點擊第 3 列 `CRT FILTER` 切換斷言（含視窗縮放比例換算）。
  - [test_phase14.gd](tests/test_phase14.gd)：新增 `ARCADE DEMO` Segment 5 Boss 血條下緣 `< 318.0` 檢查，以及暫停按 `R` 正確重啟 `Game.SCENE_DEMO` 且維持 `demo_mode = true` 檢查。
- **文件與交件資產**
  - [README.md](README.md)：更新中英文說明至 v1.2.1（補齊 `ARCADE DEMO`、彈窗選單、`AgentGear`、連殺里程碑等），並移除內部交接提醒句，說明 `.idea/.gitignore` 已排除本機 `workspace.xml`。
  - [DEVPOST_SUBMISSION.md](docs/submission/DEVPOST_SUBMISSION.md)：補齊完整 Devpost 英文欄位（Title、Tagline、Track/Bonus、Built With、Links、Inspiration、What It Does、How We Built It、Challenges、Accomplishments、What We Learned、What's Next、Bonus AI Workflow Story、Gallery 檢查清單）。
  - 新增本文件 `MAINTENANCE_LOG.md`。
  - 新增 [dist/skyline-blitz-web-v1.2.1.zip](dist/skyline-blitz-web-v1.2.1.zip)（保留原 `dist/skyline-blitz-web-v1.2.zip` 與 `dist/film/*` 未覆蓋）。
- **刻意未動邊界**
  - 未執行 `git push`、未改動 `main`／`feature/v1.2`、未對外發布或提交 Devpost。
  - 未暫存或刪除未追蹤目錄 `.junie/plans/.idea/`。
  - 未修改 `export_presets.cfg`、遊戲數值平衡、關卡、角色或語音素材。

### 驗證結果（本輪實際執行）
- **基線回歸（修正前，branch `feature/v1.2` `c49a5bf`）**：`./tools/run_tests.sh` 14 階段全過（**957 ok checks、0 failures**，耗時 1m54s）；`dist/skyline-blitz-web-v1.2.zip` SHA-256 與 `dist/submission_pack_v1.2/` 一致且 9 檔與 `build/web/` 位元組一致；Chrome WebGL 煙測 `ok: true`、`bombs 10→9`、`audio suspended→running`、`exceptions: []`（13s）。
- **修正後完整回歸（branch `fix/v1.2-acceptance`）**：`./tools/run_tests.sh` 14 階段全過（exit code `0`，**960 ok checks、0 failures**，耗時 1m54s）：
  - Phase 1: 107 / Phase 2: 65 / Phase 3: 56 / Phase 4: 106 / Phase 5: 122 / Phase 6: 75 / Phase 7: 61
  - Phase 8: 125 / Phase 9: 68 / Phase 10: 62 / Phase 11: 39 / Phase 12: 22 / Phase 13: **27** (+1) / Phase 14: **25** (+2)
- **WebGL 單執行緒匯出與煙測（v1.2.1）**：
  - `godot --headless --path . --export-release "Web" build/web/index.html` 成功（exit code `0`）。
  - `dist/skyline-blitz-web-v1.2.1.zip`：**24,224,964 bytes**（9 個根目錄檔案，`index.html` 位於根目錄）。
  - 獨立 `/tmp`（非永久路徑，測完已清除）解壓並以 Python HTTP server + Headless Chrome CDP 執行 `tools/web/smoke_test.mjs`：`ok: true`、`menuScene: "MainMenu"`、`bombsBefore: 10`、`bombsAfter: 9`、`resumedPaused: false`、`audioBefore: ["suspended"]`、`audioAfter: ["running"]`、`exceptions: []`、`logCount: 3`（耗時 13s）。
- **靜態與安全檢查**：
  - `git ls-files .idea .junie` 確認僅追蹤 6 個 `.idea/` 安全檔與 `.junie/plans/skyline-blitz-core-upgrades.md`（未追蹤 `workspace.xml`）；`.junie/plans/.idea/` 僅含本機 Rider 設定且未納入 commit。
  - `git grep` 掃描追蹤檔無 API key／token／私鑰／密碼。
  - `mdls` 確認 `dist/film/Skyline-Blitz-v1.2.mp4` 為 `1920×1080`、H.264 / MPEG-4 AAC、長度 `141` 秒（2:21）；附英文字幕 `Skyline-Blitz.en.srt`。
  - 截圖人工目視檢視（`v12_menu`、`v12_menu_how_to_play`、`v12_menu_settings`、`v12_char_select`、`v12_hud_coop_stress`、`v12_boss_tank`、`v12_boss_carrier`、`v12_boss_mech_overheat`、`v12_crt_on`、`v12_web_pause`、`v12_demo_pyslug`）。
- **外部規則查核**：Cloud9 × JetBrains: Sky's the Limit Hackathon（Devpost）截止時間為 **2027-01-12 11:00 AM PST**，要求使用至少一項 JetBrains 工具（如 Rider / Junie）、公開開源 Repo + License、≤3 分鐘 Demo 影片與說明文件。

### 已知限制、未驗證項目與下一步
- **未驗證／未重做項目**：
  - 本輪未於真實使用者介面進行人工完整三關通關手感驗收與實際喇叭混音驗收。
  - 本輪未在修正後的 v1.2.1 執行完整 90 秒 WebM 重錄與 IndexedDB 跨頁重整重測（上述兩項證據沿用 v1.2 `VERIFICATION_REPORT_v1.2.md`，且 v1.2.1 未更動相關儲存／時間軸邏輯）。
  - 本機環境無 `ffprobe`，未以 FFmpeg 重新解碼檢查 `Skyline-Blitz-v1.2.mp4` 音訊響度與影格細節（已以 `mdls` 與影片抽幀讀取確認字幕／長度／畫面一致）。
  - 本機工具無法存取 Devpost 登入頁面（依使用者口述確認尚未提交 Devpost）。
- **已知輕微差異（P2/P3，不阻塞交件）**：
  - `dist/skyline-blitz-web-v1.2.1.zip` 較 v1.2 多約 3 MB（24.2 MB vs 21.2 MB），原因是 12/18–19 後 `dist/submission_pack*` 內生成的 `.png.import`/`.jpg.import` 被 `export_presets.cfg` 的 `all_resources` 一併打進 `index.pck`（因 `exclude_filter` 未排除 `dist/*`）。不影響 itch.io 上傳與執行；未來可在 `dist/` 放 `.gdignore` 或更新 `exclude_filter` 瘦身。
  - `dist/film/Skyline-Blitz-v1.2.mp4` 為 v1.2 錄製（字幕與旁白寫 957 項測試通過，v1.2.1 為 960 項，且畫面仍顯示修正前的 Demo Boss 血條位置），不影響整體功能展示；若 Jarvis 希望完全同步可日後重錄。
  - Godot 測試退出時仍有既知 `ObjectDB` 警告（既有報告已歸因至無頭 `AudioDriverDummy`，未抑制）。
  - GitHub 遠端 `origin/main` 目前仍停在 v1.0（`665a0b3`），**交件前須經 Jarvis 確認後再合併並推送最新分支**。
  - `v12_menu_how_to_play.png` 右欄 `2P CONTROLS` 字體偏紫但仍可讀；主選單 `v12_menu.png` 中 `ARCADE DEMO`／`SETTINGS` 背景文字線框尚屬清晰，可留作 P3 美化。
- **下一步（待 Jarvis 確認後執行）**：
  1. 確認是否合併 `fix/v1.2-acceptance` 至 `main` 並 push 至 GitHub。
  2. 上傳 `dist/skyline-blitz-web-v1.2.1.zip` 至 itch.io（HTML5、`1280×720`、Fullscreen）。
  3. 上傳 `dist/film/Skyline-Blitz-v1.2.mp4`（配 `Skyline-Blitz.en.srt`）至 YouTube（Public）。
  4. 補一張 **JetBrains Rider + Junie** 實拍截圖放進 Devpost Gallery，填入兩個連結並貼上 `DEVPOST_SUBMISSION.md` 送出。

---

## [2026-12-18] v1.2 封裝與瀏覽器實測報告（歷史紀錄，詳見專屬報告）
- 詳見 [docs/submission/VERIFICATION_REPORT_v1.2.md](docs/submission/VERIFICATION_REPORT_v1.2.md)。
- 既有 `feature/v1.2` (`c49a5bf`)：14 階段 957 ok checks、0 failures；實測 Web ZIP `dist/skyline-blitz-web-v1.2.zip`（21,191,750 bytes）；完成兩段無聲 WebGL 錄影與 Chrome 2P 通關及 IndexedDB 排行榜持久化實測。

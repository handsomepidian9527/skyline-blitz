# Skyline Blitz

**Cloud9 × JetBrains: Sky's the Limit Hackathon 2026 — Category 3: Event Mini Game**

繁體中文｜[English](#english)

## 遊戲介紹

《Skyline Blitz》是一款致敬《Metal Slug》街機節奏的原創 2D 像素風橫向射擊遊戲。選擇特務、空降戰場，穿越夕陽街區、夜間高架與紅色警戒核心，迎戰三場 Boss 戰：Deploy Server Tank、Cloud Carrier 與 Legacy Mainframe Mech。

- 1P 單人或 2P 同機合作；過關後查看電競段位與本機街機排行榜。
- FOR、NEST、WHILE、C++ 武器與 Python 戰車、Java 裝甲、Git Revert 等工程師主題道具。
- 爆肝過勞殭屍與等待救援的爆肝工程師 POW，搭配關卡彩蛋與連殺倍率。
- 五首原創重金屬背景音樂，以及 12 句街機播報語音。

## 操作方式 / Controls

| 動作 / Action | 1P | 2P |
|---|---|---|
| 移動、瞄準 / Move, aim | WASD（單人亦可用方向鍵 / arrows also work in solo） | 方向鍵 / Arrow keys |
| 跳躍 / Jump | Space | Ctrl 或 / or Numpad 0 |
| 射擊 / Shoot | J 或滑鼠左鍵 / or left mouse | Enter 或 / or Numpad 1 |
| BREAK 炸彈 / bomb | Q 或滑鼠右鍵 / or right mouse | Shift 或 / or Numpad 2 |
| AI 無人機技能 / drone | E | / 或 / or Numpad 3 |

選單確認 / Confirm: Enter；返回 / Back: Esc。快捷鍵 / Shortcuts: **K** 暫停 / pause、**M** 靜音 / mute、**F2** CRT 濾鏡 / filter。暫停選單可調整音樂與音效音量。

## 啟動與 Web

安裝 Godot 4.7（開發環境為 4.7.2），在 Godot 開啟本資料夾的 `project.godot`，按 F5 執行專案，或執行 `godot --path .`。執行 `./tools/run_tests.sh` 可跑自動測試。

安裝對應 Godot Web 匯出範本後，執行：

```sh
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
python3 -m http.server 8765 --directory build/web
```

在瀏覽器開啟 `http://localhost:8765/`；網頁版使用單執行緒匯出，首次點擊或按鍵後啟用音訊。

## 素材與授權

美術、音樂、語音與遊戲命名為本專案原創；本作未使用 Riot 或 SNK 官方素材。`Metal Slug` 僅作為風格致敬的文字參考。專案以 [MIT License](LICENSE) 授權。

## JetBrains 與 AI 工作流

依專案交接，Stage A–C 在 JetBrains Rider 中結合 Junie 實作與驗證。`.idea/` 與 `.junie/` 保留於專案目錄，包含工作環境設定與計畫；提交公開 Repo 前應檢查設定檔是否含有私人資訊。

<a id="english"></a>
## English

Skyline Blitz is an original pixel-art side-scrolling arcade shooter inspired by the pace of Metal Slug. Drop into three acts and face three bosses: Deploy Server Tank, Cloud Carrier, and Legacy Mainframe Mech. Play solo or local two-player co-op, collect programming-inspired weapons and power-ups, rescue overworked engineer POWs, and survive the overwork zombie transformation. The game features five original heavy-metal tracks and twelve arcade announcer lines.

See the bilingual control table above. Open `project.godot` with Godot 4.7 (developed with 4.7.2), or use the Web export and local server commands above. The Web preset is single-threaded; interact with the page to unlock audio. The project's art, music, voices and naming are original, with no official Riot or SNK assets; Metal Slug is mentioned only as an inspiration. The project is available under the MIT License.

According to the project handoff, Stages A–C were implemented and verified using Junie in JetBrains Rider. The `.idea/` and `.junie/` directories are retained in the project as workflow evidence; review their contents for private information before publishing a repository.

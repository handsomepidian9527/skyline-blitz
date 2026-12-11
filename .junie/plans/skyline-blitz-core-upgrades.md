---
sessionId: session-261210-134327-18te
---

# Requirements

### Overview & Goals
為《Skyline Blitz》（Godot 4.7、640×360 像素風街機射擊）依序完成三大升級：**Stage A** 畫面與手感精修、**Stage B** 三場 Boss 戰、**Stage C** 2P 合作與兩個新裝備。每個 Stage 結束都必須「舊測試＋新測試 100% 通過且無報錯」才進下一個 Stage，最後回報各階段測試結果與截圖。

### 已定案事項（依您的回覆）
- **1P 按鍵**：沿用現況（`A/D` 移動、`W` 仰射、`S` 蹲、`Space` 跳、`J` 射擊、`Q` 炸彈、`E` 大絕）。
- **2P 按鍵**：`←/→` 移動、`↑` 仰射、`↓` 蹲、`Numpad 0` 或 `Right Ctrl` 跳、`Enter`/`Numpad 1` 射擊、`Right Shift`/`Numpad 2` 炸彈、`/`/`Numpad 3` 大絕。
- **開場跳傘**：只在正常流程（選角 → 進關卡）觸發；直接實例化 `game_level.tscn` 的舊測試不受影響。
- **語音測試**：新增 `vo_cpp`、`vo_revert` 後，直接把舊測試的語音數量斷言由 9 改為 11。

### Scope
**In Scope**
- Stage A：美術精緻化、`F2` CRT 濾鏡、開場空降、4 座可破壞伺服器哨塔、HIT COMBO、TOP 3 框高、`INF`、`M` 靜音、暫停選單 BGM/SFX 音量條。
- Stage B：`DEPLOY SERVER TANK`、`CLOUD CARRIER`、重繪並多部位化的 `LEGACY MAINFRAME MECH`（含 OVERHEAT PHASE 2 與慢動作連環爆炸）。
- Stage C：`1P SOLO`/`2P CO-OP`、雙人選角、雙人 HUD、鏡頭與復活規則、`CPP` 軌道砲、`GIT REVERT` 道具、`vo_cpp`/`vo_revert` 語音接口。
- 每個 Stage 的新測試、全測試執行、截圖（`docs/screenshots/v5_*.png`）。

**Out of Scope**
- 正式語音檔替換與交件整理（保留給您）。
- 新關卡、線上連機、手把支援、排行榜分 1P/2P 榜。
- 修改 `.gitignore` 排除 `.idea/` 或 `.junie/`（明確不做）。

### Functional Requirements
**Stage A**
- A1 美術：地板鋼板有鉚釘、油漬、戰損；金屬平台有上緣高光與下緣陰影；爆炸為多層橘白火球＋厚煙＋飛散金屬碎片；玩家與敵人開火、受擊時有短暫加亮光暈。
- A2 CRT：`F2` 在任何畫面切換掃描線＋輕微暗角，預設關閉，狀態跨場景保留。
- A3 空降：正常進關時主角由畫面上方搭降落傘落地、收傘擺 Pose，期間不可操作且無敵，同時顯示 `MISSION 1 START!`；落地後才接原本的 ACT 1 橫幅。
- A4 哨塔：ACT 1 兩座、ACT 2 一座、ACT 3 一座。受擊噴火花；HP ≤ 50% 換龜裂外觀並持續冒黑煙；HP 歸零塌陷連爆，噴出 5–6 個積分小物（冰美式／甜甜圈／小黃鴨／乖乖包）與 2–3 個驚嚇逃跑的小兵。哨塔不擋路、不阻擋戰鬥區通關。
- A5 COMBO：距上次擊殺 3.5 秒內再擊殺即累加，≥2 時右上顯示彈跳放大的 `N HIT COMBO!`；擊殺分數倍率 2–4 連 ×1.2、5–9 連 ×1.5、10–19 連 ×2.0、20+ 連 ×3.0；逾時歸零。
- A6 UI：`TODAY'S TOP 3` 框加高 14 px；`ARMS` 手槍顯示 `INF`；`M` 一鍵靜音（暫停中也有效）；`K` 暫停選單新增 `BGM`、`SFX` 兩條 0–10 格音量條，`W/S` 選列、`A/D` 調整。

**Stage B**
- B1 `DEPLOY SERVER TANK`：ACT 1 最後戰鬥區清完雜兵後由右側衝入，履帶移動時噴火花；招式為「主砲拋物線砲彈（落點有地面警示）」與「前搖後短距衝撞」；擊破後起火連爆，之後才允許切換 ACT 2。
- B2 `CLOUD CARRIER`：ACT 2 最後戰鬥區清完雜兵後在上空盤旋登場；招式為「機腹斜向機槍掃射（先顯示斜向警示線）」與「連續空投降落傘 Bug（場上同時上限 4 隻）」。
- B3 `LEGACY MAINFRAME MECH`：重繪為佔右側近半螢幕的鉚釘工業機甲，有獨立血條。
  - 肩部飛彈艙：有獨立 HP，存活時發射追蹤小飛彈；打爆後停止發射並持續冒黑煙。
  - 胸口軟碟機副砲：有獨立 HP，存活時彈幕多一波；打爆後波數減少並炸出零件。
  - HP < 50% 進入 `OVERHEAT PHASE 2`：裝甲爆開、露出發紅脈動的 CPU 核心；改為高（蹲下可躲）／低（跳躍可躲）雷射交替掃射，每輪後有約 3 秒冷卻空窗（不攻擊、核心受傷加成）。
  - 擊破時慢動作連環爆炸，結束後還原時間流速並接回原本的過關流程。

**Stage C**
- C1 主選單可切換 `1P SOLO` / `2P CO-OP`；CO-OP 選角畫面有兩個游標，雙方各自確認後開始。
- C2 兩位玩家各自擁有血量、武器、彈藥與炸彈；HUD 左上為 1P、右上為 2P；SOLO 版面維持現況。
- C3 鏡頭跟隨領先的存活玩家；鏡頭左緣不會越過落後的存活玩家，領先者被擋在畫面右緣內。
- C4 敵人與敵彈鎖定最近的存活玩家；一人倒地不會 Game Over，兩人皆倒地才 Game Over；清完當前戰鬥區或隊友撿到 `GIT REVERT` 時，倒地者在隊友身旁以 2 格血復活並短暫無敵。
- C5 `CPP`：武器箱掉落，15 發，高速藍色直線貫穿砲、高傷害；每次擊發噴紅色 `MEMORY LEAK!` 字樣與紅色碎粒；拾取時播 `vo_cpp`。
- C6 `GIT REVERT`：POW 或隨機箱稀有掉落；拾取時畫面倒帶閃光、飄字 `git revert HEAD`、回 2 格血、清除周圍敵彈、播 `vo_revert`；CO-OP 且隊友倒地時立即復活隊友。

### Non-Functional Requirements
- 相容 Godot 4 Web 單執行緒匯出：不使用執行緒、`OS.execute`；Shader 可在 Compatibility 渲染器執行。
- SOLO 模式的既有行為與既有測試預期不變，僅下列三類舊斷言會隨需求更新並在回報中逐條列出：語音數量（9 → 11）、`ARMS` 手槍顯示字樣（→ `INF`）、因 Boss 重製而失效的 Boss 內部斷言。
- 既有圖集的單格尺寸維持不變，避免影響碰撞與既有 `*_frames.tres`。

# Technical Design

### 依據與限制
依您「不用再額外探索」的指示，本計畫沒有重新讀專案程式碼，而是根據本次工作階段先前的排查紀錄撰寫。紀錄保留了檔案清單、`tools/gen_level.py`、`pickup.gd`、`supply_crate.gd`、`explosive_barrel.gd` 的完整內容與搜尋結果；其餘檔案（`player.gd`、`hud.gd`、`game_state.gd`、`audio_manager.gd`、`boss_mech.gd`、`combat_zone.gd` 等）只留下「讀過」的紀錄而沒有內容。下文標 ⚠ 的項目是這些檔案的內部細節，實作時開檔即可確認，不影響整體設計。

### Current Implementation
- **Autoload**：`Game`（`autoload/game_state.gd`，`Game.add_score(points)` 回傳實得分數）、`AudioManager`（`autoload/audio_manager.gd`，`play_sfx`，語音與 BGM 清單 ⚠ 常數名為 `VOICE_LINES`／`BGM_KEYS`／`SFX_SPECS`）。
- **關卡**：`scenes/levels/game_level.tscn` 由 `tools/gen_level.py` 產生。地面 `y=310`，全長 9120。ACT 1 `x 0–3000`、ACT 2 `3000–5850`、ACT 3 `5850–9120`。戰鬥區 `ZONES=[1200,2400,3600,4800,6000,7200]`，各鎖鏡頭於 `[Z, Z+640]`；`BossZone` 在 8400（`boss_fight=true`）。
- **世界物件**：`scripts/world/combat_zone.gd`（`lock_center_x`、`camera_path`、`boss_fight`）、`scroll_camera.gd`（`target_path`、`level_right`、靜態 `ScrollCamera.is_on_screen`）、`act_director.gd`、`breakable_cover.gd`、`explosive_barrel.gd`。
- **可破壞物參考寫法**：`SupplyCrate`（`Layers.ENEMY` 碰撞層、不加入 `enemy` 群組，因此不擋戰鬥區也不吸自動瞄準）與 `ExplosiveBarrel`（`take_damage`、`OneShotFx.SMOKE` 冒煙、`Explosion.spawn` / `spawn_fx`、`HitSpark.spawn`、`FloatingText.spawn`、`ShellCasing.eject_custom`）。
- **掉落**：`Pickup`（`Kind` 列舉、`TEXTURES`、`WEAPON_RES`、`SCORE_ITEMS`、`LOOT`、`from_reward(id)`），由 `Player.collect(pickup)` 決定效果。
- **玩家**：`scenes/player/player.gd` 直接讀全域 `Input`（約 9 處，集中在 197–286 行與 742 行附近）。
- **敵人鎖定**：`get_first_node_in_group(&"player")` 共約 15 處，分布於 `enemy_base.gd`、`enemy_bug.gd`、`enemy_fog.gd`、`enemy_para.gd`、`enemy_shield.gd`、`enemy_turret.gd`、`enemy_bullet.gd`、`toxic_blob.gd`、`combat_zone.gd`、`hud.gd`、`training_dummy.gd`。
- **武器**：`weapon_data.gd`（`sprite_set` 決定主角圖集與拾取圖示）、`weapon_controller.gd`、`bullet.gd`（已支援貫穿 pierce）。
- **美術**：`scripts/art/*.gd`（`PixelPainter`、`WorldArt`、`FxArt`、`UnitArt`、`V4Art` 等）以程式繪圖，經 `tools/bake_art.gd`、`tools/bake_art_v4.gd` 烘焙成 `assets/sprites/**` 的 PNG 與 `*_frames.tres`。現成素材含 `glow_cyan.png`、`glow_white.png`、`para_canopy.png`、`hit_flash.gdshader`。
- **Boss**：`scripts/enemies/boss_mech.gd` ＋ `lane_warning.gd`，已有高／低彈道與警示；`tests/test_phase3.gd`（約 275–395 行）與 `tests/test_phase6.gd`（約 385–505 行）大量檢查其內部狀態。
- **測試**：`tests/test_phase1…7`，以 `tools/run_tests.sh` 執行；上次紀錄為 567 項全過，但該紀錄早於最近一次 HUD 修改，基準需重跑確認。`tests/test_phase7.gd` 約 77–89 行斷言語音為 9 條。
- **輸入設定**：由 `tools/setup_project.gd` 寫入 `project.godot`。

### Key Decisions
1. **中 Boss 掛在既有戰鬥區當「終場波」**，不新增戰鬥區。Tank 掛 `Zone2`（2400–3040，ACT 1 最後一區），Carrier 掛 `Zone4`（4800–5440，ACT 2 最後一區，本來就有三層平台，適合仰射走位）。理由：關卡沒有空的 640 px 區段，新增戰鬥區得平移整張地圖與所有依賴座標的測試。
2. **終極 Boss 採「保留舊介面、往外加」**：`BossMech` 既有成員與一階段招式名稱不動，副部位與二階段以新增節點與狀態實作，把舊 Boss 測試的改動降到最低。
3. **2P 以動作前綴路由**：1P 繼續用現有動作名；2P 用同名加 `p2_` 前綴的動作組，`Player` 以 `player_index` 決定前綴。SOLO 完全走原路徑。
4. **第二位玩家由 `game_level.gd` 在執行期生成**，不寫進 `game_level.tscn`，因此 `gen_level.py` 與 SOLO 測試不受影響。
5. **全域畫面特效集中到新 Autoload `ScreenFx`**（CRT、倒帶閃光、慢動作），`process_mode = ALWAYS`，選單與暫停時都能切換。
6. **CRT 為純疊加 Shader**（只依 `FRAGCOORD` 畫掃描線與暗角，不讀 screen texture），Web 上成本最低。預設關閉，以單一常數 `CRT_DEFAULT_ON` 控制；若展場想預設開啟，改這個常數即可。
7. **`CPP` 沿用 `while` 的主角持槍圖集**，不新畫 2 張主角圖集；`WeaponData` 新增可選的 `icon_id`（空值時退回 `sprite_set`）以顯示專屬拾取圖示。
8. **語音接口容錯**：`vo_cpp`、`vo_revert` 登記進語音清單，檔案不存在時改播現有合成音效佔位；日後把 `vo_cpp.ogg`、`vo_revert.ogg` 放進 `assets/audio/sfx/` 即生效，不需改程式。
9. **新測試沿用命名** `tests/test_phase8`（Stage A）、`test_phase9`（Stage B）、`test_phase10`（Stage C），讓 `tests/test_phase*.tscn` 能一併涵蓋。

### Proposed Changes
**Stage A**
- 美術：在 `world_art.gd` 加鉚釘、油漬、刮痕與平台高光陰影；在 `fx_art.gd` 把爆炸改為多層火球＋厚煙並新增金屬碎片貼圖與 `glow_orange.png`；重新烘焙。開火光暈加在 `weapon_controller.gd` 的擊發處，受擊光暈加在 `enemy_base.gd` 與 `player.gd` 的受傷處，皆為短暫加亮 Sprite。
- 空降：`char_select.gd` 開始任務時設定 `Game.intro_drop = true`；`game_level.gd` 在 `_ready` 讀取並清除旗標，為真才執行空降序列（玩家移到畫面上方、掛降落傘 Sprite、關閉操作、緩降、落地收傘、Pose、HUD 橫幅 `MISSION 1 START!`），結束後才放行 `ActDirector` 的 ACT 1 橫幅。
- 哨塔：新增 `ServerTower`，寫法比照 `SupplyCrate`；塌陷時用 `Pickup.from_reward` 產生積分小物並以新增的 `Pickup.launch(vel)` 給水平初速，另生成 `FleeingGrunt`（純演出、不進 `enemy` 群組、跑出畫面即釋放）。`gen_level.py` 新增 `tower()` 並放置於約 `x=1060、1880、3520、6740`（實作時微調避開平台與補給箱），再重新產生 `game_level.tscn`。
- COMBO：邏輯放 `Game`；`enemy_base.gd` 的死亡給分改走 `Game.add_kill_score`；`hud.gd` 監聽 `combo_changed` 顯示並做縮放彈跳。
- UI／音量：`main_menu.gd` 的 TOP 3 外框（⚠ 先前所見為 `Rect2(466, …)`）高度 +14；`hud.gd` 的 `ARMS` 值改 `INF`（⚠ 若 `pixel_font.gd` 缺 `I/N/F` 字形則補上）；`AudioManager` 新增音量與靜音介面（⚠ 若尚無獨立 `BGM`／`SFX` bus，於 `_ready` 以 `AudioServer.add_bus` 建立並把播放器導向）；`pause_menu.gd` 新增兩列音量條；`M`、`F2` 動作經 `setup_project.gd` 註冊。姓名輸入畫面啟用時忽略 `M` 熱鍵。

**Stage B**
- `combat_zone.gd` 新增「終場波」：指定的 Boss 子節點在其他敵人清空前保持休眠，清空後顯示 WARNING 並喚醒進場，Boss 死亡後才解鎖。`act_director.gd` 在 Tank 存活時延後 ACT 2 切換。
- `hud.gd` 的 Boss 血條泛化為可顯示任一 Boss 名稱與血量。
- `BossTank`：狀態機「進場 → 待機 → 砲擊 / 衝撞 → 死亡」。砲彈為新增的 `BossShell`（拋物線、落點警示、落地範圍傷害玩家）。
- `BossCarrier`：上空巡弋；斜向警示線（把 `lane_warning.gd` 泛化為可帶角度，或新增斜向版本）後沿線連發 `EnemyBullet`；空投沿用 `enemy_para.tscn`。
- `BossMech`：新圖集（一階段／過熱二階段）、兩個 `BossPart` 子節點、追蹤飛彈 `HomingMissile`（可被擊落、有限轉向與壽命）、二階段雷射沿用既有高／低彈道幾何與警示、冷卻空窗、死亡慢動作交給 `ScreenFx.slow_mo`。

**Stage C**
- `Game` 新增模式與 2P 角色；`main_menu.gd` 加模式列；`char_select.gd` 加第二游標與各自確認。
- `player.gd`：加 `player_index`、所有 `Input` 讀取改經 `_act()`、加倒地與復活、頭頂 `1P`/`2P` 標記。
- 所有 `get_first_node_in_group(&"player")` 改為 `Player.nearest_alive(from)`。
- `scroll_camera.gd`：改追蹤領先存活玩家並加落後者限制；`game_level.gd`：CO-OP 時生成 2P、監聽戰鬥區清空以復活、兩人皆倒才進 Game Over。
- `hud.gd`：CO-OP 時加右上 2P 面板，COMBO 移到其下方。
- `CPP`：`resources/weapons/cpp.tres`、藍色砲彈貼圖、`Pickup` 的 `TEXTURES`／`WEAPON_RES`／`LOOT` 加 `cpp`；擊發特效用 `FloatingText` 紅字加 `glitch_dot.gd` 紅色碎粒。
- `GIT REVERT`：`Pickup.Kind` 末端新增 `REVERT`（不改既有列舉值）、`from_reward(&"revert")`、`LOOT` 低權重；清彈沿用 `gc_wave.gd` 的清彈邏輯；`gen_level.py` 把頭目前的 `PrePowSnack` 改為 `revert`、`PreRand` 改為 `cpp`（總數不變）。

### Data Models / Contracts
```gdscript

# autoload/game_state.gd（新增）

enum Mode { SOLO, COOP }
var mode := Mode.SOLO
var p2_character            # 型別比照現有 1P 角色欄位
var intro_drop := false     # 選角開始任務時設 true，game_level 讀後清除
const COMBO_WINDOW := 3.5
var combo := 0
signal combo_changed(count: int, multiplier: float)
func register_kill() -> int             # 累加並重置計時，回傳目前連擊數
func combo_multiplier() -> float        # 1.0 / 1.2 / 1.5 / 2.0 / 3.0
func add_kill_score(points: int) -> int # register_kill 後以倍率呼叫 add_score

# autoload/audio_manager.gd（新增）

func set_bgm_volume(v: float) -> void   # 0.0–1.0
func set_sfx_volume(v: float) -> void
func toggle_mute() -> bool              # 回傳是否靜音

# 語音清單新增 &"vo_cpp"、&"vo_revert"（缺檔時播佔位音）

# autoload/screen_fx.gd（新 Autoload：ScreenFx）

func toggle_crt() -> bool
func rewind_flash(duration := 0.35) -> void
func slow_mo(scale := 0.3, real_seconds := 2.5) -> void  # 以不受 time_scale 影響的計時器還原

# scripts/world/server_tower.gd

class_name ServerTower extends StaticBody2D
signal destroyed
@export var max_hp := 24
func take_damage(amount: int, _source := Vector2.INF) -> bool

# scripts/pickups/pickup.gd（新增）

func launch(vel: Vector2) -> void       # 設定初速，供哨塔噴灑

# Kind 末端新增 REVERT；reward id 新增 &"cpp"、&"revert"

# scripts/enemies/boss_part.gd

class_name BossPart extends Area2D
signal destroyed(part_id: StringName)
@export var part_id: StringName         # &"missile_pod" / &"floppy_cannon"
@export var max_hp := 40
func take_damage(amount: int, _source := Vector2.INF) -> bool

# scenes/player/player.gd（新增）

@export var player_index := 0           # 0 = 1P, 1 = 2P
var downed := false
func _act(name: StringName) -> StringName   # 1P 回傳原名，2P 回傳 "p2_" + 原名
func revive(hp := 2) -> void
static func nearest_alive(from: Vector2) -> Player
```

### File Structure
```
autoload/
  screen_fx.gd                    新增（project.godot [autoload] 註冊）
  game_state.gd, audio_manager.gd 修改
assets/shaders/crt_scanlines.gdshader         新增
assets/sprites/world/tower_sheet.png, tower_frames.tres        新增（烘焙）
assets/sprites/units/boss_tank_*, boss_carrier_*, boss_* 新圖集 新增／重烘
assets/sprites/fx/glow_orange.png, cpp_bolt.png, 碎片貼圖       新增（烘焙）
assets/sprites/items/pickup_cpp.png, pickup_revert.png         新增（烘焙）
resources/weapons/cpp.tres                    新增
scenes/enemies/boss_tank.tscn, boss_carrier.tscn   新增；boss_mech.tscn 修改
scripts/art/boss_art.gd                       新增；world_art.gd, fx_art.gd, unit_art.gd, item_art.gd 修改
scripts/enemies/boss_tank.gd, boss_carrier.gd, boss_part.gd    新增；boss_mech.gd, enemy_base.gd, lane_warning.gd 及各敵人腳本修改
scripts/projectiles/boss_shell.gd, homing_missile.gd           新增
scripts/world/server_tower.gd                 新增；combat_zone.gd, scroll_camera.gd, act_director.gd 修改
scripts/effects/fleeing_grunt.gd              新增
scripts/pickups/pickup.gd, scripts/weapons/weapon_data.gd, weapon_controller.gd   修改
scenes/player/player.gd, scenes/levels/game_level.gd           修改
scenes/ui/hud.gd, main_menu.gd, char_select.gd, pause_menu.gd  修改
tools/bake_art.gd, bake_art_v4.gd, gen_level.py, setup_project.gd   修改
tests/test_phase8.gd/.tscn, test_phase9.gd/.tscn, test_phase10.gd/.tscn   新增
docs/screenshots/v5_*.png                     新增
```

### Architecture Diagram
```mermaid
graph LR
  Menu[main_menu / char_select] -->|mode, characters, intro_drop| Game
  Game -->|combo_changed| HUD
  Level[game_level] -->|spawns P2 in COOP| Players[Player x1-2]
  Players -->|_act prefix| Input
  Enemies -->|nearest_alive| Players
  Zone[CombatZone] -->|finale wave| MidBoss[BossTank / BossCarrier]
  Zone -->|cleared -> revive| Level
  Mech[BossMech] --> Parts[BossPart x2]
  Mech -->|slow_mo| ScreenFx
  Pickup -->|collect: CPP / REVERT| Players
  Players -->|rewind_flash| ScreenFx
  Players --> Audio[AudioManager]
  Camera[ScrollCamera] -->|leader + lagger clamp| Players
```

### Risks
- **舊 Boss 測試耦合內部狀態**：保留舊成員與一階段行為；確實因重製而失效的斷言才更新，並在回報列出原斷言與原因。
- **`Engine.time_scale` 外洩**：慢動作以不受 time_scale 影響的計時器還原，並在 `ScreenFx._exit_tree` 與 Boss 釋放時強制設回 1.0，避免拖慢後續測試。
- **`LOOT`／補給數量測試**：新增 `cpp`、`revert` 權重可能影響既有對掉落表的斷言；以替換既有補給而非新增的方式維持箱數與 POW 數。
- **1P 既有動作若同時綁了方向鍵或 `Enter`**：CO-OP 時會與 2P 衝突；⚠ 若有，CO-OP 下 1P 改用僅含 WASD 組的動作集。
- **`ARMS` 舊斷言**：先前搜尋顯示測試可能檢查 `~` 字樣，需改為 `INF`。
- **新 `class_name` 需重新匯入**：跑測試前先執行一次 headless 匯入，否則新類別在測試中找不到。
- **鍵盤鬼鍵**：同鍵盤雙人同時多鍵可能失效，Numpad 替代鍵可緩解，屬硬體限制。
- **關卡時長**：兩隻中 Boss 會拉長流程，HP 與招式間隔皆做成 `@export` 便於調整（目標每隻約 25–35 秒）。

# Testing

### Validation Approach
- 動工前先跑一次 `tools/run_tests.sh` 取得基準（上次紀錄 567 項全過，但早於最近的 HUD 修改）。
- 每個交付步驟結束都跑全部 `tests/test_phase*.tscn`；Stage A、B、C 各自的最後一步是關卡：必須全數通過且輸出無 `ERROR`／`SCRIPT ERROR`，才進下一個 Stage。
- 新測試沿用既有測試檔的寫法（直接實例化場景、呼叫方法、推進影格後檢查狀態），不依賴真實鍵盤時序。
- 確認 `tools/run_tests.sh` 會跑到新的 `test_phase8/9/10`（若清單寫死則補上）。
- 每個 Stage 關卡時以既有測試的截圖方式輸出 `docs/screenshots/v5_*.png`。
- 若本機有 Web 匯出範本，Stage C 結束後匯出並執行 `tools/web/smoke_test.mjs`；若沒有，回報中明講未驗證 Web 實機。

### Key Scenarios
**Stage A（`tests/test_phase8`）**
- `ScreenFx.toggle_crt()` 切換後疊加層 `visible` 正確翻轉，換場景後狀態保留。
- `Game.intro_drop = true` 進關：玩家起始在畫面上方、`controls_enabled` 為假、橫幅含 `MISSION 1 START!`；落地後恢復操作。旗標為假時玩家直接站在 `(90, 310)`。
- `ServerTower`：受擊扣血；HP ≤ 50% 切到龜裂影格；HP 歸零發出 `destroyed`、產生 ≥5 個 `Kind.SCORE` 拾取物與 ≥2 個 `FleeingGrunt`，且節點被釋放。產生的關卡中有 4 座哨塔，且都不在 `enemy` 群組。
- COMBO：連續 `register_kill()` 3 次 → `combo == 3`、倍率 1.2；推進 3.6 秒 → 歸零；`add_kill_score(100)` 在 5 連時實得 150（以當下無其他倍率為前提）；HUD 文字含 `3 HIT COMBO!`。
- UI：TOP 3 框高比原值多 14；手槍時 `ARMS` 顯示 `INF`；`toggle_mute()` 使主 bus 靜音並可還原；`set_bgm_volume(0.5)`／`set_sfx_volume(0.2)` 反映到對應 bus；暫停選單含 `BGM`、`SFX` 兩列且可調整。
- 重新烘焙後的既有圖集單格尺寸與原本一致。

**Stage B（`tests/test_phase9`）**
- `Zone2`、`Zone4` 在雜兵清空前中 Boss 休眠；清空後進場；Boss 死亡後戰鬥區才解鎖。
- `BossTank`：砲擊產生 `BossShell` 且軌跡先升後降；衝撞有前搖且位移有上限；死亡後 ACT 2 才可切換。
- `BossCarrier`：掃射前先出現警示線，之後才產生子彈；空投產生 `EnemyPara`，場上數量不超過 4。
- `BossMech`：兩個 `BossPart` 可獨立受傷；飛彈艙毀後不再產生 `HomingMissile`；副砲毀後彈幕波數減少；HP < 50% 進入二階段且只觸發一次；高雷射時蹲下不受傷、低雷射時跳起不受傷；冷卻空窗期間不產生攻擊；死亡後 `Engine.time_scale` 回到 1.0 並進入過關流程。

**Stage C（`tests/test_phase10`）**
- `p2_*` 動作皆已註冊且綁定為定案鍵位；`Player._act()` 對 1P／2P 回傳正確動作名。
- SOLO：場上 1 位玩家、HUD 無 2P 面板。CO-OP：2 位玩家、HUD 有兩個面板，各自反映血量與武器。
- 模擬 `p2_*` 動作只移動 2P，1P 不動，反之亦然。
- `Player.nearest_alive()` 回傳較近者，並略過倒地者。
- 鏡頭跟隨領先者；落後者不會落在鏡頭左緣之外。
- 一人倒地不進 Game Over；戰鬥區清空後倒地者以 2 格血復活；兩人皆倒地才進 Game Over。
- `CPP`：彈藥 15、子彈可貫穿多個目標、擊發產生 `MEMORY LEAK!` 飄字；`Pickup.from_reward(&"cpp")` 為武器類。
- `GIT REVERT`：回 2 格血（不超過上限）、範圍內敵彈被清除、出現 `git revert HEAD` 飄字；CO-OP 隊友倒地時立即復活。
- `AudioManager` 語音清單為 11 條；`vo_cpp`、`vo_revert` 缺檔時播放不報錯。

### Edge Cases
- 空降期間受擊不扣血；暫停再繼續後空降序列正常完成。
- 哨塔在畫面外不可被擊中（比照 `ExplosiveBarrel.can_be_hit`）。
- 暫停期間 COMBO 計時不流逝。
- 姓名輸入畫面按 `M` 不觸發靜音。
- 副部位已毀後再受擊回傳 `false`；二階段變形過場期間 Boss 不受傷。
- 慢動作中重開或離開關卡，`time_scale` 仍回到 1.0。
- CO-OP 一人倒地時鏡頭只跟存活者；滿血撿 `GIT REVERT` 仍會清彈。
- SOLO 撿 `GIT REVERT` 不會嘗試復活不存在的隊友。

### Test Changes
- 新增 `tests/test_phase8`、`test_phase9`、`test_phase10`（各含 `.gd` 與 `.tscn`）。
- 更新 `tests/test_phase7.gd` 的語音數量斷言 9 → 11（已獲同意）。
- 更新檢查 `ARMS` 手槍字樣的舊斷言為 `INF`（需求直接造成）。
- `tests/test_phase3.gd`、`test_phase6.gd` 的 Boss 斷言以不改為原則；若因重製必須調整，逐條列在 Stage B 回報。
- 不會為了過關而刪除或跳過任何既有測試。

# Delivery Steps

### ✓ Step 1: Stage A-1：美術精緻化、CRT 濾鏡與動態光暈
畫面呈現 Neo-Geo 風細節，`F2` 可切換 CRT 掃描線，開火與受擊有光暈。

- 先跑 `tools/run_tests.sh` 記錄基準結果（確認最近 HUD 修改後仍全過）。
- `scripts/art/world_art.gd`：地板加鉚釘、油漬、戰損；平台加上緣高光與下緣陰影。
- `scripts/art/fx_art.gd`：爆炸改為多層橘白火球＋厚煙，新增金屬碎片貼圖與 `glow_orange.png`。
- 更新 `tools/bake_art.gd`／`tools/bake_art_v4.gd` 並重新烘焙；既有圖集單格尺寸維持不變。
- `weapon_controller.gd` 擊發處、`enemy_base.gd` 與 `player.gd` 受傷處加入短暫加亮光暈。
- 新增 `autoload/screen_fx.gd`（`ScreenFx`，`process_mode = ALWAYS`）與 `assets/shaders/crt_scanlines.gdshader`（純疊加、不讀 screen texture），在 `project.godot` 註冊 Autoload。
- 經 `tools/setup_project.gd` 註冊 `F2` 動作，預設關閉並跨場景保留狀態。
- 建立 `tests/test_phase8.gd/.tscn`，加入 CRT 切換與圖集尺寸檢查；跑全部測試。

### ✓ Step 2: Stage A-2：開場降落傘空降與可破壞伺服器哨塔
正常進關時主角空降並顯示 `MISSION 1 START!`，關卡沿途有 4 座三段式可破壞哨塔。

- `Game` 新增 `intro_drop` 旗標；`char_select.gd` 開始任務時設為真。
- `game_level.gd`：`_ready` 讀取並清除旗標，為真才執行空降序列（關閉操作、無敵、緩降、收傘、Pose、橫幅），結束後才放行 ACT 1 橫幅。
- 降落傘圖以 `para_canopy.png` 為基礎在美術腳本產生主角配色版。
- 新增 `scripts/world/server_tower.gd`（`ServerTower`），比照 `SupplyCrate` 使用 `Layers.ENEMY` 且不進 `enemy` 群組；實作火花、半血龜裂冒煙、塌陷連爆三段。
- `Pickup` 新增 `launch(vel)`；哨塔塌陷時噴出 5–6 個積分小物。
- 新增 `scripts/effects/fleeing_grunt.gd`（純演出逃兵，出畫面即釋放）。
- 烘焙 `tower_sheet.png` 與 `tower_frames.tres`（完好／龜裂／殘骸）。
- `tools/gen_level.py` 新增 `tower()`，於約 `x=1060、1880、3520、6740` 放置並重新產生 `game_level.tscn`。
- 在 `tests/test_phase8` 補上空降（旗標真／假兩種）與哨塔三段、掉落、不擋戰鬥區的檢查；跑全部測試。

### ✓ Step 3: Stage A-3：HIT COMBO、UI 精修、音量控制與 Stage A 關卡
連殺系統、`INF`、TOP 3 框高、`M` 靜音與暫停選單音量條完成，Stage A 全測試通過。

- `Game`：新增 `register_kill()`、`combo_multiplier()`、`add_kill_score()`、`combo_changed`，計時 3.5 秒且暫停時不流逝。
- `enemy_base.gd` 的死亡給分改走 `Game.add_kill_score`。
- `hud.gd`：右上顯示彈跳放大的 `N HIT COMBO!`；`ARMS` 手槍改顯示 `INF`（必要時在 `pixel_font.gd` 補字形）。
- `main_menu.gd`：`TODAY'S TOP 3` 外框高度加 14 px。
- `AudioManager`：新增 `set_bgm_volume`、`set_sfx_volume`、`toggle_mute`（必要時建立 `BGM`／`SFX` bus）；`M` 動作在暫停中也有效，姓名輸入時忽略。
- `pause_menu.gd`：新增 `BGM`、`SFX` 兩列 0–10 格音量條（`W/S` 選列、`A/D` 調整）。
- 在 `tests/test_phase8` 補上 COMBO、UI、音量檢查；把舊測試的 `ARMS` 手槍字樣斷言改為 `INF`。
- **Stage A 關卡**：跑全部 `tests/test_phase*.tscn`，確認 100% 通過且無報錯，輸出 `docs/screenshots/v5_a_*.png`，記錄結果後才進 Stage B。

### ✓ Step 4: Stage B-1：中 Boss 框架、DEPLOY SERVER TANK 與 CLOUD CARRIER
ACT 1 與 ACT 2 的最後戰鬥區各有一隻可完整對戰的中 Boss。

- `combat_zone.gd`：新增「終場波」，指定 Boss 在雜兵清空前休眠，清空後 WARNING 並進場，Boss 死亡才解鎖。
- `act_director.gd`：Tank 存活時延後 ACT 2 切換。
- `hud.gd`：Boss 血條泛化為可顯示任一 Boss 名稱與血量。
- 新增 `scripts/art/boss_art.gd` 並烘焙 Tank 與 Carrier 圖集。
- 新增 `scripts/enemies/boss_tank.gd`、`scenes/enemies/boss_tank.tscn`：履帶火花、拋物線砲擊（新增 `scripts/projectiles/boss_shell.gd`，含落點警示）、前搖後短距衝撞、起火連爆死亡。
- 新增 `scripts/enemies/boss_carrier.gd`、`scenes/enemies/boss_carrier.tscn`：上空巡弋、斜向警示線後機槍掃射、連續空投 `enemy_para.tscn`（場上上限 4）。
- `lane_warning.gd` 泛化為可帶角度（或新增斜向版本）。
- `tools/gen_level.py`：把 Tank 掛到 `Zone2`、Carrier 掛到 `Zone4`，重新產生關卡。
- 建立 `tests/test_phase9.gd/.tscn`，加入終場波流程與兩隻中 Boss 招式檢查；跑全部測試。

### ✓ Step 5: Stage B-2：LEGACY MAINFRAME MECH 重製與 Stage B 關卡
終極 Boss 為佔右側近半螢幕的多部位機甲，具二階段與慢動作擊破演出，Stage B 全測試通過。

- 在 `boss_art.gd`／`unit_art.gd` 重繪機甲圖集（一階段與過熱二階段，含發紅 CPU 核心）並烘焙，更新 `boss_mech.tscn`。
- 新增 `scripts/enemies/boss_part.gd`（`BossPart`），在 `BossMech` 掛上肩部飛彈艙與胸口軟碟機副砲。
- 新增 `scripts/projectiles/homing_missile.gd`；飛彈艙存活時發射，毀後停止並持續冒黑煙。
- 副砲存活時彈幕多一波，毀後波數減少並炸出零件。
- `boss_mech.gd`：HP < 50% 觸發一次 `OVERHEAT PHASE 2`（過場期間無敵、裝甲爆開、換圖集、橫幅）。
- 二階段招式：高／低雷射交替掃射（沿用既有高低彈道幾何與警示），每輪後約 3 秒冷卻空窗且核心受傷加成。
- `ScreenFx.slow_mo()`：擊破時慢動作連環爆炸，保證還原 `Engine.time_scale` 後接回原過關流程。
- 保留 `BossMech` 既有成員與一階段行為；`test_phase3`／`test_phase6` 若有必須調整的斷言，逐條記錄原因。
- 在 `tests/test_phase9` 補上副部位、二階段、雷射安全縫隙、冷卻空窗、`time_scale` 還原檢查。
- **Stage B 關卡**：跑全部 `tests/test_phase*.tscn`，確認 100% 通過且無報錯，輸出 `docs/screenshots/v5_b_*.png`，記錄結果後才進 Stage C。

### ✓ Step 6: Stage C-1：2P CO-OP 雙人合作模式
主選單可選 `1P SOLO`／`2P CO-OP`，兩人可用各自鍵位同機合作通關。

- `tools/setup_project.gd`：註冊 `p2_*` 動作組（`←/→`、`↑`、`↓`、`Numpad 0`／`Right Ctrl`、`Enter`／`Numpad 1`、`Right Shift`／`Numpad 2`、`/`／`Numpad 3`）。
- `Game`：新增 `Mode { SOLO, COOP }`、`mode`、`p2_character`。
- `main_menu.gd`：新增模式切換列；`char_select.gd`：CO-OP 時顯示第二游標，雙方各自確認後開始。
- `player.gd`：新增 `player_index`、`_act()`，把所有 `Input` 讀取改走 `_act()`；新增倒地狀態、`revive()`、頭頂 `1P`／`2P` 標記；新增靜態 `nearest_alive()`。
- 把各敵人、敵彈、`combat_zone.gd`、`hud.gd` 中的 `get_first_node_in_group(&"player")` 改為 `Player.nearest_alive()`。
- `game_level.gd`：CO-OP 時生成 2P（含空降）；戰鬥區清空時復活倒地者；兩人皆倒地才進 Game Over。
- `scroll_camera.gd`：跟隨領先存活玩家，鏡頭左緣不越過落後者，領先者限制在畫面右緣內。
- `hud.gd`：CO-OP 時加右上 2P 面板（血量、武器），COMBO 移至其下；SOLO 版面不變。
- 若 1P 既有動作綁了方向鍵或 `Enter`，CO-OP 下改用僅含 WASD 組的動作集。
- 建立 `tests/test_phase10.gd/.tscn`，加入鍵位、輸入隔離、鏡頭、復活、Game Over 條件與 HUD 檢查；跑全部測試。

### ✓ Step 7: Stage C-2：CPP 軌道砲、GIT REVERT、語音接口與最終回報
兩個新裝備可取得並生效，全部測試通過，並交付各階段測試結果與截圖。

- `weapon_data.gd` 新增可選 `icon_id`；新增 `resources/weapons/cpp.tres`（15 發、高傷害、高速、貫穿，沿用 `while` 主角圖集）。
- 烘焙 `cpp_bolt.png`、`pickup_cpp.png`、`pickup_revert.png`。
- `weapon_controller.gd`：`CPP` 擊發時產生紅色 `MEMORY LEAK!` 飄字與紅色碎粒。
- `pickup.gd`：`TEXTURES`／`WEAPON_RES`／`LOOT` 加 `cpp`；`Kind` 末端新增 `REVERT`，`from_reward(&"revert")`，`LOOT` 低權重。
- `player.gd` 的 `collect()`：`GIT REVERT` 回 2 格血、沿用 `gc_wave.gd` 邏輯清除周圍敵彈、飄字 `git revert HEAD`、`ScreenFx.rewind_flash()`、CO-OP 時復活倒地隊友。
- `AudioManager`：語音清單加入 `vo_cpp`、`vo_revert`，缺檔時播佔位音；拾取時播放。
- `tools/gen_level.py`：`PreRand` 改為 `cpp`、`PrePowSnack` 改為 `revert`，重新產生關卡。
- 把 `tests/test_phase7.gd` 的語音數量斷言改為 11；在 `tests/test_phase10` 補上兩個裝備與語音接口檢查。
- **Stage C 關卡**：跑全部 `tests/test_phase*.tscn`，確認 100% 通過且無報錯，輸出 `docs/screenshots/v5_c_*.png`；本機有匯出範本時再跑 Web 匯出與 `tools/web/smoke_test.mjs`。
- 以繁體中文回報：三個 Stage 各自的測試數與結果、被更新的舊斷言清單與原因、截圖路徑、未驗證項目；確認未把 `.idea/`、`.junie/` 加入 `.gitignore`。
# 外部美術匯入 / External artwork

將素材放入本目錄後執行（需要 Godot 4.7）：

```sh
godot --headless --path . -s tools/bake_colab_art.gd
godot --headless --editor --path . --import
```

工具會先驗證全部素材的尺寸，再烘焙到 `assets/`，Web 版不依賴 `docs/`。Boss 圖使用現有四個檔名；可選素材如下：

| 檔名 | 尺寸 | 接入位置 |
|---|---|---|
| `bg_act1_sunset.png`、`bg_act2_night.png`、`bg_act3_red_alert.png` | 各 640×360 | 各篇章天空層；原遠景／中景保留 |
| `server_tower.png` | 64×112 | 塔身，圖片底邊對齊地面 |
| `py_slug_tank.png` | 128×96 | 戰車車體，圖片底邊對齊地面；獨立砲塔保留 |

可選塔與戰車圖為單張靜態畫面，沿用原有碰撞、狀態與砲塔；塔的損壞狀態會生成焦黑版本。未提供可選圖時使用程式繪製素材。若尺寸不符，工具會報錯並停止，避免把錯誤比例的圖片寫進遊戲。執行舊的全量烘焙工具後，請再執行上述指令恢復此版的共用場景素材。

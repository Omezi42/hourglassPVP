# 4.4 画面の見かた(GameDesign.md 20章)

| クラス | 責務 |
|---|---|
| `ScreenGuideEntries`(`scripts/ui/screen_guide_entries.gd`, static) | 項目の表(光らせる場所の名前・見出し・説明)。**9章で決めた表示の約束を引き写す**だけの場所で、新しい取り決めを作らない |
| `ScreenGuideScreen`(`scripts/ui/screen_guide_screen.gd`, `LearnPager`) | 盤面(`GuideBoard`)と、見出し・説明・板・項目の字。送り方は遊び方と同じ土台(4.2節) |

**盤面は、止めた本物の対局画面(`GuideBoard`)。**部品を並べ直した説明図を持つと、対局画面の配置を替えるたびに直すことになるため。
局面は `GuideScene.whole()` が `MatchState` へ流し込み、時計とCPUは動かさない。

- **光らせる場所は表に座標を持たず、本物の部品から読む**(`GuideBoard._region(key)`)。座標を別の表に書くと、配置を変えたときに黙ってずれる
- **寄るのは `SubViewport.canvas_transform` で行う。**対局画面の配置には触らない。字は `oversampling_override` で寄ったあとの細かさに焼く
- 暗幕は、光らせる矩形を抜いた1枚(`PaintedShape`)。動くあいだだけ描き直す
- 予測の数字と「反転」のボタンは、その項目のときだけ駒を選んだ姿にして出す(`_pose_for()`)

合格基準は `tools/tests/rule_ui_audit.gd` が遊び方と一緒に見る。

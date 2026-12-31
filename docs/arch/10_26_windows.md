# 10.26 窓(GameDesign.md 9章「共通のレイアウト規約」)

いまの画面へ必ず戻る小さな用事(確認・絞り込み・設定・お知らせ・受け取り)は、どれも `SandWindow` を継ぐ。
画面(`SandScreen`)ではないため、`Main` は出し入れを知らない。

## 土台

`SandWindow`(`scripts/ui/window/sand_window.gd`)。奥から 夜の色 → 黒い板 → 手前の砂(`SandScene` の `bare`。
姿は `resources/sand_poses/window.tres` / `window_portrait.tres`)→ 砂粒。砂の絵は全部の窓で1枚を使い回す(static)。

| 継いだ側が使うもの | 中身 |
|---|---|
| `_init()` | `super()` のあとで `title`(見出し)と `wide`(横の画面での板の幅)を決める |
| `_fill()` | 中身を `body` へ足す。開くとき・縦横が変わったとき・`refill()` で、前の中身を捨てて呼び直す |
| `rise()` / `close()` / `dismiss()` | 立ち上げる / 沈める / 板の外・Esc・「閉じる」・下へ払って閉じる(取りやめの処理がある窓は `dismiss()` を上書きする)。沈み終えたら `closed` |
| `can_leave()` | いま `dismiss()` で閉じられるか。閉じさせない窓と、通信の途中で閉じさせない窓が上書きする |
| `set_go(字, 処理, 添え字)` / `allow_go()` / `warn_go()` | 右下の砂色の1手(`SandGo`)/ 押せるかと理由 / 取り返せない1手(赤い字) |
| `set_side(字, 処理)` / `hide_close()` | 左下の控えの1手 / 「閉じる」を出さない |
| `say()` / `pair()` / `words()` / `gap()` | 文 / 左に見出し・右に選ぶ物の1行 / 語から1つを選ぶ並び / すき間 |
| `px()` / `unit` / `room()` / `spare()` | 横の基準の長さを今の向きへ(縦は1.4倍)/ 中身を置ける幅 / 中身を送らずに置ける背丈 |

- **長さは横の基準で書き、縦は `unit` 倍にする。**`scale` で拡大しないため、字も線もにじまない
- `spare()` は、`set_go()` と `set_side()` を済ませてから読む(下の帯の高さで変わる)
- `_pad()`・`_foot`・`_go`・`_sides` は土台が使う名前。継いだ側で同じ名前の変数を作らない
- **板を下へ引く操作は `WindowPull`(`scripts/ui/window/window_pull.gd`)が持つ。**どの窓にも土台が1つ付ける。`_input()` で受けるのは、
  札やボタンの上から引き始めても動かせるようにするため。引き始めたら `NOTIFICATION_SCROLL_BEGIN` で押しかけのボタンを取り消す。
  重なった窓では、手前の窓だけが受ける。離したら `dismiss()` を呼び、`close()` は引いた高さと速さから沈める
- **離すと閉じる合図(`tell_leave()`)は、いつも見出しの右に出す。**「閉じる」を出していない窓では、そのときだけ同じ場所へ砂色の字を出す。
  字は、「やめる」のある窓なら「やめる」、右下の1手しか無い窓(前のシーズンの成績・はじめの7日)なら「閉じる」
  (足元の「やめる」は、離すと閉じる所まで引いた時点で必ず砂の下に入るため)
- 閉じ始めに `mouse_behavior_recursive` を切り、沈むのを待たずに下の画面を押せるようにする

## 中身の部品(`scripts/ui/window/`)

| クラス | 責務 |
|---|---|
| `SandDrift` | 手前の砂。押す操作は砂のある所だけで受ける。絵は尾根より上まで透明に広がり、板の下の語とボタンに重なるため |
| `SandNote` | 折り返す文。`line_box` を渡すと1行の箱の中央へ書く。`heading` で明朝 |
| `SandChoice` | 並んだ語から1つを選ぶ。1行の高さ `row()`(横40・縦72)いっぱいを押せる。ほかの部品も1行の高さはここから取る |
| `SandRow` | 押せる1行(名前・説明・右にカードの器か「›」)。CPUの強さ・プリセット・覚える・テーマの日 |
| `ClaimRow` | 受け取れる1行(名前・説明・進みの溝・報酬・「受け取る」)。ミッションとプレゼント |
| `CardGrid` / `PickCard` | 手札と同じ札の升目。触れると読む札 / 読める大きさのまま選べる札 |
| `ReadCard` | 読む大きさの札1枚 |
| `SandDial` / `SandField` / `CostPicks` / `LinkMark` / `DayHeaps` | 音量の溝 / 入力欄の見た目 / コストの菱形 / 公式の窓口 / 7日の砂の山 |

## 窓の一覧

`ConfirmModal`(確認と知らせ)・`SettingsPanel`・`VolumeWindow`・`LearnMenu`・`CardDeckFilter`・`CardPresetPicker`・`CardDeckSharePanel`・`CraftModal`・
`DailyMissionPanel`・`NoticeBoardPanel`・`WelcomeDaysPanel`・`ShopSetPreview`・`AccountCredentialDialog`・`CardCpuDifficultyPicker`・
`CreditsWindow`・`LicenseWindow`・`WordWindow`・`DemoWindow`(図鑑)・`CardCpuSettingsPanel`・`WaitingCpuPrompt`・`CardSeasonCeremonyPanel`・`CardPileViewer`。

- どれも `.tscn` を持たず、使う画面が `new()` して最後の子に置く
- `CreditsWindow`(素材の作者)は `SettingsPanel` の、`LicenseWindow`(全文)は `CreditsWindow` の子として上に重ねる。
  Godot と部品の全文は `Engine.get_license_text()` / `get_copyright_info()` / `get_license_info()` から出す(版を上げても古くならない)。
  書体の全文は `assets/fonts/LICENSE_*.txt` を読む。リソースではないため `export_presets.cfg` の `include_filter` と
  `tools/ensure_export_filters.py` に載せ、pck に入ったかを `tools/verify_web_pck.gd` が確かめる。
  部品の全文は550段落を超えるため、読み進めたぶんだけ作る(一度に作ると、開くときに画面が止まる)。素材を足したら `assets/CREDITS.md` と `CreditsWindow` の両方へ書く
- `WaitingCpuPrompt` と、取りやめられない `CardPileViewer.open_choice()` は、`dismiss()` で閉じない
- `CardPileViewer.open_choice()` は、候補が少なければ `PickCard`、多ければ `CardGrid` で並べる

合格基準(押せる高さ・字の大きさ・重なり・砂に隠れないこと・下の語とボタンが遮られずに押せること・閉じること・下へ引いて閉じる/戻ること)は `tools/tests/window_ui_audit.gd` が、窓ごとに縦横で測る。対局ログも、名前の長いカードを並べて同じ基準で測る。

# 4.2 ルール画面(GameDesign.md 16章)

| クラス | 責務 |
|---|---|
| `LearnPager`(`scripts/ui/learn/learn_pager.gd`, `SandScreen`) | 1ページずつ送って読む画面の土台(遊び方と画面の見かた)。空の見出しと文、板「次へ」「前へ」、手前の砂の字、右上の行き来の字、横に引く操作を持つ。継ぐ側は `_plan_of()`(座標の組)・`_words()`・`_heading(at)`・`_body(at)`・`_show_page()` と、引いている間の `_bring_beside()`・`_lean()`・`_change_over()`(ページが替わった瞬間)・`_let_go()` を答える |
| `PagePull`(`scripts/ui/learn/page_pull.gd`) | 横に引いて隣のページへ送る手応え。指に付いた割合 `share`(-1〜1)・離したら送られる向き `tells()`・送り終えた知らせ `turned(way)` を出す。描くのは持ち主 |
| `FingerPace`(`scripts/ui/finger_pace.gd`) | 離したときの指の速さ。1コマの動きのむらを、実時間でならす。`PagePull` と `WindowPull`(10.26節)が使う |
| `RuleScreen`(`scripts/ui/rule_screen.gd`, `LearnPager`) | 遊び方。見本(`LessonStage`)と「もう一度見る」、盤面と言葉のページで日を沈める動き |
| `RulePages`(`scripts/ui/rule_pages.gd`, static) | 遊び方の中身。章・見出し・文・見本の種類を Dictionary の配列として1箇所へ持つ |
| `LessonStage`(`scripts/ui/learn/lesson_stage.gd`, Control) | 1ページぶんの見本。`show_page(page, lively)` が前の見本を砂へ沈めてから次を立て、`Act` ごとの手を1度だけ指す。`replay()` で見直す。引いている間は `prepare(page)` で砂の下に立てておき、`sink(gone)` で沈み具合を決める |
| `FoeHpDisc`(`scripts/ui/learn/foe_hp_disc.gd`, Control) | 「勝ち方」で日の中に書く相手のHP。`take(damage)` で数え下がり、0で「あなたの勝利」を出す。日の動きに付いていく |
| `MatchPane`(`scripts/ui/match_pane.gd`, Control) | 本物の `CardMatchScreen` を `SubViewport` で枠へ映す土台。能力の実演(`CardEffectPreview`)と `GuideBoard` が継ぐ。見えていないあいだは描かない |
| `GuideBoard`(`scripts/ui/learn/guide_board.gd`, `MatchPane`) | 止めた盤面。`show_part(scene, key, moving)` で、選んだ所だけを明るく残して寄る(4.4節) |
| `GuideScene`(`scripts/ui/learn/guide_scene.gd`) | 止めて見せる局面のデータ(画面の見かた・コイン) |
| `SandSwipe`(`scripts/ui/sand/sand_swipe.gd`) | 横に払って送る操作。`feed(event)` が送る向き(-1 / 0 / 1)を返す。戦績(10.7節)が使う。ホイールの1目盛りだけを読む `notch(event)` は `LearnPager` も使う |
| `LearnMenu`(`scripts/ui/learn_menu.gd`, Control) | ホームのルールブック(メニューの左隣)から開く窓(10.26節)。誘導対局・遊び方・画面の見かた・キーワード辞書の入口だけを持つ(GameDesign.md 9章) |

**見本は `CardView` / `SandStage` / `CardTile` / `CardInstance` をそのまま使う。**専用の描画を1つも書かないことが要件で、
教材用の絵を別に持つと対局画面と食い違った時点で誤った予習になる(GameDesign.md 16章)。数字も `CardInstance` の
`tick()` / `flip()` / `take_damage()` を通すので、対局のルールとずれない。

- **拡大して立てる器は、字と絵を拡大後の細かさで焼く**(`CardView.sharpness()`、`CardArtLayer._pixels()`)。`scale` だけを上げると、数字と名前がぼける
- **手は待つたびに世代(`_generation`)を確かめる。**ページを送ったあとに、前のページの続きが動かないようにするため
- **引いている間の隣のページは、2つ目の `LessonStage` に組む。**送り終えたら2つの役を入れ替えるので、立ち直しのコマが挟まらない
- **次のページは、読んでいる間に先に組んで一度描いておく**(`LearnPager._on_ahead()`)。文の折り方を選ぶ計算と、対局画面を初めて作るのが重く、
  引き始めの指が引っかかるため。折った行は `_fold()` が控える
- **「勝ち方」の1体は、日へ飛び込んで相手のHPを減らす**(`LessonStage._win()`)。攻撃のたびに `tick()` で砂を落とし、7+8+9 = 24 でちょうど0になる。
  飛び込む道の途中は空なので、轍は地平より下にだけ残す(`LessonStage.Land`)
- **引いている間は、次の手を指すのを待つ**(`LessonStage.hold()`)。戻ったら続きから動き、送られたら世代が替わって終わる
- **`GuideBoard` は対局画面を作るのを1コマ後ろへずらす**(`call_deferred`)。画面が切り替わる知らせの最中は、木へ部品を足せない

**行き来の道は `Main._trail` が持つ**(GameDesign.md 16章「覚える画面どうしの行き来」)。`_step_into(screen, opener)` が
いまの画面を積んで開き、`_step_back()` が1つ戻す。移る先が道の途中にあれば、開き直さずそこまで戻る。ホームか選ぶ画面を出した時点で空にする。

合格基準は `tools/tests/rule_ui_audit.gd`(全ページの字と板・砂の字・横に引く操作とホイール・最後の板・見本が終わったときの体力と攻撃力・相手のHP)、
行き来は `tools/tests/learn_path_smoke.gd`(`Main` を丸ごと起こす)が見る。

**`LearnMenu` は `HomeScreen._ready()` がコードで生成する**(`scenes/home_screen.tscn` を書き換えずに済ませるため)。
これは v5.0 の画面が `.tscn` を持たないのと同じ流儀。

**初回起動の判定は `UiState`(`scripts/logic/ui_state.gd`、`user://ui_state.json`)が持つ。**
`CardDeckSave` 等と同じ「Autoloadを使わずstaticで持つ」流儀。`home_seen` が偽のままタイトルを押されたら、
`Main` はホームを出さずに誘導対局を始める(GameDesign.md 18章)。`home_seen` はホームを表示した時点(`Main._show_only()`)で立てるため、
誘導対局の途中でブラウザを閉じた人は次の起動でも誘導対局から始まる。`tutorial_done` は締めのひと言まで
進んだ時点(`FunnelService.TUTORIAL_CLEAR` と同じ所)で立て、「1局遊んで覚える」の入口を下げる判定に使う。

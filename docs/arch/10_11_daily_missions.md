# 10.11 デイリーミッション(GameDesign.md 23章)

| クラス | 責務 |
|---|---|
| `DailyMissionData`(`scripts/data/daily_mission_data.gd`, static) | 課題の表(id・数え方・目標・文言・報酬)と数え方の enum(`Metric`) |
| `DailyMissionService`(`scripts/net/daily_mission_service.gd`, static) | 日付判定・進捗・受取。`user://daily_missions.json` へ**アカウント(uid)ごとに**貯め、`players/{uid}` と同期する(10.23節) |
| `DailyMissionPanel`(`scripts/ui/daily_mission_panel.gd`) | 確認と受取のモーダル。ホーム画面が最初に開いたときだけ作る |

**課題は Resource ではなくコードの表で持つ。**カード(`.tres`)と違って Inspector から
編集する余地が無く、`Metric` とコードが1対1で対応する。1件足すのは `all()` へ1行足すだけ。
**`Metric` の並びは保存データではない**(進捗は課題の id をキーに持つ)。

**進捗は `MatchState` のシグナルだけで数える。**`DailyMissionService.watch(state, my_side)` を
`_begin_state()` から張り、`unit_flipped` と `flip_right_used`(使った側 `actor_side` で数える)/ `spell_cast` / `unit_played` / `attack_performed` と、
落砂のために足した **`trigger_fired(side, trigger)`** を数える。`trigger_fired` は
`MatchState._fire()`(効果の解決を1箇所へ通す私設のヘルパ)が、**効果を持つ駒のときだけ**出す。
呼び出し側へ数える処理を配ると、トリガーを足すたびに書き漏らす。

**数えたぶんは終局まで書かない**(`commit()`)。6手に満たない対局は数えないため、
対局中に書き込むと取り消せない。書くのは `CardMatchOutcome.finish()` の1箇所で、
**戦績(`MatchStats`)と同じ行に並べる**。リプレイ再生は `_interactive` が false で
`watch()` を張らない。パズルは `finish()` へ到達しないため数えない。

**受取だけは通信を要する**(`AccountService.grant()`)。残高はアカウントにあり、
手元で受取済みにすると権利だけが消える(ショップと同じ扱い。10.8節)。

## はじめの7日(GameDesign.md 23章)

| クラス | 責務 |
|---|---|
| `WelcomeDays`(`scripts/net/welcome_days.gd`, static) | 日ごとの受け取るもの(`reward_text(day)` / `gold_for(day)`。2日目のテーマは `offers_theme(day)` / `theme_choices()`。選べるのは `THEME_PACK_ID` の弾の `set_ids` のうち、`gift_counts()` が空でないもの)・今日受け取れるか(`can_claim_today()`)・受取(`claim()`。テーマの日は公開済みのレジェンド以外を `card_counts` で上限まで書く)。受け取った日数と最後に受け取った日(日本時間)は `players/{uid}` の `welcome_days` / `welcome_last_date` に持つ |
| `WelcomeOffer`(`scripts/ui/welcome_offer.gd`) | 今日のぶんがまだなら、持ち主の画面へ `WelcomeDaysPanel` を重ねる。ホームと `GateScreen` が1つずつ持つ。ホームは出すたび、関門は1局から戻って越えた動き(`GateField.settled()`)が済んだときに `offer()` を呼ぶ |
| `DayHeaps`(`scripts/ui/window/day_heaps.gd`) | 7つの日の砂の山と、各日の報酬の字 |
| `WelcomeDaysPanel`(`scripts/ui/welcome_days_panel.gd`) | 受取の窓(10.26節)。`WelcomeOffer` が開く。2日目は `SandRow` でテーマを並べて選ばせ、`ShopSetPreview` で中身を見せる |

**受取は `players/{uid}` への1回の `commit()`(`updateTime` の前提条件付き)で、日数・日付・砂金(2日目は選んだテーマのレジェンド以外のカードの `card_counts`)をまとめて書く。**
選んだテーマを読み直した時点で、そのテーマのレジェンド以外のカードを全て2枚持っていれば、砂金(100)に替える。
`AccountService.grant()` と別に書くと、片方だけ通ったときに権利か砂金のどちらかが消える。
競合したら読み直して、今日のぶんがもう書かれていれば何もしない(2つのタブで同時に押した場合)。
7日目のアイコンは `AccountService.unlock_icon()`(既に持っていれば何もしない)。
日付の境目は `DailyMissionService.today()`(日本時間)を使う。
CPU戦の結果パネルの1行は `WelcomeDays.tomorrow_line()` が返し、空文字なら出さない。
初日の予告は `CardMatchOutcome.tomorrow_mission_line()`(`UiState.first_play_date()` が今日のときだけ。控えが無ければ空)が返し、`DailyMissionService.tomorrow_preview()`(`_pick(tomorrow())` の先頭)から組む。
`CardMatchOutcome.finish()` が上の行に続けて結果パネルの文字列へ足す(行の数は `CardMatchResult.LINE_COUNT`)。

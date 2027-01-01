# 10.15 ソロモード(関門・今週の主)

GameDesign.md 27章の実装方針。**「誰に・どの強さで・どのデッキで挑むか」を `SoloChallenge` 1つにまとめ、
対局そのものは既存の CPU 戦の経路(`_begin_state()`)へ薄い上書きを重ねる。**画面・対局・自動対局の測定が同じ1つを読むため。

## データと規則

| クラス | 責務 |
|---|---|
| `SoloGateData`(`scripts/data/solo_gate_data.gd`, Resource) | 関門・主1つぶん。関門は `data/solo_gates/{id}.tres`、主は `data/solo_bosses/{id}.tres`。1つ足すのは `.tres` 1個 |
| `SoloGateLibrary`(`scripts/logic/solo_gate_library.gd`, static) | 関門(`all_gates()`)と主(`all_bosses()`)を `order` 順に返す。`find_by_id()` はどちらも引く。`contested()` は今週の主に出る主 |
| `SoloChallenge`(`scripts/logic/solo_challenge.gd`, RefCounted) | 1局ぶんの挑戦。相手(`gate`)・強さ(`level`)・相手の作戦・自分のデッキ・今週の主の週(`week`。関門の画面からなら空)・手加減の有無。相手の名前とCPUの思考レベルもここから引く |
| `SoloBattleRules`(`scripts/logic/solo_battle_rules.gd`, RefCounted) | `SoloChallenge` を画面を持たない `MatchState` へ当てる。双方の山札(`own_deck()` / `foe_deck()`)、特殊ルール・初期盤面・HP(`apply()`)、特殊勝利条件の監視と残りの数 |
| `SoloRewards`(`scripts/logic/solo_rewards.gd`, static) | 初めての報酬の砂金と、節目の限定カード・アイコンの表 |
| `SoloProgress`(`scripts/logic/solo_progress.gd`, static) | 越えた関門と強さ・倒した主・節目・今週の主の自己最高。`user://solo_progress.json` にアカウントごとに持ち、`players/{uid}` と同期する(10.23節) |
| `GameWeek`(`scripts/logic/game_week.gd`, static) | 週のid(日本時間の月曜の日付 `YYYY-MM-DD`)と通し番号。今週のランク勝利数(10.16節)と共用 |
| `WeeklyBoss`(`scripts/logic/weekly_boss.gd`, static) | 週から主と作戦を決め、競う数字の並びを決める |
| `WeeklyBossBoard`(`scripts/net/weekly_boss_board.gd`, static) | 今週の主の順位表の送信と上位20人の読み込み |

### `SoloGateData`

| フィールド | 型 | 内容 |
|---|---|---|
| `id` / `display_name` / `description` | String | 一意識別子・名前・1〜2行の説明(板・対局中の札・負けたときの結果に出す) |
| `order` | int | 並び順。関門は画面の左から、主は現れる順 |
| `vessel` | String | 画面に立つ器(`HourglassForms` のキー) |
| `cpu_deck` | String | 相手の作戦(`CardCpuDecks` のid)。自分のデッキの写しを使うものは空 |
| `opens_at` | int | 主が現れるのに要る、越えた関門の数。関門は0 |
| `contest` | enum `Contest` | 今週の主で競う数字。`NONE`(今週の主に出ない)/ `FEW_TURNS` / `MUCH_HP` |
| `own_board_units` / `foe_board_units` | Array[String] | 初期盤面。`"id:体力:攻撃力"`(`PuzzleStageData` と同じ表現)。空なら空の盤面 |
| `win_condition` | enum `WinCondition` | `HP_ZERO`(既定)/ `SURVIVE_TURNS` / `DESTROY_ALL_ENEMY_UNITS` / `WIN_WITHIN_TURNS`。`.tres` が整数で持つため末尾へ足す |
| `survive_turns` | int | `SURVIVE_TURNS` の目標、`WIN_WITHIN_TURNS` の期限(`MatchState.turn_count`、両者の手番の通し数) |
| `sand_drop_count` / `flip_disabled` / `clash_damage_multiplier` | int / bool / int | 同名の `MatchState` の上書き用プロパティへ渡す(既定は 1 / false / 1) |
| `foe_hp_bonus` | int | 対局開始時に相手のHPへ足す(負の値もある) |
| `foe_uses_player_deck` | bool | 相手が自分のデッキの写しを使う(鏡写し・鏡の主) |
| `foe_quick` | bool | 相手の山札の砂時計へ疾走と初期攻撃力+2を足す(急ぎの主。元から疾走を持つものは除く)。共有の `CardData` は書き換えず、当てるカードだけ `duplicate()` する |
| `flip_rights` | int | 0以外なら双方の反転権をこの回数にする(反転の応酬) |

**`MatchState` の上書き用プロパティは3つ**(`sand_drop_count` / `flip_disabled` / `clash_damage_multiplier`)。
既定値のままなら他の全モードを一切変えない。盤面の上書きは新しいAPIを作らず、`board` を直接差し替える(4.2節と同じ)。

**特殊勝利条件は `MatchState` 本体を変えず、外側の監視(`SoloBattleRules`)で判定する。**`SURVIVE_TURNS` は `turn_started` で目標を超えた
自分の手番に相手を投了させ、`WIN_WITHIN_TURNS` は期限を超えた相手の手番に自分を投了させ、`DESTROY_ALL_ENEMY_UNITS` は `unit_destroyed` のたびに
相手の場を数えて空なら投了させる。通常のHP0の決着はどちらでも生かしておく。

### `SoloProgress`

1アカウントぶん(未サインインは `"local"`)の項:

| キー | 内容 |
|---|---|
| `gates` | `{関門・主のid: 越えた強さ}`。関門は1〜3(初級〜上級)、主は1。越えていないものは持たない |
| `tried` | 関門・主・今週の主のどれかに挑んだことがある(「つぎはここ」用) |
| `last_gate` | 関門の画面で最後に選んでいたid |
| `milestones` | 受け取った節目のid。`SoloRewards.MILESTONES` の `id` は保存データに残るため変えない |
| `weekly_boss` | `{"week", "turns", "hp"}`。その週の自己最高(あれば、その週はもう倒している)。週が変わっていれば空として読む |

- `record_win(uid, challenge, turns, hp) -> SoloRewards.Earned` — 越えた強さと自己最高を更新し、初めての報酬の砂金・新しく届いた節目・自己最高を更新したかを返す
- 以前の版の項(`run` / `best_wins` / `clears` など)は読まず、消さずに残す
- 対局の途中で閉じた対局は何も保存しない(27章)

### 今週の主

- **主と作戦は週の通し番号 `n` から決める**: `contested()[n % 3]` と `CardCpuDecks.deck_ids()[n % 8]`。3と8は互いに素なので24週で全部の組が一回りする。乱数を使わないので、どの端末でも同じになる
- **順位は1つの数 `score` で並べる**: 競う数字を上の位、もう一方を下の位に詰める(`WeeklyBoss.score_of()`。手番は「少ないほど大きい」へ裏返す)。
  主ごとに並べ方が違っても、問い合わせと複合インデックスを1つで済ませるため
- 記録 `weekly_boss/{week}/entries/{uid}` = `{turns, hp, score, name, icon, updated_at}`。並びは `score` 降順 → `updated_at` 昇順(複合インデックスを `firestore.indexes.json` へ)。
  Firestoreのルールは本人のuidにだけ、範囲内の整数だけを書け、`score` が `turns` と `hp` から作れる2通りのどちらかと一致し、前の自分の記録より下がらないことを求める
  (値が実際の対局の結果と一致するかは検証しない。15章と同じ線引き)

## 対局(`CardMatchSolo`)

`_screen` 参照を持つ切り出し(4.0節)。`SoloMatchPlaque`(対局中の札)と `CardChallengeResult`(結果。10.12節と共用)も持つ。

- `start(challenge)` — `_begin_state()` へ `SoloBattleRules.own_deck()` / `foe_deck()` を渡し、直後(最初の手番の前)に `SoloBattleRules.apply()` を当ててから
  `CardMatchCpu.begin_mulligan()` を呼ぶ。`_reset_for_new_match()` は `close()` を呼ぶため、挑戦を先に控えて戻す(10.12節と同じ穴)
- `SoloBattleRules.apply()` は **`hp_changed` を出さない**(情報帯は `refresh()` が `state.hp` を直接読む。信号を出すと音とログが「被弾」と誤読する)
- `on_match_ended()` — 勝ちなら `SoloProgress.record_win()`、砂金と節目を渡し、今週の主なら順位表へ送って結果を出す。
  `CardMatchFinale` は `_solo.active()` のとき通常の戦績・リプレイを素通りする
- 初めての報酬の無い対局の砂金は `CurrencyRules.evaluate(MatchKind.CPU, …)` をそのまま使い、1日10戦の上限もCPU戦と合わせて数える。
  初めての報酬がある勝ちは `CurrencyRules.first_clear()` が額を決め、1日3勝ボーナスだけを足す。デイリーミッションは `DailyMissionService.commit()`
- 自分の手番の数は `ceil(turn_count / 2)`(先手は常にプレイヤーで、`turn_count` は両者の通し数のため)
- 結果の「もう一度」は同じ `SoloChallenge` で `start()` し直す。「関門へ」「デッキを替える」は対局画面を閉じて元の画面へ戻り、後者はそのままデッキ選択を開く

## 画面(`scripts/ui/gates/`)

2つの画面は `ChallengeScreen`(`SandScreen` を継ぐ。10.24節)に板・デッキ・戻るを持たせ、空に置く物だけを継いだ側が足す。

| クラス | 責務 |
|---|---|
| `ChallengeScreen` | 黒い板・使うデッキ・戻る・ヘッダーの右の1〜2行・主を倒すと届くものの1行(`_boss_prize()`)。`battle_requested(challenge)` / `deck_change_requested` を出す |
| `GateScreen` | 関門の画面。選んでいる関門と強さを持ち、`GateField` と板をそろえる。越えて戻ったときの演出の順番もここ。`prepare()` は、開く前に器の絵を頼む(10.19節)。演出で見せる差は、1度画面に出してから後のぶんだけ(タイトルの裏で先に組むため。4.0.6節)。ヘッダーの2行 `progress_lines()` は選ぶ画面も使う |
| `WeeklyBossScreen` | 今週の主の画面。主の器と `BossStandings` |
| `GateField` | 稜線に立つ15の器の並びと入力。押す・なぞる・乗る を1つの面で受け、選んだものを `chosen` で知らせる。並びの幅の計算(選んだものだけ広い)もここ |
| `GateStand` | 器1つ。埋もれ具合・大きさ・粒を1つの値で動かす。埋もれているあいだは砂の面の後ろの層、足が砂から離れたら手前の層へ移す(砂に埋もれた分を、砂の面そのものに隠させるため) |
| `ChallengePlank` | 黒い板と「挑む」(`SandGo`。押された砂は `ChallengeScreen` が渡す)、強さの3つ |
| `DeckRow` | 砂の上の使うデッキ。名前・「替える」・デッキの砂時計(`vessel_keys()`)。選ぶ画面(4.0.7節)と共用 |
| `BossStandings` | 今週の主の順位表 |
| `GateLights` | 関門の進み具合の粒(static)。ホームと選ぶ画面で共用 |

- 地形は `sand_poses/gates` と `weekly_boss`。稜線は手前の砂の面(`SandFront`)で、器は `SandView.ledge(i)`(i番目の面の手前・次の面の奥)に立てる。板は `SandView.buried()` へ置く(関門の面は横3・縦5で、番号では指せないため)
- 選んだ器の後ろへ日を動かすのは `SandLand.move_disc()`。動いた先は控えて、その画面の姿として使い続ける(`settle()` / `travel()` で元の位置へ戻さないため)
- 画面の切り替えは `SoloFlow`(`scripts/ui/solo_flow.gd`)が持つ(`Main` の行数の上限のため)。「挑む」は `DeckFlow.ready_then()` を通し、選び直したら `SoloChallenge.deck` だけを差し替えて始める(選んだ相手と強さを保つため)

## ソロモード限定カードの所有

**10.8.1節の所持数の仕組みをそのまま使う。**3枚は `set_id` = `solo_chime` / `solo_ward` / `solo_goad` の
1枚セットで、どの `PackDefinition` にも含めない(ガチャに入らず、ショップに並ばない)。到達で `unlock_card_set()` を呼ぶと2枚を持つ扱いになる
(通信できないときは `AccountStore.add_pending_unlock()` へ積み、次のサインインで流し直す)。CPUデッキにも入れない(`tools/tests/cpu_deck_tests.gd`)。

条件は `SoloRewards.MILESTONES` だけが持つ。画面に出す「次に届くカード」は `SoloProgress.next_card(uid, need)` で引く(`need` は `"gates"` か `"bosses"`。受け取り済みを飛ばす)。
未所有のときの案内文は `CardSetLibrary` の `description` に書き、条件と食い違わないことを `solo_mode_tests.gd` で確かめる。

## 検査と測定

- `tools/tests/solo_mode_tests.gd`: データの不変条件・特殊ルール・進み具合・報酬・週の回り方
- `tools/tests/solo_ui_audit.gd`(`check.sh`): 2つの画面を縦横で開き、押せるものの大きさ・文字の実寸・重なり・はみ出し・選ぶ操作を確かめる
- `tools/balance/run_solo_gates.gd`: 15の相手 × 3つの強さを、プリセットのデッキで自動対局する。特殊ルール・相手のHP・作戦を変えたら回し、`BalanceReport_v5.md` 14章を更新する

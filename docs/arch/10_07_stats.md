# 10.7 戦績(GameDesign.md 19章)

| クラス | 責務 |
|---|---|
| `MatchStats`(`scripts/logic/match_stats.gd`, static) | `user://match_stats.json` へ積み上げる。アカウント(uid)ごとに「種別別の通算 / デッキ別」を持つ |
| `CardStatsScreen`(`scripts/ui/card_stats_screen.gd`) | 戦績の画面。`SandScreen`(10.24節)。開くたびに `StatsRecord.of()` で数え直し、部品へ渡す。通算と種類別の数字は自分で描く。アカウント画面のヘッダーの「戦績」から開き、戻るとアカウント画面へ帰る |
| `StatsRecord`(`scripts/ui/stats/stats_record.gd`) | 画面に出す数字。`MatchStats` の記録へ、デッキの名前と頂に立つ砂時計(`lead_of()`)を引く。名前を引けない構築はここで1行に合算する(保存の形は指紋ごとのまま) |
| `StatsSun`(`scripts/ui/stats/stats_sun.gd`) | 勝率の日。砂の面は昇格の場面と同じ `disc_fill.gdshader`、数字の色は `disc_ink.gdshader` が同じ面の高さ(`disc_level.gdshaderinc`)から決める |
| `StatsDunes`(`scripts/ui/stats/stats_dunes.gd`) | デッキ別の砂丘。**地形の手前の砂の尾根そのものを勝率から作る**(`SandLand.set_crest()` / 盛り上がるあいだは `mold()`。10.24節)。1度に並べる数 `PER_PAGE` は尾根の点の上限(`SandScene.CRESTS`)から決まる。横へ送るときは、同じ姿への `SandLand.travel()` で画面の移り変わりと同じ動きになる |
| `CardMatchOutcome`(`scripts/ui/card_match_outcome.gd`) | 終局後の後始末(リプレイの保存・砂金の付与・戦績の記録。初めてのCPU戦の敗北かどうかを、戦績へ入れる前に `MatchStats.totals()` で見て `rules_hint` に残し、結果パネルの「ルール」への導線に使う)。`card_match_screen.gd` が1000行の上限に達したため切り出した |

**リプレイから集計しない。**リプレイは直近30件しか残らないため(GameDesign.md 12章)、
古い対局が消えるたびに通算の勝率が変わってしまう。終局のたびに1件足す積み上げ方式にして、
保持件数と切り離す。

**テストは `MatchStats.reset_for_test()` を通す。**以後の保存が無効になるため、
`user://` の実データを書き換えずに検証できる。

**カード別は記録しない**(GameDesign.md 19章)。Firestoreに前から残っている `stats_cards` は読まず、書き足しもしない。退避分の `card_ids` も読み捨てる。

## 10.7.0 戦績のFirestore同期(GameDesign.md 19章)

**別端末からログインしても同じ記録を続けて見られるようにする。**`MatchStats`自体は
Firestoreを一切知らないまま(ローカルの計算と保存だけを持つ)にし、同期は
`MatchStatsService`(`scripts/net/match_stats_service.gd`, static)へ切り出す。

| クラス | 責務 |
|---|---|
| `MatchStats.apply_delta()` | 1局ぶんの増分を任意のバケット(`{"kinds":, "decks":}`)へ適用する計算そのもの。ローカルの`record()`とFirestore同期の両方がこれを共有する |
| `MatchStats.replace_bucket()` / `bucket_snapshot()` | ローカルのバケットを丸ごと差し替える/取り出す(同期の押す・引くで使う) |
| `MatchStatsService.push()` | 1局ぶんをFirestoreへ増分する。`AccountService.grant()`と同じ「`updateTime`前提の`commit()`でread-modify-write、競合したら読み直して再試行」の流儀 |
| `MatchStatsService.sync_after_sign_in()` | サインイン直後、`players/{uid}`の`stats_kinds`/`stats_decks`でローカルを差し替え、退避してあった未送信分を送り直す |

- `players/{uid}`へ`stats_kinds`/`stats_decks`の2フィールドを持たせる。
  中身は`MatchStats`が今持つバケットの2要素(`kinds`/`decks`)とそのまま同じ形で、
  Firestoreのネストした`mapValue`(`FirestoreCodec`)がそのまま扱えるため変換は要らない
- **押すのは対局終了のたびに、`CardMatchOutcome.finish()`から`await`せずに呼ぶ**
  (砂金の付与と同じく、結果パネルの表示を通信で止めないため)。通信に失敗した・
  未サインインの場合は`AccountStore.add_pending_match()`(1局ぶんの増分を
  `{kind, won, turns, deck_code}`として積む配列。砂金の退避と同じ理由で
  CPU戦がオフラインでも成立するため必要)へ退避する
- **引くのは`AccountService.load_profile()`が読んだフィールドをそのまま渡す形**
  (`sync_after_sign_in()`は二重に通信しない)。ローカルを丸ごと差し替えたうえで、
  退避してあった増分をローカルへ重ねて適用し直してから改めて送信を試みる。
  **ローカルへ重ねるのを差し替えの直後に行う**のは、まだサーバーへ届いていない
  「この端末で遊んだ分」が、差し替えた瞬間だけ画面から消えて見えることを防ぐため
- **Firestore側の正当性検証は行わない**(既存方針。11章)。クライアントが計算した
  増分をそのまま信じる

---

## 10.7.1 プレイマット(GameDesign.md 9章・21章)

両者の砂丘へ敷く見た目の品。**画像ではなくコード描画**(`SandMat`)で作り、1件(`PlaymatLibrary.MATS`)が持つのは
布の地・帯・糸の色と模様の種類(`Weave`)だけにする(種類を足しても配布物が増えない)。

**既定は「なし」(`PlaymatLibrary.NONE_ID`)であり、何も敷かない。**
`DEFAULT_ID` はこの `NONE_ID` を指す。`MATS` には `"none"` を通常のマットと同じ形の
エントリとして持たせ(`display_name()` 等がそのまま動くように)、`SandMat` がこの id を弾いて何も描かない。
「砂の海」は `price` が `PRICE_STANDARD` で、他の品と同じくショップで買う。

- **布は平らに広げた面へ描き、置く台形へ写す**(`SandMat._onto()`)。台形は `CardMatchLayout.own_mat` / `foe_mat` が向きごとに持ち、
  広げた面の奥行きは台形から出す(`_flat()`。帯と織り柄の太さが縦と横で変わらないように)。縦では手前の角を画面の外へ出し、
  端の駒の名前と一言が左右の帯に掛からないようにする
- **`CardMatchStage` が両者の `SandMat` を持つ。**自分の布はくぼみの層(`floor_layer`)の直前、相手の布は手前の砂丘の後ろへ挟む
  (`SandScene.slip_behind_front()`)。手番の明るさは `tone()` で砂丘と同じ色を掛け、相手の布にはさらに `FOE_CLOTH` を掛けて暗くする
- **布の地の明るさは、上に載る字とのコントラストで決める。**名前(濃い字)と 7:1、一言と 4.4:1 を下回らせない。糸の模様は字の後ろを通るので薄くする(`THREAD_ALPHA`)
- ショップとアカウントの見本も同じ `SandMat.paint()` を通す
- **敷き替えは `CardMatchScreen._set_playmats()`**(私設)。このクラスは gdlint の
  公開メソッドの上限へ張り付いており、切り出した進行役は他の私設メンバも直に触っている
  - CPU戦 = 自分の設定 + `PlaymatLibrary.CPU_ID`
  - オンライン = 自分の設定 + `AccountService.fetch_profile()` の `playmat_id`
    (表示名・アイコン・称号と同じ経路)
  - **リプレイは既定**。`_reset_for_new_match()` が毎回既定へ戻し、
    対局へ入る側だけが敷き替える(棋譜はマットを記録しない)
- **値段は品ごとに違う**ため、`ShopCatalog.price()` は `id` を受け取る形にしてある
  (アイコン・エモートは品種で一律)

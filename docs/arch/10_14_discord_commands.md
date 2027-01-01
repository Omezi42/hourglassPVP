# 10.14 Discordスラッシュコマンド(GameDesign.md 26章)

| クラス/ファイル | 責務 |
|---|---|
| `tools/export_card_data_json.gd` | ヘッドレスで `CardLibrary` を読み、`functions/data/cards.json` へ書き出す。`/card` とショートの投稿文(10.20節)は `full_text`(札の全文。`CardWords.as_text()`)を読む |
| `tools/build_card_art.py` | カードの詳細の絵を `functions/data/card_art/{id}.webp`(1200×630)へ書き出す。下の2つを順に呼び、描くほうは4つに分けて同時に回す。引数にidを並べればそのカードだけ、無ければ全カード(約1分半。いまは無いカードの絵は消える)。文が収まらないカードがあれば止まる。**名前・数字・札の文・器の形・砂の色を変えたカードは書き出し直す**(絵に焼き込まれているため) |
| `tools/export_card_parts.gd` | 上が呼ぶ。器の絵(砂は攻撃力と体力の数字どおり)・砂術の紋章と、名前・数字・全文(`CardWords.paragraphs()`)・配色を書き出す。共有の画像の `export_share_art.gd`(10.21節)を継ぎ、違う所だけを替える |
| `functions/card_canvas.js`(Node.js) | 詳細の絵1枚を描く(`tools/draw_card_art.js` が呼ぶ)。空・砂丘・器・書体は共有の画像と同じ部品(`sand_scene.js`・`share_canvas.js`)。文の折り方はゲームの札(`CardFaceType`)と同じ式を書き写している |
| `tools/record_effect_video.gd` / `.tscn` | 図鑑と同じ実演(`CardEffectPreview`。本物の対局画面の切り抜き)を幅960pxで画面中央に置き、`cycle_finished` までの1周をPNG連番として書き出す。渡したidを1回の起動で続けて録る(起動の待ちを枚数ぶん払わないため)。**録る前に全段の局面を組んで `StillBaker` の焼き待ちを済ませる**(録り始めのコマがDiscordの静止画になり、手札の絵が抜けて見えるため)。切り抜く矩形と、カードごとの始まりと終わりのコマ番号をファイルへ書く。**ゲーム内の実演をそのまま録り、動画専用の描画を持たない** |
| `tools/discord/build_effect_video.sh` | 上記で録った連番を `ffmpeg`(H.264・30fps・CRF 23)でMP4へエンコードし `functions/data/effect_videos/{id}.mp4` へ書き出す(1本およそ100〜400KB)。引数にidを並べればそのカードだけ、無ければ全カード。`JOBS`(同時に動かすGodotの数)と `BATCH`(1回の起動で録る枚数)で分けて回す。録れなかったカードは前の動画を残し、`NG` と出して0以外で終わる。**Discordの紹介投稿に添える動画も同じファイルを使い、出力先を1か所にする** |
| `functions/discord_commands.js`(Node.js) | `/card` `/deck` `/link` `/profile` と `/link` のフォーム送信のハンドラ。`discordInteractions` から呼ばれる |
| `functions/.env` | `AUTH_WEB_API_KEY`(`data/firebase_config.tres` の `api_key` と同じ値)。`/link` がID/パスワードを確かめるのに使う。クライアントに埋め込んでいる公開の値なのでコミットしてよい。`FIREBASE_` で始まる名前は予約されていてデプロイが止まる |
| `functions/discord_deck_intro.js`(Node.js) | デッキ紹介(26章)のボタン・選択肢・コメントのフォームと、「ゲームに追加」のハンドラ。`discordInteractions` から `custom_id` で呼ばれる |
| `tools/discord/setup_deck_intro.py` | #デッキを紹介する を #デッキ紹介 と同じカテゴリーに作り、入口のボタンの投稿を置く(既にあれば書き換える)。チャンネルと投稿のidは `~/.hourglass_discord.json` へ残す |
| `functions/test/discord_deck_intro.test.js` | デッキ紹介の流れ(入口・選択肢・フォーム・2件の投稿・`deck_intros`・ゲームに追加)を偽のFirestoreと偽の `fetch` で確かめる。`node --test "functions/test/*.test.js"`(`functions/node_modules` が要る。worktreeでは `NODE_PATH` を本体の `functions/node_modules` へ向ける)。`firebase.json` の `functions.ignore` でデプロイから外す |
| `functions/deck_sheet_canvas.js`(Node.js) | `/deck` と #デッキ紹介 のデッキの画像を `@napi-rs/canvas` で描画する(10.21節「共有リンク」)。ゲーム内の `CardDeckSheet` とは別実装 |
| `functions/fonts/` | 同梱フォント。本文のゴシック(`assets/fonts/` のコピー)と、見出しの明朝(切り出す前の Zen Old Mincho Black)。`firebase.json` の `functions.source` が `functions` ディレクトリだけを見るため、`functions/` の外にあるファイルはデプロイされない |
| `functions/.gdignore` | `functions/data/` の画像をGodotのインポート対象から外す。**置き忘れると `.png.import` が大量に生成される**(実際に70個生成された)。4.1.6節の「実行時に読まないディレクトリには`.gdignore`を置く」の実例 |
| `announceCardSpotlight` | Cloud Scheduler(毎日正午12:00 JST)。カードスポットライトの自動投稿。候補は砂術を除いた砂時計で、選んだ1枚を `public_stats/card_spotlight`(`{card_id, date}`。`date` は投稿したJSTの日付 `YYYY-MM-DD`)へも書く |
| `CardSpotlight`(`scripts/net/card_spotlight.gd`, static) | ゲーム側でその日の1枚を読む。`public_stats` はサインイン無しで読める規則だが、`FirestoreClient` に合わせてサインインしてから読む。読めない・砂術・絵が無いときは null |
| `SpotlightMemory`(`scripts/logic/spotlight_memory.gd`, static) | 日の区切り(JSTの正午)と、読めた1枚の絵のキーの控え(`UiState`)。タイトルが通信の前に同じ色で出るために使う |
| `tools/discord/register_commands.py` | 4つのスラッシュコマンドをDiscordへ登録する(既存の `tools/discord/apply_permissions.py` と同じ、`~/.hourglass_discord.json` からBotトークンを読む流儀)。コマンドの追加・変更のたびに実行し直す。ギルドコマンドとして登録するため反映は即時 |


**運用**

- `functions/data/cards.json` は `tools/export_web.sh` がビルドのたびに更新する。**画像・実演動画はビルドに組み込まない**——
  実際にレンダリングしたピクセルを読むため `--headless` では動かず、通常起動が要る(11章)。カードを追加・変更したとき
  (`add-hourglass` Skill の手順)に手動で実行し直す。画像・動画・JSONはいずれもリポジトリへコミットする(秘匿情報ではない)
- **実演動画はカードごとに1本**(`effect_videos/{id}.mp4`)。`record_effect_video.gd` がそのカードの段すべてを通しで1周ぶん録る
- **`/deck` の画像だけはFunctions側(Node.js、`@napi-rs/canvas`)で都度描く**(組み合わせが無数で事前生成できない。
  `node-canvas` はCairo依存でCloud Functionsのビルドが不安定なため採らない)。ゲーム内の `CardDeckSheet` と見た目を合わせない
- **`/card` の画像・動画はjsDelivr経由でリポジトリから直接読む**(`https://cdn.jsdelivr.net/gh/Omezi42/hourglassPVP@main/functions/data/...`)。
  詳細画像はEmbedへ埋めるだけ。**実演動画はEmbedの画像欄で再生できないため、Functionsが読んで添付する**
  (`/card` は1枚に絞れたら defer を `/interactions/{id}/{token}/callback` へ送り、動画を読んで `@original` を書き換えてから
  HTTPを204で返す。**deferをHTTPの応答で返して後から追送すると応答後にCPUが絞られて10秒以上かかり、動画つきの返信を
  コールバックへ一度に送るとコールドスタートで3秒の期限を越えた**ため。動画を読めなければ動画なしで返す。
  正午のスポットライトもwebhookへ同じ本文を `multipart/form-data` で送る)。pushから数分〜数時間は古い版が返ることがある。`/deck` は生成したバイト列を
  `multipart/form-data` の `files[0]` として添付する
- **`functions/data/card_art` と `effect_videos` は `firebase.json` の `functions.ignore` でデプロイから外す**(関数は読まず
  jsDelivrが配るため。同梱すると約70MBが関数ごとのソース保管・ビルドイメージへ載り課金の元になる)。全関数は
  `setGlobalOptions({maxInstances: 2})` で同時インスタンス数を絞る(公開URLへの大量リクエスト対策)
- **`/deck` は3秒の応答期限を超えうるため deferred response**(type 5・`flags: 64`)を即座に返し、生成後に
  `PATCH /webhooks/{application_id}/{token}/messages/@original` で追送する。**`res.json()` の直後に `return` せず、
  追送(`sendDeckFollowup()`)の完了を `await` してからハンドラを終える**(応答送信後にCPUがスロットルされることがある)
- **Firestore**: `discord_links/{discord_user_id}`(`{uid}`。`/link` が上書き)/ `discord_link_attempts/{discord_user_id}`
  (`{window_start, failures}`。失敗回数の窓)/ `bot_spotlight_history/{card_id}`(`{last_shown}`。カードごとに1件で、
  抽選のたびに全件読んで30日以内を除く。範囲クエリは組まない)。`discord_links` `discord_link_attempts` はFunctionsだけが書く
- **`/link` はモーダル(応答type 9)を返し、送信(`MODAL_SUBMIT`、`custom_id: "link_modal"`)で確かめる。**
  IDを `FirebaseAuth._to_email()` と同じ `<小文字のid>@hourglass-arena.local` へ直し、`accounts:signInWithPassword` の
  `localId` をuidとして使う(`returnSecureToken: false`。トークンは要らない)。パスワードはログへ出さない
- 失敗(`INVALID_LOGIN_CREDENTIALS` 等)は `discord_link_attempts` へ数え、1時間に5回で打ち切る。成功したら消す
- `/profile` は `players/{uid}` と `match_records`(`player_a`/`player_b` の等価フィルタ)から直接読む。**19章の戦績(CPU戦込み)は
  ローカル保存のため出せない**
- **応答はすべて `flags: 64`(ephemeral)**。カードスポットライト(`announceCardSpotlight`)だけは通常のメッセージ
- `discordInteractions` は `APPLICATION_COMMAND` を `data.name` で4コマンドへ、`MODAL_SUBMIT` を `data.custom_id` で分岐する。署名検証(`verifyKey()`)は全コマンド共通

**デッキ紹介(GameDesign.md 26章)**

- `custom_id` で分岐する: `deck_intro:start`(入口のボタン)/ `deck_intro:link`(連携のフォームを開く)/
  `deck_intro:pick`(デッキの選択肢。値はデッキ一覧の添字)/ `deck_intro:comment:{添字}`(コメントのフォーム)/
  `deck_add:{デッキコード}`(紹介の投稿の「ゲームに追加」)。**状態はボタンに持たせず、毎回Firestoreから読む**
- デッキは `players/{uid}.decks`(`{"name", "ids"}`)から読み、`CardDeckCode.to_text()` と同じ形にして
  `deckcodes/{コード}` へ `{cards, name, created_at}` で預ける(`DeckCodeService.publish()` と同じ。使われていない番号を `create()` で取る)
- フォームの送信は画像の生成で3秒を越えうるため、`/card` と同じくdeferをコールバックへ先に送ってから処理する
- #デッキ紹介 への投稿は**Botトークンで `POST /channels/{id}/messages`**(ボタンつきの投稿はアプリが持つwebhookか
  Botからしか送れない)。トークンはシークレット `DISCORD_BOT_TOKEN`、チャンネルidは `functions/.env` の `DECK_INTRO_CHANNEL_ID`
- 投稿は `allowed_mentions: {parse: []}`(コメントに `@everyone` が書かれても鳴らさない。紹介者のメンションも鳴らさない)
- 「ゲームに追加」は `players/{uid}/deck_inbox/` へ攻略サイトと同じ `{name, cards, sent_at}` を置く。件数の上限(10件)も同じ
- #デッキを紹介する は `apply_permissions.py` の読ませるだけのチャンネルに入れる

**みんなのデッキ(GameDesign.md 26章)**

- 紹介のたびに(Discord・攻略サイトとも)Functions が `deck_intros/` へ `{code, name, cards, comment, author_name, uid, created_at}` を1件作る。
  `author_name` は紹介した時点の `players/{uid}` の表示名(一覧を出すたびに人数ぶん読まないため)
- ルール: `deck_intros/{id}` はサインイン済みなら読める、書けるのは Functions だけ
- 紹介の本体は `discord_deck_intro.js` の `postIntro(db, config, {discordUserId, uid, deckIndex, comment})`。Discordのフォームと
  攻略サイトの `wikiDeckIntro`(`wiki_deck_intro.js`)の両方がここを通す
- ゲームは `DeckIntroService.fetch_recent()` で `created_at` の降順・50件を読む(`FirestoreClient.query_recent_or_null()`。
  読めなかったときは null を返し、0件と分ける)
- 画面は一覧と1件の2つ(`scripts/ui/intros/`)。どちらも `SandScreen` で、行き来は `DeckFlow` が持つ(地形がつながったまま動くように、重ねずに切り替える)

| 部品 | 役割 |
|---|---|
| `IntroListScreen` | 一覧。読み込み・待ち・失敗・0件。1件から戻ったときは読み直さず、送った位置のまま出す |
| `IntroDunes` | 縦に送る尾根の列。**見えている尾根だけを作る**(50件×5器を全部置くと、絵の控えが端末の記憶を使い切るため)。奥の色と、上へ送った尾根の薄れを、画面の上の高さから決める |
| `IntroRidge` | 紹介1件(`SandTap`)。奥から 器 → 砂の絵 → 字。押せるのは尾根の線より下と器(次の尾根に隠れた所は、手前の尾根が先に受ける) |
| `IntroSand` | 尾根の砂の絵。`SandScene.Layer` で形の違う数種と、最後の尾根のための背の高い1枚だけを1度描き、どの尾根もそれを貼る |
| `IntroDeckScreen` | 1件。`DeckDune` を自分の姿(`intro_deck`)で使い、手前の砂に `DeckSlot` を並べる。「デッキに追加」は `CardDeckSave.add_deck()`(受け取り箱の受け取りと同じ経路)で足してから、`VesselFlight` で器を飛ばす |
| `IntroLull` | 待ち・失敗・0件の場面。砂丘に `WaitingVessel` が1つ立つ |

- `sand_poses/intros` の砂の面は、尾根の下に敷く冷えた砂と、画面の下に隠した面(デッキ一覧・1件の姿と面の数をそろえるため。尾根が薄れても下の砂が残り、そのまま次の画面の砂丘へ形を変える)

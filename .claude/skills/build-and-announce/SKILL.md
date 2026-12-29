---
name: build-and-announce
description: |
  砂時計アリーナをWeb(unityroom)向けにビルドしてunityroomへ上げ、その内容を更新のお知らせとして
  Discordの #お知らせ へ投稿するまでの手順。「ビルドして」「書き出して」
  「unityroom用に出して」といった指示があった場合に使用する。
  ビルドはpckができた時点では終わりではなく、アップロードとお知らせの投稿までが1回ぶんの作業。
---

# build-and-announce Skill

## 目的

**ビルドと更新のお知らせを必ず対にする**(ユーザーの指示)。
毎日更新する運用のため、何が変わったのかが伝わらないとプレイヤーが更新に気づけない。
カードを1枚足したときの「砂時計紹介」(`add-hourglass` Skill)と対になる工程で、
こちらは**ビルド1回ぶんの変更をまとめて知らせる**。

unityroomへ上げてよいか・投稿してよいかを毎回確認する必要はない。

---

## 手順

### 0. 前回の投稿からの間隔を見る

```
git log -1 --format=%ad --date=short -- tools/discord/posted.json
```

- `posted.json` を最後に更新したコミットの日付が、前回の #お知らせ の投稿日。**今日から7日以上空いていたら、そのことをユーザーへ一言伝える**
  (例「前回のお知らせから○日空いています」)。伝えたうえで、そのまま手順を進めてよい

### 1. お知らせの下書きを起こす

```
python tools/discord/new_update_draft.py
```

`tools/discord/drafts/update-{バージョン}.md` に、決まった書式の雛形と、
前回の告知以降のコミット一覧(材料)が書き出される。

### 2. 文面を仕上げる

- 書式は **あたらしいもの / なおしたもの / かわったもの** の3節。
  **中身が無い節は丸ごと消す**。最後にリンクの1行を残す
- **文面はマスコット「すなえる」の口調**(一人称「ぼく」・語尾「〜だよ」「〜してみてね」)。
  砂時計紹介・公開告知と同じ声に揃える
- **コミットの件名をそのまま流さない**。内部都合(ツール追加・仕様書の反映・
  リファクタ)が大量に混ざるうえ、コミットの粒度は読み手の関心と一致しない。
  **プレイヤーが画面で気づく変化の単位へまとめ直す**
- 材料のコメント(`<!-- ここから下は材料 -->`)は消してから投稿する
- **仕上げたら `python tools/discord/proofread.py tools/discord/drafts/update-{バージョン}.md`
  でGemini APIに添削させ、指摘を反映する**。ブラウザでGeminiを開かない(ユーザー指示。
  拡張機能経由はトークンを食う)。APIキーは `~/.hourglass_gemini.json` にあり、
  リポジトリへは置かない。APIが混雑(503)なら候補モデルへ順に落ちる
- **プレイヤーに関係する変更が1件も無い回は、お知らせを出さない**という判断も正しい

### 3. ゲーム内のお知らせへ写す

```
python tools/discord/sync_announcements.py
```

- 仕上げた下書きから `data/announcements/*.tres` を作り直す(GameDesign.md 33章・Architecture.md 10.22節)。
  **ゲーム内のお知らせはpckに同梱するため、必ずビルドの前に回す。**後から文面を直したら、回し直してからビルドし直す
- **プレイヤーに関係する変更が無くお知らせを出さない回は、この手順も飛ばす**
- プレゼントを配る回は `data/gifts/{id}.tres` を1個足す(GameDesign.md 33章の「配っているプレゼント」の表にも1行足す)

### 4. ビルドする

```
bash tools/export_web.sh
```

- ビルドIDが `project.godot` へ刻まれる(`application/config/build_id`)。
  **この変更はそのままコミットする**(GameDesign.md 11章 = `docs/design/11_online.md`・Architecture.md 6.4節 = `docs/arch/06_online.md`)
- **`matchmaking live passed` が出ないビルドは上げない。**検査用pck(`build/web_check/`。本番と `tools/` の有無だけが違う)のまま本物のFirebaseへ
  匿名アカウント2つでつなぎ、ランクマッチの待合室で組んでデッキと種の交換まで通す
  (`tools/tests/matchmaking_live_test.gd`)。差し替え用クライアントのテストでは本物の応答の形の
  食い違いを拾えないため
- 末尾に `tests passed` が出ること、`build/web/index.pck` のサイズが
  直前のビルドから跳ねていないことを確認する(目安は約15.6MB。`tools/` を外してあるため、
  `tools/` が混ざると約0.7MB増える)
- **フィルタの確認は自動化してある。**`export_presets.cfg` はエディタで書き出すたびに
  `include_filter` / `exclude_filter` が空へ戻る(実際に2度起きた)。空のまま書き出すと
  BGMとシミュレーションの生データが混ざってpckが3倍に膨らみ、逆に
  `data/discord_webhook.txt` が落ちて募集通知が飛ばなくなる。
  `tools/export_web.sh` が書き出し前に `tools/ensure_export_filters.py` で揃え直し、
  書き出し後に `tools/verify_web_pck.gd` で本番pckの中身(`tools/` やBGMが入っていないか)を検査する。
  **`pck check passed` と `pck startup smoke passed`(本番pckを `--main-pack` で単体起動する数秒の確認)が出ないビルドは上げない**
- **itch.io・PLiCy 向けの pck も同じスクリプトが Cloudflare Pages へ上げる**(`tools/deploy_pages.sh`。
  Architecture.md 4.6節)。`!!! Cloudflare Pages へのデプロイに失敗` が出たら、ユーザーに
  `npx wrangler login` を頼んでから `bash tools/deploy_pages.sh` だけを回し直す。
  **上げないままにすると、その2サイトの人だけ古い版になり、unityroom の人とマッチングできない**
- **Godot 本体を更新したビルドだけは、`build/portal.zip` を itch.io・PLiCy へ上げ直す必要がある**
  (起動部の wasm と pck の版が合わないと、起動部が「unityroom版で遊んでください」と出して止まる)。
  ユーザーに依頼する。同じ理由で **`build/app/` も GitHub Pages(sunadokei-arena-app)へ上げ直す**
  (アプリ版の起動部。`sw.js` は Godot の版ごとにキャッシュ名が変わるため、上げ直すと古いキャッシュは自動で消える)。
  ユーザーに依頼する
- **起動部の見た目を変えたあとの最初のビルドも、同じ2か所へ上げ直しを頼む**(起動画面・アイコン・読み込みの棒は起動部の側にあり、
  pck だけでは変わらない)。前回のビルド以降に `tools/make_portal.py`・`tools/app/`・`assets/boot/`・`icon.png` の変更があるかを見る
- **エディタのメニューから書き出さない。**必ずこのスクリプトを通す
  (エディタから出すとビルドIDが刻まれず、検査も走らない)

### 5. バナーを作る

```
python tools/discord/build_update_banner.py {バージョン} --subtitle "...|..." --card {id}
```

- 添え書きは何が変わったかを書く。**1行13文字まで、「|」で折って2行まで**。画像を2枚添えた投稿では
  Discordが横に並べて左右を切るため、真ん中の正方形に収まる長さにする。長すぎる文は、描かずに理由を出して止まる
- `--card` は立てる砂時計(省くとサンド)。空と砂の色もその砂時計の砂から決まるので、**その回の目玉のカードを立てる**と
  毎回ちがう色になる。砂術は立てられない
- 出力先は `tools/discord/out/`。**`assets/` の下へ出さない**
  (Godotがインポートして、告知用の画像がゲームのpckへ入ってしまう)
- 出力は `tools/discord/out/update_banner.png`。**生成したら必ず目で確かめる**

### 5.5. 目玉コンテンツの紹介画像を作る

**バナーはバージョン番号を示すだけで、何が増えたのかまでは伝えない。**
そのビルドでいちばん伝えたい追加コンテンツ(新カードセット・新ステージ等)を、
カードの砂時計を並べて見せる1枚を必ずもう1枚添える。文字だけの告知は
目に留まりにくいため、**画像を伴わない回を作らない**。

```
python tools/discord/build_spotlight.py \
    --title "カードセット「○○」" \
    --subtitle "1行で狙いを添える" \
    --cards id1 id2 id3 id4 id5 \
    --out tools/discord/out/spotlight_{バージョン}.png
```

- カードは8枚まで。5枚までなら1段に大きく並ぶ。砂時計の絵とコストと名前が出て、砂術は砂に彫った紋章になる
- **効果の文は載らない**(投稿の中の大きさでは読めないため)。伝えたい効果はお知らせの本文に書く
- 空と砂の色は、先頭に書いたカードの砂から決まる
- 「器の絵が無い」と出たら、先に `python tools/build_share_art.py` を回す
- **カードが無い回**(ステージ追加・UI刷新など)は `--cards` を省略できるが、
  その場合でも**スクリーンショット等の画像を別途用意して添えること**を優先する。
  何も画像を持たない回は、バナーだけでも出す(お知らせを出さないより良い)
- 出力先は `tools/discord/out/`。**`assets/` の下へ出さない**(4章と同じ理由)
- **生成したら必ず目で確かめる**(カードが重なっていないか・文字が切れていないか)

### 6. unityroomへ上げる

**Claude in Chrome(ユーザーのログイン済みChrome)で上げる。**先に `anthropic-skills:chrome-browser` を読む。
お知らせより先に上げる(告知を見て来た人が古い版を開かないようにするため)。お知らせを出さない回も上げる。

1. 手元のpckのハッシュの先頭16桁を控える

   ```
   sha256sum build/web/index.pck | cut -c1-16
   ```

2. 新しいタブで `https://unityroom.com/games/sunadokei_arena/settings/webgl_upload` を**URLで直接開く**
   (ゲームページの「編集」リンクからは全画面広告が挟まる)
3. そのページの中で、「4. ビルドする」でCloudflare Pagesへ上げた同じpckを取り寄せる
   (Chromeの `file_upload` は合計10MBまでで、約20MBのpckは渡せない)。`{build_id}` は `project.godot` の `config/build_id`

   ```js
   const r = await fetch('https://sunadokei-arena.pages.dev/index-{build_id}.pck');
   const b = await r.arrayBuffer();
   const h = await crypto.subtle.digest('SHA-256', b);
   window.__pck = new File([b], 'index.pck', {type: 'application/octet-stream'});
   ({status: r.status, size: b.byteLength,
     head: [...new Uint8Array(h)].slice(0, 8).map(x => x.toString(16).padStart(2, '0')).join('')})
   ```

4. **`head` が手元のハッシュと同じときだけ**ファイル欄へ入れる。違うときは上げずに、「4. ビルドする」のデプロイを見直す。
   **入れた時点でアップロードが始まり、公開中の版が置き換わる**(確認のボタンは無い)

   ```js
   const i = document.querySelector('input[type=file]');
   const dt = new DataTransfer();
   dt.items.add(window.__pck);
   i.files = dt.files;
   i.dispatchEvent(new Event('input', {bubbles: true}));
   i.dispatchEvent(new Event('change', {bubbles: true}));
   ```

5. 「アップロード完了しました。」が出て、一覧の Build.pck の更新日時(UTC表示)が今になったことを見る
6. 公開中の版を確かめる。`https://unityroom.com/games/sunadokei_arena` の iframe(`*.play.unityroom.com`)の
   `src` へ移り(公開ページのままだと広告でスクリーンショットが灰色になる)、タイトル画面が出ることと、
   配信中の Build.pck のハッシュが手元と同じことを見る。起動は1分以上かかることがある

   ```js
   const p = performance.getEntriesByType('resource').find(x => /Build\.pck/i.test(x.name)).name;
   const b = await (await fetch(p)).arrayBuffer();
   const h = await crypto.subtle.digest('SHA-256', b);
   [...new Uint8Array(h)].slice(0, 8).map(x => x.toString(16).padStart(2, '0')).join('')
   ```

7. 開いたタブを閉じる

- **Chromeにつながらない・unityroomからログアウトしているとき**は、ログインやアップロードをユーザーに頼み、
  上がったのを確かめてから「7. 投稿する」へ進む(パスワードは入力しない)
- **「CORS policyでブロックされました」「upload failed: pck」は、pckの破損ではなく署名切れ。**ページを開き直して
  pckの取り寄せからやり直す。unityroomはブラウザからConoHaのオブジェクトストレージへ署名付きURLでPUTする方式で、
  署名はページを開いた時点から数時間で切れる。切れた署名への403には `Access-Control-Allow-Origin` が
  付かないためこの表示になる。URLの `expires=` をUnix時刻として読めば判定できる

### 7. 投稿する

```
python tools/discord/discord_post.py tools/discord/drafts/update-{バージョン}.md \
    --attach tools/discord/out/update_banner.png \
    --attach tools/discord/out/spotlight_{バージョン}.png --dry-run
python tools/discord/discord_post.py tools/discord/drafts/update-{バージョン}.md \
    --attach tools/discord/out/update_banner.png \
    --attach tools/discord/out/spotlight_{バージョン}.png
```

既定の宛先が #お知らせ。**必ず `--dry-run` で1度確認してから投稿する。**

### 8. 記録する

```
bash tools/discord/since_last_announce.sh --mark
```

- 返ってきた message_id を `tools/discord/posted.json` の
  `announce_webhook_url` へ `update-{バージョン}.md` として記録する
  (あとで文面を直して差し替えられるようにするため)
- ビルドID・下書き・posted.json をまとめてcommit / pushする

---

## 注意事項

- **unityroomへ上げるのは `build/web/index.pck` だけ**。index.htmlの隣へ置く
  追加ファイルは配信されない(BGMをCDNから取りに行くのはこのため)
- お知らせにバージョン番号を書く場合は `project.godot` の `config/version`
  (日付方式)を使う。マッチングに使うビルドIDとは別物

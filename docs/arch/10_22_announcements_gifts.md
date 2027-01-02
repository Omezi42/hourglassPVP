# 10.22 お知らせとプレゼント(GameDesign.md 33章)

| クラス / データ | 責務 |
|---|---|
| `AnnouncementData`(`scripts/data/announcement_data.gd`) | 更新のお知らせ1回ぶん。`version`(「2026.10.29」)と `body`(#お知らせ に投稿した文面そのまま) |
| `data/announcements/{version}.tres` | 直近20回ぶん。**手で書かない**。`tools/discord/sync_announcements.py` が `tools/discord/drafts/update-*.md` から作り直す(古い回は消す) |
| `AnnouncementLibrary`(`scripts/data/announcement_library.gd`, static) | 回の一覧(新しい順)・読んでいない回の数・既読の記録(`user://announcements.json` に最後に開いた版だけ) |
| `AnnouncementText`(`scripts/data/announcement_text.gd`, static) | Discordの書き方を `RichTextLabel` のBBCodeへ変える。`**見出し**` の行は見出し、`- ` は行頭の点、`-# ` の行(リンク)は落とす。`[` は `[lb]` に逃がす |
| `GiftData`(`scripts/data/gift_data.gd`) | プレゼント1件。`id`・`title`・`description`・`kind`(`CARD_SET` / `CURRENCY` / `ICON`)・`set_id`・`amount`・`icon_id`・`expires`(日本時間の「YYYY-MM-DD」。その日まで受け取れる。空なら期限なし)・`audience`(`EVERYONE` / `SKIN_BUYERS`) |
| `data/gifts/{id}.tres` | 配っているプレゼント。1件足すのは `.tres` を1個置くだけ |
| `GiftLibrary`(`scripts/data/gift_library.gd`, static) | プレゼントの一覧(期限内のもの)と、受け取っていない件数 |
| `GiftService`(`scripts/net/gift_service.gd`, static) | 受け取り。`players/{uid}.claimed_gifts`(Array[String])への追加と品の付与を**1回の `commit()`**で書く |
| `NoticeBoardPanel`(`scripts/ui/notice_board_panel.gd`) | ホームへ重ねる窓(10.26節)。お知らせの一覧と本文 / プレゼントの行(`ClaimRow`)と受け取り |

- **お知らせもプレゼントもpckへ同梱し、Firestoreから読まない**(GameDesign.md 10章)。Firestoreのルールは変えない
  (`players/{uid}` は本人が書ける既存の規則に収まる)
- **既読は端末に持つ**(アカウントへ持たない)。読んだかどうかを取り違えても失うものが無く、書き込みを増やすほどの値打ちが無いため。
  記録が無い(はじめての起動)ときは、いちばん新しい回だけを読んでいない扱いにする
- **受け取りは `WelcomeDays.claim()` と同じ形**: 読む → `claimed_gifts` に無ければ品を足した値と一緒に `updateTime` を前提条件にして書く →
  競合したら読み直す。品と受け取りの印を別々に書くと、片方だけ通ったときに品か権利のどちらかが消える
  - 読み取りが失敗したら書かない(`AccountService.read_succeeded()`。Pitfalls.md)
  - カードのプレゼントは、既に2枚持っている(別の経路で手に入れた)なら、印だけ付けて受け取り済みにする。パックのプレゼントは、受け取りの書き込みの後に、通常のパック開封(10.8.1節。抽選・所持数・砂粒・天井を同じ1回の `commit()` で書く)へ渡す
  - **未サインイン・通信失敗のときは退避しない**(`purchase()` と同じ。押せなくしておけば失うものが無い)
- **届く人を絞ったプレゼント(`audience`)**: `SKIN_BUYERS` は `players/{uid}.owned_skins` に1件以上あるアカウントだけに出す。
  砂金は `amount` × その件数(`amount` は1枚あたり)。件数は `AccountService` がプロフィールの読み込みで控える(`retired_skin_count()`)。
  受け取りでは、砂金の加算・`claimed_gifts` への追加・`owned_skins` / `disabled_skins` / `enabled_skins` を空にする書き込みを同じ1回の `commit()` で行う。
  件数は受け取りの読み直しで数え直す(控えた値で書くと、別の端末で受け取った後に二重に足すため)。件数が0なら印だけ付ける
- カードのプレゼントは、どの `PackDefinition` にも含まれないカードセットを指す(10.8.1節。ガチャに入らず、ショップに並ばず、CPUのデッキにも入らない)。手に入れた時点で2枚を持つ
- アイコンのプレゼントは `owned_icons` へ `icon_id` を足す。配るアイコンは `UserProfileLibrary.GIFT_ICON_IDS` にも書く(ショップに並べないため。10.8節)。
  プレゼントを下げた後も、受け取った人が使い続けるので `ICONS` の定義は消さない
- はじめの7日の2日目に選べるテーマは `PackDefinition` に含まれるものだけで、プレゼントのセットは出ない
- ヘッダーの「お知らせ」は `HomeScreen` が置く(ルールブックの左。紋章は `UiPaint.Emblem.LETTER`)。赤い丸は `UiKit.badge()`
  (件数0なら数を描かない)。ホームを出すたび(`refresh_account()`)と窓を閉じたときに描き直す

## 更新のお知らせの流れ(build-and-announce Skill)

下書きを仕上げる → `python tools/discord/sync_announcements.py` で `.tres` を作り直す → ビルド → unityroomへ上げる → 投稿、の順にする。
ビルドの後に下書きを書くと、その回のお知らせがその回のpckに入らない。

## 山札へカードを加える効果(シープ。GameDesign.md 6章)

- `CardFlockEffects`(`scripts/logic/card_flock_effects.gd`)が2つの効果の解決とCPUの見積もりを持つ。`CardThirdEffects` の表に載る
  - `ADD_TOTAL_PER_SAME_PLAYED`: `MatchState.entered_counts`(Side → {カードid: 数})を見て総量を足す
  - `ADD_CARD_NEAR_DECK_TOP`: `card_id` を山札の上から `value` 枚のどこかへ入れる。位置は対局の乱数(`_rng`)から引き、疲労の印を下ろす
- 数えるのは `CardPourSandEffects.fire_entered()`(手からも効果でも、駒が場に出た後に必ず通る)。設置効果の後なので、自分自身は数に入らない

## 相手の手札へカードを加える効果(プレゼント。GameDesign.md 6章)

- `CardEnums.EffectType.ADD_CARD_TO_HAND`(末尾に追加)。`card_id` のカードを、`target` が指すプレイヤー
  (`OPPONENT_PLAYER` / `OWN_PLAYER`)の手札の末尾へ1枚加え、`hand_changed` を出す。山札は減らない
- 紋章の型は `DESCEND` を相手の情報帯(枠 -1)へ。CPUの見積もり(`CardCpuStrategy`)は0として扱う(相手に渡すのは撃つのにマナが要る1枚で、損得がほぼ釣り合うため)

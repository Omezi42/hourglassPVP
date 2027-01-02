# 砂時計アリーナ 実装設計書(Architecture v5.0)

`docs/GameDesign.md` の仕様を Godot 4.x / GDScript 2.0 でどう実装するかの方針。
仕様(ルール・数値・UI)は GameDesign.md が唯一の情報源であり、本書はその実装設計だけを扱う。
本文は章・節ごとに `docs/arch/` へ分けてあり、「Architecture.md 10.6節」はこの表の 10.6節 のファイルを指す。

| 章・節 | 内容 | ファイル |
|---|---|---|
| 1章 | 設計方針 | [`arch/01_policy.md`](arch/01_policy.md) |
| 2章 | データ構造(Resource設計) | [`arch/02_data.md`](arch/02_data.md) |
| 3章 | ロジック層 | [`arch/03_logic.md`](arch/03_logic.md) |
| 4章 | シーン構成(責務を小さく分け、UI・ロジック・データを分離する)。以下の節に分かれる | — |
| 4.0節 | 対局画面 | [`arch/04_00_match_screen.md`](arch/04_00_match_screen.md) |
| 4.1節 | 砂時計の絵の置き場とpckの大きさ(4.1.5 はじめてのプレイ・4.1.6 Web配信のロード時間を含む) | [`arch/04_01_hourglass_art.md`](arch/04_01_hourglass_art.md) |
| 4.2節 | ルール画面(GameDesign.md 16章) | [`arch/04_02_rules_screen.md`](arch/04_02_rules_screen.md) |
| 4.3節 | キーワード辞書(GameDesign.md 17章) | [`arch/04_03_keyword_dict.md`](arch/04_03_keyword_dict.md) |
| 4.4節 | 画面の見かた(GameDesign.md 20章) | [`arch/04_04_screen_guide.md`](arch/04_04_screen_guide.md) |
| 4.5節 | デッキを複数持つ(GameDesign.md 9章) | [`arch/04_05_multi_deck.md`](arch/04_05_multi_deck.md) |
| 4.6節 | unityroom以外の配信先(アプリ版を含む。GameDesign.md 10章) | [`arch/04_06_portals.md`](arch/04_06_portals.md) |
| 4.7節 | 縦画面(GameDesign.md 9章) | [`arch/04_07_portrait.md`](arch/04_07_portrait.md) |
| 5章 | 拡張運用について | [`arch/05_extension.md`](arch/05_extension.md) |
| 6章 | オンライン対戦の実装方針 | [`arch/06_online.md`](arch/06_online.md) |
| 7章 | リプレイの実装方針 | [`arch/07_replay.md`](arch/07_replay.md) |
| 8章 | CPU戦の実装方針 | [`arch/08_cpu.md`](arch/08_cpu.md) |
| 9章 | 効果音・BGMの実装方針 | [`arch/09_audio.md`](arch/09_audio.md) |
| 10章 | アカウント・通貨の実装方針(10.1〜10.4節を含む) | [`arch/10_account.md`](arch/10_account.md) |
| 10.5節 | UI | [`arch/10_05_ui.md`](arch/10_05_ui.md) |
| 10.6節 | デッキコード(GameDesign.md 9章) | [`arch/10_06_deck_code.md`](arch/10_06_deck_code.md) |
| 10.7節 | 戦績(GameDesign.md 19章) | [`arch/10_07_stats.md`](arch/10_07_stats.md) |
| 10.8節 | ショップと所有・弾とパック(GameDesign.md 8章・21章) | [`arch/10_08_shop.md`](arch/10_08_shop.md) |
| 10.9節 | 対局の記録と分析(GameDesign.md 22章) | [`arch/10_09_match_records.md`](arch/10_09_match_records.md) |
| 10.10節 | 対局中演出・QOL(GameDesign.md 9章) | [`arch/10_10_match_feel.md`](arch/10_10_match_feel.md) |
| 10.11節 | デイリーミッション(GameDesign.md 23章) | [`arch/10_11_daily_missions.md`](arch/10_11_daily_missions.md) |
| 10.12節 | リーサルパズル(GameDesign.md 24章) | [`arch/10_12_lethal_puzzle.md`](arch/10_12_lethal_puzzle.md) |
| 10.13節 | 日曜イベントとその告知(GameDesign.md 15章・25章) | [`arch/10_13_sunday_event.md`](arch/10_13_sunday_event.md) |
| 10.14節 | Discordスラッシュコマンド(GameDesign.md 26章) | [`arch/10_14_discord_commands.md`](arch/10_14_discord_commands.md) |
| 10.15節 | ソロモード | [`arch/10_15_solo_mode.md`](arch/10_15_solo_mode.md) |
| 10.16節 | ランクマッチ(GameDesign.md 28章) | [`arch/10_16_ranked.md`](arch/10_16_ranked.md) |
| 10.17節 | (欠番) | — |
| 10.18節 | 公式大会「箱庭杯」(GameDesign.md 30章) | [`arch/10_18_tournament.md`](arch/10_18_tournament.md) |
| 10.19節 | 砂時計の絵のコード描画(GameDesign.md 9章) | [`arch/10_19_hourglass_shader_art.md`](arch/10_19_hourglass_shader_art.md) |
| 10.20節 | 宣伝用の撮影ツール(ショート動画・とどめ問題の問題集) | [`arch/10_20_promo_capture.md`](arch/10_20_promo_capture.md) |
| 10.21節 | 攻略サイト(GameDesign.md 32章) | [`arch/10_21_wiki.md`](arch/10_21_wiki.md) |
| 10.22節 | お知らせとプレゼント(GameDesign.md 33章) | [`arch/10_22_announcements_gifts.md`](arch/10_22_announcements_gifts.md) |
| 10.23節 | デッキ・ソロモード・とどめ問題・ミッションのアカウント同期(GameDesign.md 14章) | [`arch/10_23_account_sync.md`](arch/10_23_account_sync.md) |
| 10.24節 | 砂の画面の描き方(GameDesign.md 9章) | [`arch/10_24_sand_screen.md`](arch/10_24_sand_screen.md) |
| 10.25節 | 札の文と、対局の操作(GameDesign.md 6章・9章) | [`arch/10_25_match_controls.md`](arch/10_25_match_controls.md) |
| 10.26節 | 窓(GameDesign.md 9章) | [`arch/10_26_windows.md`](arch/10_26_windows.md) |
| 10.27節 | 砂時計図鑑(GameDesign.md 9章) | [`arch/10_27_almanac.md`](arch/10_27_almanac.md) |
| 10.28節 | ショップの画面と開封(GameDesign.md 21章) | [`arch/10_28_shop_screen.md`](arch/10_28_shop_screen.md) |
| 10.29節 | 隣と端(GameDesign.md 6章・9章) | [`arch/10_29_neighbors.md`](arch/10_29_neighbors.md) |
| 11章 | 開発時の落とし穴 | [`Pitfalls.md`](Pitfalls.md)(コードやシーンを触る前に読む。新しく踏んだ穴もそちらへ足す) |
| — | 未検討事項 | [`arch/99_open_issues.md`](arch/99_open_issues.md) |

class_name RankProgress
extends RefCounted
## ランクマッチの段位・レートの読み書き(GameDesign.md 28章、Architecture.md 10.16節)。
## `players/{uid}` を直接触るstaticのみのクラスで、`AccountService`と同じ
## 「`updateTime`を前提条件にした`commit()`で競合したら読み直して再試行する」流儀を使う。
##
## シーズンの切り替えは「サーバー側の一括更新」を持たない(Architecture.md 10.16節)。
## 常駐サーバーを持たない方針のため、各プレイヤーのドキュメントは次に自分が
## 遊びに来た時点で自分自身を新シーズンへ切り替える(遅延リセット)。

const RETRY := 3
## 段位を動かさない対局の下限(GameDesign.md 15章「不正な稼ぎ方への線引き」と同じ線)。
const MIN_MOVES := CurrencyRules.MIN_MOVES
const JST_OFFSET_HOURS := 9
## `_grant_season_reward()` が月末報酬を渡せなかったときの戻り値。
const REWARD_FAILED := -1

## 月末報酬(GameDesign.md 28章)。到達した最高段位の帯に応じた砂金
## (2026-09-15、ユーザー判断で確定)。
const SEASON_REWARDS := {
	"bronze": 100,
	"silver": 300,
	"gold": 800,
	"platinum": 3000,
}
const NO_CEREMONY := {"transitioned": false, "peak_tier": "", "reward": 0}

## 対局の終わりに切り替えたシーズンの成績。まだ見せていないので、次に `ensure_current_season()` を呼んだ画面へ渡す。
static var _unseen := NO_CEREMONY
static var _unseen_uid := ""
## 対局の結果を書いている途中か。
static var _writing := false


## いま(JST基準)のシーズンキー("2026-09")。`at_unix_time`はテスト用(負値なら現在時刻)。
static func current_season_key(at_unix_time: float = -1.0) -> String:
	var unix_time := at_unix_time if at_unix_time >= 0.0 else Time.get_unix_time_from_system()
	var jst_time := unix_time + JST_OFFSET_HOURS * 3600.0
	var dict := Time.get_datetime_dict_from_unix_time(int(jst_time))
	return "%04d-%02d" % [int(dict.get("year", 0)), int(dict.get("month", 0))]


## いまのシーズンが終わるまでの日数(当日を1日と数える。JST基準)。ホームの札に出す(GameDesign.md 9章)。
static func days_left_in_season(at_unix_time: float = -1.0) -> int:
	var unix_time := at_unix_time if at_unix_time >= 0.0 else Time.get_unix_time_from_system()
	var jst_time := unix_time + JST_OFFSET_HOURS * 3600.0
	var today := Time.get_datetime_dict_from_unix_time(int(jst_time))
	var year := int(today["year"])
	var month := int(today["month"]) + 1
	if month > 12:
		month = 1
		year += 1
	var next_start := Time.get_unix_time_from_datetime_dict(
		{"year": year, "month": month, "day": 1, "hour": 0, "minute": 0, "second": 0}
	)
	return ceili((float(next_start) - jst_time) / 86400.0)


## 画面へ出す自分の段位。保存がまだ前のシーズンなら、切り替わった後の初期値で返す
## (初期化の書き込みは、次に1局を終えたとき・ランクマッチかランク画面へ入ったとき。GameDesign.md 28章)。
static func standing(at_unix_time: float = -1.0) -> Dictionary:
	var season := AccountService.rank_season()
	if season != "" and season != current_season_key(at_unix_time):
		return {
			"tier": RankRules.INITIAL_TIER,
			"stars": 0,
			"rating": 0,
			"streak": 0,
			"peak": RankRules.INITIAL_TIER,
		}
	return {
		"tier": AccountService.rank_tier(),
		"stars": AccountService.rank_stars(),
		"rating": AccountService.rank_rating(),
		"streak": AccountService.rank_win_streak(),
		"peak": AccountService.rank_peak_tier(),
	}


## ランクマッチへ入る直前・ランク画面を開いた直後に呼ぶ。シーズンが変わっていれば
## 旧シーズンの月末報酬(未受領なら)を付与してから、段位を初期化する。
##
## 戻り値は月初の表彰演出(GameDesign.md 28章)のための情報:
## `{"transitioned": bool, "peak_tier": String, "reward": int}`。**`transitioned`が
## trueになるのは、既にシーズンを経験したことがあるプレイヤーが次のシーズンへ
## 切り替わったときだけ**で、このゲームを初めて触る(前のシーズンが存在しない)
## プレイヤーへ「ブロンズに到達しました」のような空虚な表彰を出さないための区別。
static func ensure_current_season(
	client: FirestoreClient, uid: String, at_unix_time: float = -1.0
) -> Dictionary:
	if uid == "" or client == null:
		return NO_CEREMONY
	# 対局の結果もシーズンを切り替えることがある。同時に走らせると、月末報酬を二重に渡す。
	while _writing:
		await client.get_tree().process_frame
	var current := current_season_key(at_unix_time)
	var previous := AccountService.rank_season()
	if previous == current:
		return _take_unseen(uid)
	var is_first_season := previous.is_empty()
	var peak_tier := AccountService.rank_peak_tier()
	var reward := 0
	if not is_first_season and AccountService.rank_reward_claimed_season() != previous:
		reward = await _grant_season_reward(client, uid, previous, peak_tier)
		# 報酬を渡せないまま段位を切り替えると、旧シーズンの報酬を受け取る機会が消える
		if reward == REWARD_FAILED:
			return NO_CEREMONY
		if reward > 0:
			FunnelService.reach(FunnelService.SEASON_REWARD)
	for _attempt in range(RETRY):
		var doc: Dictionary = await client.get_document_meta(AccountService.path(uid))
		if not AccountService.read_succeeded(doc):
			return NO_CEREMONY
		var fields: Dictionary = doc.get("fields", {})
		if str(fields.get("rank_season", "")) == current:
			AccountService.apply_local_fields(fields)
			return {"transitioned": not is_first_season, "peak_tier": peak_tier, "reward": reward}
		var data := _season_start(current)
		data["updated_at"] = Time.get_unix_time_from_system()
		var ok: bool = await client.commit(
			[client.update_write(AccountService.path(uid), data, _precondition(doc))]
		)
		if ok:
			AccountService.apply_local_fields(data)
			return {"transitioned": not is_first_season, "peak_tier": peak_tier, "reward": reward}
	return NO_CEREMONY


static func _take_unseen(uid: String) -> Dictionary:
	var seen := _unseen if _unseen_uid == uid else NO_CEREMONY
	_unseen = NO_CEREMONY
	return seen


## シーズンの始まりの値(GameDesign.md 28章「シーズン」)。
static func _season_start(season: String) -> Dictionary:
	return {
		"rank_season": season,
		"rank_tier": RankRules.INITIAL_TIER,
		"rank_stars": 0,
		"rank_rating": 0,
		"rank_peak_tier": RankRules.INITIAL_TIER,
		"rank_progress_score": RankRules.progress_score(RankRules.INITIAL_TIER, 0, 0),
		"rank_win_streak": 0,
	}


## まだ受け取っていない月末報酬の額。
static func _unpaid_reward(fields: Dictionary, season: String) -> int:
	if str(fields.get("rank_reward_claimed_season", "")) == season:
		return 0
	var peak: String = _standing_in(fields)["peak"]
	return int(SEASON_REWARDS.get(RankRules.bracket_of(peak), 0))


## 対局1つぶん進めた段位(GameDesign.md 28章)。`standing()` と同じ並びで受け取り、同じ並びで返す。
static func after(from: Dictionary, won: bool) -> Dictionary:
	var next := from.duplicate()
	var tier: String = from["tier"]
	if tier == RankRules.PLATINUM_KEY:
		var rating := int(from["rating"])
		if rating <= 0:
			rating = RankRules.PLATINUM_START_RATING
		next["rating"] = rating + RankRules.rating_delta(rating, won)
		return next
	var stars := int(from["stars"])
	if won:
		next["streak"] = int(from["streak"]) + 1
		next.merge(RankRules.advance_stars(tier, stars + RankRules.star_gain(next["streak"])), true)
	else:
		next["streak"] = 0
		next["stars"] = RankRules.retreat_stars(stars)
	if next["tier"] == RankRules.PLATINUM_KEY:
		next["rating"] = RankRules.PLATINUM_START_RATING
	if RankRules.compare_tier(next["tier"], from["peak"]) > 0:
		next["peak"] = next["tier"]
	return next


## 保存されている値から `standing()` と同じ並びを作る。
static func _standing_in(fields: Dictionary) -> Dictionary:
	var tier := str(fields.get("rank_tier", ""))
	if tier.is_empty():
		tier = RankRules.INITIAL_TIER
	return {
		"tier": tier,
		"stars": int(fields.get("rank_stars", 0)),
		"rating": int(fields.get("rank_rating", 0)),
		"streak": int(fields.get("rank_win_streak", 0)),
		"peak": str(fields.get("rank_peak_tier", tier)),
	}


## 対局の結果を段位へ反映する(GameDesign.md 28章)。MIN_MOVES手未満の対局は数えない
## (15章「不正な稼ぎ方への線引き」と同じ不正対策)。`host`はunityroomランキングへの
## 送信(`UnityroomRankingClient`)がHTTPRequestをぶら下げるためのノード。
##
## 対局のあいだに月をまたいでいたら、月末報酬・シーズンの切り替え・この1局を1回の書き込みで済ませる
## (結果の画面は `standing()` の★から数えるので、前のシーズンの★へ足すと食い違うため)。
static func apply_result(
	client: FirestoreClient,
	host: Node,
	uid: String,
	won: bool,
	move_count: int,
	at_unix_time: float = -1.0
) -> void:
	if uid == "" or client == null or move_count < MIN_MOVES:
		return
	_writing = true
	var written := await _write_result(client, uid, won, current_season_key(at_unix_time))
	_writing = false
	if written:
		await _tell_boards(client, host, uid, won)


## 段位を書けたら true。
static func _write_result(client: FirestoreClient, uid: String, won: bool, season: String) -> bool:
	for _attempt in range(RETRY):
		var doc: Dictionary = await client.get_document_meta(AccountService.path(uid))
		if not AccountService.read_succeeded(doc):
			return false
		var fields: Dictionary = doc.get("fields", {})
		var played := str(fields.get("rank_season", ""))
		# ほかの端末が、もう次のシーズンへ進めている。
		if played > season:
			return false
		var turns := not played.is_empty() and played != season
		var reward := _unpaid_reward(fields, played) if turns else 0
		var data := _season_start(season) if turns else {"rank_season": season}
		if reward > 0:
			data["currency"] = int(fields.get("currency", 0)) + reward
			data["rank_reward_claimed_season"] = played
		data.merge(_ranked(after(_standing_in(data if turns else fields), won)), true)
		data["updated_at"] = Time.get_unix_time_from_system()
		var ok: bool = await client.commit(
			[client.update_write(AccountService.path(uid), data, _precondition(doc))]
		)
		if ok:
			AccountService.apply_local_fields(data)
			if turns:
				_keep_unseen(uid, _standing_in(fields)["peak"], reward)
			return true
	return false


static func _keep_unseen(uid: String, peak_tier: String, reward: int) -> void:
	_unseen = {"transitioned": true, "peak_tier": peak_tier, "reward": reward}
	_unseen_uid = uid
	if reward > 0:
		FunnelService.reach(FunnelService.SEASON_REWARD)


## `standing()` と同じ並びを、保存する値にする。
static func _ranked(next: Dictionary) -> Dictionary:
	return {
		"rank_tier": next["tier"],
		"rank_stars": next["stars"],
		"rank_rating": next["rating"],
		"rank_win_streak": next["streak"],
		"rank_peak_tier": next["peak"],
		"rank_progress_score":
		RankRules.progress_score(next["tier"], int(next["stars"]), int(next["rating"])),
	}


## 段位を書けたあとに、ほかの順位表へも送る。
static func _tell_boards(client: FirestoreClient, host: Node, uid: String, won: bool) -> void:
	# プラチナのままレートが動いた/いまプラチナへ昇格したときだけ、
	# unityroomの公開ランキングへも送る(GameDesign.md 28章「要調査」への回答。
	# UnityroomRankingClientのクラス冒頭を参照)。
	if AccountService.rank_tier() == RankRules.PLATINUM_KEY:
		UnityroomRankingClient.send_score(
			host, UnityroomRankingClient.RANK_SCOREBOARD_ID, float(AccountService.rank_rating())
		)
	# 勝った対局は今週のランク勝利数にも足す(GameDesign.md 28章「今週の勝利数」)。
	# 段位の書き込みの後に続けて行い、呼び出し側(`CardMatchOutcome`)は待たない。
	if won:
		await WeeklyRankBoard.record_win(client, uid)


## 実際に加算できた額を返す(対象外なら0、読み書きに失敗したら`REWARD_FAILED`)。
## 呼び出し側が表彰演出へ表示する額を知るために使う。
static func _grant_season_reward(
	client: FirestoreClient, uid: String, old_season: String, peak_tier: String
) -> int:
	var amount := int(SEASON_REWARDS.get(RankRules.bracket_of(peak_tier), 0))
	if amount <= 0:
		return 0
	for _attempt in range(RETRY):
		var doc: Dictionary = await client.get_document_meta(AccountService.path(uid))
		if not AccountService.read_succeeded(doc):
			return REWARD_FAILED
		var fields: Dictionary = doc.get("fields", {})
		var data := {
			"currency": int(fields.get("currency", 0)) + amount,
			"rank_reward_claimed_season": old_season,
			"updated_at": Time.get_unix_time_from_system(),
		}
		var ok: bool = await client.commit(
			[client.update_write(AccountService.path(uid), data, _precondition(doc))]
		)
		if ok:
			AccountService.apply_local_fields(data)
			return amount
	return REWARD_FAILED


static func _precondition(doc: Dictionary) -> Dictionary:
	if bool(doc.get("exists", false)) and str(doc.get("update_time", "")) != "":
		return {"updateTime": doc["update_time"]}
	return {}

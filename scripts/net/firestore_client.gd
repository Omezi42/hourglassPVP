class_name FirestoreClient
extends Node

var config: FirebaseConfig
var auth: FirebaseAuth
## 直近のリクエストが失敗したときの応答本文(UIへ理由を出すために保持する)。
var last_error: String = ""


func _init(p_config: FirebaseConfig, p_auth: FirebaseAuth) -> void:
	config = p_config
	auth = p_auth


func get_document(path: String) -> Dictionary:
	var doc: Dictionary = await get_document_meta(path)
	return doc.get("fields", {})


## 存在有無・updateTime(楽観ロック用)まで含めて取得する。
## `code` は生のHTTPステータス。404(ドキュメントが無いだけ)と、それ以外の
## 通信失敗(0・5xx等)を呼び出し側が区別できるようにするため残す
## (`exists` だけだと両者とも false になってしまう)。
func get_document_meta(path: String) -> Dictionary:
	var result: Array = await _request(HTTPClient.METHOD_GET, path, {})
	var response_code: int = result[0]
	var parsed: Variant = result[1]
	if response_code != 200 or not (parsed is Dictionary):
		return {"exists": false, "fields": {}, "update_time": "", "code": response_code}
	return {
		"exists": true,
		"fields": FirestoreCodec.decode_fields(parsed),
		"update_time": parsed.get("updateTime", ""),
		"code": response_code
	}


## data内のフィールドのみを更新する(他の既存フィールドは保持される)。
## Firestoreのupdate(PATCH)はupdateMaskを指定しない限りドキュメント全体を
## 置き換えてしまうため、常にdataのキーからupdateMaskを組み立てて渡す。
func set_document(path: String, data: Dictionary) -> bool:
	var body := FirestoreCodec.encode_fields(data)
	var result: Array = await _request(
		HTTPClient.METHOD_PATCH, path + _update_mask_query(data.keys()), body
	)
	var response_code: int = result[0]
	return response_code == 200


func delete_document(path: String) -> bool:
	var result: Array = await _request(HTTPClient.METHOD_DELETE, path, {})
	var response_code: int = result[0]
	return response_code == 200


## コレクション直下の文書を [{"id", "fields"}] で返す。読めなければ空の配列。
func list_documents(collection_path: String) -> Array:
	var result: Array = await _request(HTTPClient.METHOD_GET, collection_path, {})
	var parsed: Variant = result[1]
	if result[0] != 200 or not (parsed is Dictionary):
		return []
	var docs := []
	for doc in parsed.get("documents", []):
		docs.append(
			{
				"id": String(doc.get("name", "")).get_file(),
				"fields": FirestoreCodec.decode_fields(doc)
			}
		)
	return docs


## 指定パスにドキュメントが存在しない場合のみ作成する(既存なら失敗する)。
## ルームコードの偶発的な衝突などを安全に検出するために使う。
func create_document(path: String, data: Dictionary) -> bool:
	return await commit([update_write(path, data, {"exists": false})])


func full_name(path: String) -> String:
	return "projects/%s/databases/(default)/documents/%s" % [config.project_id, path]


## 複数書き込みをFirestoreのバッチコミットとして原子的に適用する。
## 各writeにcurrentDocumentの条件(exists/updateTime)を付けることで、
## 他クライアントによる競合更新があった場合は全体が失敗する(楽観ロック)。
func commit(writes: Array) -> bool:
	var result: Dictionary = await commit_detailed(writes)
	return result["ok"]


## commit()と同じだが、失敗の内訳(HTTPステータス)まで返す。呼び出し側が
## 「前提条件が競合しただけ(読み直して再試行する)」と「通信そのものが失敗した
## (時間を置く/諦める)」を区別する必要がある場合に使う。
func commit_detailed(writes: Array) -> Dictionary:
	var result: Array = await _post_raw(_base_url() + ":commit", {"writes": writes})
	var response_code: int = result[0]
	return {"ok": response_code == 200, "code": response_code}


## data内のフィールドのみを更新するWriteを組み立てる(他の既存フィールドは保持される)。
func update_write(path: String, data: Dictionary, precondition: Dictionary = {}) -> Dictionary:
	var write := {
		"update": {"name": full_name(path), "fields": FirestoreCodec.encode_fields(data)["fields"]},
		"updateMask": {"fieldPaths": data.keys()}
	}
	if not precondition.is_empty():
		write["currentDocument"] = precondition
	return write


func _update_mask_query(keys: Array) -> String:
	var params: Array[String] = []
	for key in keys:
		params.append("updateMask.fieldPaths=%s" % key)
	return "?" + "&".join(params)


func delete_write(path: String, precondition: Dictionary = {}) -> Dictionary:
	var write := {"delete": full_name(path)}
	if not precondition.is_empty():
		write["currentDocument"] = precondition
	return write


## collection直下でmatch_idが空文字のドキュメントをlimit件クエリする
## (マッチング待ち候補の検索用)。単一フィールドの等価フィルタのみとし、
## 複合インデックス作成をユーザーに要求せずに済むようにする。
func query_waiting(collection: String, limit: int) -> Array:
	return await _run_structured_query(
		{
			"from": [{"collectionId": collection}],
			"where":
			{
				"fieldFilter":
				{"field": {"fieldPath": "match_id"}, "op": "EQUAL", "value": {"stringValue": ""}}
			},
			"limit": limit
		}
	)


## collection直下でfield == valueのドキュメントをlimit件クエリする。
## 単一フィールドの等価フィルタのみとし、複合インデックスを要求しないようにする。
func query_field_equals(collection: String, field: String, value: Variant, limit: int) -> Array:
	return await _run_structured_query(
		{
			"from": [{"collectionId": collection}],
			"where":
			{
				"fieldFilter":
				{
					"field": {"fieldPath": field},
					"op": "EQUAL",
					"value": FirestoreCodec.encode_value(value)
				}
			},
			"limit": limit
		}
	)


## players コレクションから、現在シーズンで対局したプレイヤーを合成スコア
## (`rank_progress_score`。ブロンズ〜ゴールドの★とプラチナのレートを1本の
## 順序へ束ねた値。`RankRules.progress_score()`)の降順にlimit件クエリする
## (ランキング画面用。GameDesign.md 28章「進行度でもランクに残る」)。
## 等価フィルタと別フィールドの orderBy の組み合わせは複合インデックスを要求するため、
## `firestore.indexes.json` の (rank_season, rank_progress_score 降順) を使う。
func query_ranked_leaderboard(collection: String, season: String, limit: int) -> Array:
	return await _run_structured_query(
		{
			"from": [{"collectionId": collection}],
			"where":
			{
				"fieldFilter":
				{
					"field": {"fieldPath": "rank_season"},
					"op": "EQUAL",
					"value": {"stringValue": season}
				}
			},
			"orderBy": [{"field": {"fieldPath": "rank_progress_score"}, "direction": "DESCENDING"}],
			"limit": limit
		}
	)


## 週替わりの遠征の順位表(`weekly_expedition/{week}/entries`)を、勝った数の降順 →
## 残りHPの降順 → 記録した時刻の昇順にlimit件クエリする(GameDesign.md 27章「週替わりの遠征」)。
## 並べ替えが3つあるため、`firestore.indexes.json` の複合インデックスを使う。読めなければ null。
func query_weekly_board(collection: String, week: String, limit: int) -> Variant:
	return await _run_structured_query_or_null(
		{
			"from": [{"collectionId": "entries"}],
			"orderBy":
			[
				{"field": {"fieldPath": "wins"}, "direction": "DESCENDING"},
				{"field": {"fieldPath": "hp"}, "direction": "DESCENDING"},
				{"field": {"fieldPath": "updated_at"}, "direction": "ASCENDING"}
			],
			"limit": limit
		},
		"%s/%s" % [collection, week]
	)


## 今週のランク勝利数の順位表(`weekly_ranked/{week}/entries`)を、勝った数の降順 →
## 記録した時刻の昇順にlimit件クエリする(GameDesign.md 28章「今週の勝利数」)。
## 並べ替えが2つあるため、`firestore.indexes.json` の複合インデックスを使う。読めなければ null。
func query_weekly_wins_board(collection: String, week: String, limit: int) -> Variant:
	return await _run_structured_query_or_null(
		{
			"from": [{"collectionId": "entries"}],
			"orderBy":
			[
				{"field": {"fieldPath": "wins"}, "direction": "DESCENDING"},
				{"field": {"fieldPath": "updated_at"}, "direction": "ASCENDING"}
			],
			"limit": limit
		},
		"%s/%s" % [collection, week]
	)


## order_field の新しい順に limit 件を、fields のフィールドだけ取ってくる
## (待っている間のCPU戦のデッキを対局の記録から選ぶ。Architecture.md 6.7節)。
## 単一フィールドの並べ替えだけなので複合インデックスを要求しない。
func query_recent(collection: String, order_field: String, limit: int, fields: Array) -> Array:
	var projection: Array = []
	for field in fields:
		projection.append({"fieldPath": field})
	return await _run_structured_query(
		{
			"from": [{"collectionId": collection}],
			"select": {"fields": projection},
			"orderBy": [{"field": {"fieldPath": order_field}, "direction": "DESCENDING"}],
			"limit": limit
		}
	)


## `query_recent()` と同じ問い合わせだが、読めなかったときは null を返す
## (「0件」と「読めなかった」を画面で分けて出すため。GameDesign.md 26章「みんなのデッキ」)。
func query_recent_or_null(collection: String, order_field: String, limit: int) -> Variant:
	return await _run_structured_query_or_null(
		{
			"from": [{"collectionId": collection}],
			"orderBy": [{"field": {"fieldPath": order_field}, "direction": "DESCENDING"}],
			"limit": limit
		}
	)


func _run_structured_query(structured_query: Dictionary) -> Array:
	var docs: Variant = await _run_structured_query_or_null(structured_query)
	return docs if docs is Array else []


## `parent` を渡すと、そのドキュメントの下のサブコレクションへ問い合わせる。
func _run_structured_query_or_null(structured_query: Dictionary, parent := "") -> Variant:
	var url := _base_url() + ("" if parent.is_empty() else "/" + parent) + ":runQuery"
	var result: Array = await _post_raw(url, {"structuredQuery": structured_query})
	var response_code: int = result[0]
	var parsed: Variant = result[1]
	if response_code != 200 or not (parsed is Array):
		return null
	var docs := []
	for entry in parsed:
		if typeof(entry) != TYPE_DICTIONARY or not entry.has("document"):
			continue
		var doc: Dictionary = entry["document"]
		var doc_id: String = String(doc.get("name", "")).get_file()
		docs.append(
			{
				"id": doc_id,
				"fields": FirestoreCodec.decode_fields(doc),
				"update_time": doc.get("updateTime", ""),
				"read_time": entry.get("readTime", "")
			}
		)
	return docs


func _base_url() -> String:
	return (
		"https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents"
		% config.project_id
	)


func _request(method: HTTPClient.Method, path: String, body: Dictionary) -> Array:
	var url := "%s/%s" % [_base_url(), path]
	var body_string := "" if body.is_empty() else JSON.stringify(body)
	return await _send(url, method, body_string)


func _post_raw(url: String, body: Dictionary) -> Array:
	return await _send(url, HTTPClient.METHOD_POST, JSON.stringify(body))


## 送信はHttpJson経由で行い、タイムアウトと一時的失敗のリトライをそちらへ任せる
## (Architecture.md 6.1節)。認証切れはここで1度トークンを更新して再送する。
##
## **判定は401だけでなく403も含める。**Firestoreのセキュリティルールは
## `request.auth != null` を見て許可の可否を決めるため、期限切れ・無効な
## IDトークンは「認証されていない」扱いになり、実際にはIAM層の401ではなく
## ルール評価の403(PERMISSION_DENIED)として返ってくることが多い。401だけを
## 見ていると、期限切れのトークンのまま何度送っても403が返り続け、更新の機会が
## 一度も来ない(ルームマッチの山札・種の交換がここで止まり、対局が始まらないまま
## 「対戦相手を待っています」から進まなくなる不具合として現れていた)。
func _send(url: String, method: HTTPClient.Method, body_string: String) -> Array:
	await auth.ensure_fresh_token()
	var result: Array = await HttpJson.request_with_retry(
		self, url, method, _headers(), body_string
	)
	if result[0] == 401 or result[0] == 403:
		await auth.force_refresh()
		result = await HttpJson.request_with_retry(self, url, method, _headers(), body_string)

	last_error = "" if result[0] == 200 else str(result[2])
	return [result[0], result[1]]


func _headers() -> PackedStringArray:
	return PackedStringArray(
		["Content-Type: application/json", "Authorization: Bearer %s" % auth.id_token]
	)

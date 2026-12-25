class_name CardEffectPreview
extends MatchPane
## カードの能力の実演(GameDesign.md 9章)。本物の対局画面を枠の中で動かし、盤面と両者の情報帯だけを切り抜いて見せる。
##
## 台本は `CardEffectPlan` がカードから組み、段ごとに局面を作り直して1手ずつ指す。

## 1周を見終えた(撮影ツールが録り終わりを知るのに使う)。
signal cycle_finished

## 局面を見せてから指すまで / 演出が落ち着いてから次の段へ移るまで。
const LEAD_SECONDS := 0.7
const HOLD_SECONDS := 1.3
## 演出の終わりを待つ上限。演出が止まらない不具合があっても実演が固まらないようにする。
const SETTLE_LIMIT_SECONDS := 6.0
## 切り抜く盤面のまわりに残す余白。
const CROP_MARGIN := 8.0

var _card: CardData
## 見せる段を1つに絞る(キーワード辞書)。-1 ならそのカードの段をすべて見せる。
var _only_kind := -1
## 再生中の台本の世代。カードを差し替えたら古い台本のループを抜けさせる。
var _generation := 0


func _ready() -> void:
	super()
	if _card != null:
		_run.call_deferred(_generation)


func show_card(card: CardData, only_kind := -1) -> void:
	_card = card
	_only_kind = only_kind
	_generation += 1
	if is_node_ready() and card != null:
		_run.call_deferred(_generation)


func clear() -> void:
	_card = null
	_generation += 1
	_sync_updates()


## 盤面と両者の情報帯を囲む矩形(縦横どちらの配置でも同じ問い合わせで取れる)。
func _crop() -> Rect2:
	var layout: Variant = _layout()
	var rect: Rect2 = layout.table_rect
	rect = rect.merge(MatchBandPlan.foe(layout.portrait).area)
	rect = rect.merge(MatchBandPlan.own(layout.portrait).area)
	return rect.grow(CROP_MARGIN).intersection(Rect2(Vector2.ZERO, layout.screen_size))


func _busy() -> bool:
	return _card != null


func _run(generation: int) -> void:
	_sync_updates()
	while generation == _generation and is_inside_tree():
		# 隠れている間(図鑑を閉じた・別のタブ)は局面を進めない。
		if not is_visible_in_tree():
			await _wait(HOLD_SECONDS)
			continue
		_ensure_screen()
		var kinds := CardEffectPlan.kinds(_card)
		if _only_kind >= 0:
			kinds = [_only_kind]
		for kind in kinds:
			if generation != _generation:
				return
			await _play_step(kind, generation)
		if generation == _generation:
			cycle_finished.emit()


## 1段ぶん。待つたびに世代を確かめ、カードが差し替わっていたら古い台本の手を指さない。
func _play_step(kind: int, generation: int) -> void:
	# 前のカードの攻撃の途中で局面を作り直すと、駒の演出の続きが宙に浮くため、終わりを待つ。
	await _settle()
	if generation != _generation:
		return
	var actions := _lay(kind)
	await _wait(LEAD_SECONDS)
	for action in actions:
		if generation != _generation:
			return
		_screen._perform(action)
		await _settle()
	await _wait(HOLD_SECONDS)


## 段の局面を組み、指す手を返す。
func _lay(kind: int) -> Array[Dictionary]:
	_begin()
	var actions := CardEffectPlan.stage(_screen.state, _screen.my_side, _card, kind)
	_screen._adopt_hp()
	_screen.refresh()
	return actions


func _settle() -> void:
	var waited := 0.0
	while waited < SETTLE_LIMIT_SECONDS and is_inside_tree():
		if _screen.state == null:
			return
		# 出した札が場に着くまでも待つ(着く前に次の段へ移ると、何が出たか分からない)。
		if not _screen.strike_busy() and not _screen.effects.placing():
			return
		await get_tree().process_frame
		waited += get_process_delta_time()


func _wait(seconds: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(seconds).timeout

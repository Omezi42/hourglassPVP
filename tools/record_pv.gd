extends Control
## 対局・図鑑・タイトルの本物の画面を並べて動かす、撮影と計測の道具の土台(Architecture.md 10.20節)。
## `capture_match_layout.gd` / `record_match_motion.gd` / `record_store_screens.gd` /
## `bench/match_bench.gd` が継ぎ、`_run()` に自分の流れを書く。紹介PVそのものは `pv_film.gd` が撮る。

## 両者のデッキの構成札。
const DECK_IDS := [
	"drill",
	"lance",
	"wall",
	"sand",
	"grain",
	"shield",
	"glass",
	"poison",
	"hammer",
	"tempest",
	"dash",
	"sword"
]
## 手札の見栄え用(GameDesign.md 9章の対局画面には手札が要る)。
const HAND_IDS := ["hammer", "tempest", "poison", "glass", "shield"]

var title_screen: TitleScreen
var match_screen: CardMatchScreen
var list_screen: CardListScreen
var sand: PvCurtain


func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	_start_audio()
	var host := _screen_host()
	title_screen = load("res://scenes/title_screen.tscn").instantiate()
	title_screen.visible = false
	host.add_child(title_screen)
	match_screen = CardMatchScreen.new()
	match_screen.anchor_right = 1.0
	match_screen.anchor_bottom = 1.0
	match_screen.visible = false
	host.add_child(match_screen)
	list_screen = CardListScreen.new()
	list_screen.anchor_right = 1.0
	list_screen.anchor_bottom = 1.0
	list_screen.visible = false
	host.add_child(list_screen)
	sand = PvCurtain.new()
	host.add_child(sand)
	_build_captions()
	call_deferred("_run")


## 画面を置く先。SubViewport の中で動かす道具はここを差し替える。
func _screen_host() -> Node:
	return self


## 音はMain._ready()が準備するため、ここで同じ準備をする。音量はプレイヤーの設定ではなく
## 既定値で鳴らす(設定は保存しない)。BGMはクリック待ちの解錠を先に済ませて即座に流す。
func _start_audio() -> void:
	SoundBank._sfx_volume = SoundBank.DEFAULT_SFX_VOLUME
	SoundBank._bgm_volume = SoundBank.DEFAULT_BGM_VOLUME
	SoundBank.ensure_ready(self)
	MusicPlayer.ensure_ready(self)
	MusicPlayer.notify_user_gesture()
	MusicPlayer.play(MusicPlayer.Track.MATCH)


## 画面の手前へ重ねるもの。継ぐ側が足す。
func _build_captions() -> void:
	pass


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _card(id: String) -> CardData:
	return CardLibrary.find_by_id(id)


func _deck() -> Array:
	var cards: Array = []
	for id in DECK_IDS:
		cards.append(_card(id))
		cards.append(_card(id))
	return cards


func _unit(side: int, slot: int, id: String, health: int, attack: int) -> CardInstance:
	var inst := CardInstance.new(_card(id))
	inst.health = health
	inst.attack = attack
	inst.summoned_this_turn = false
	inst.attacks_this_turn = 0
	inst.flipped_this_turn = false
	match_screen.state.board[side][slot] = inst
	return inst


func _clear_board() -> void:
	var state := match_screen.state
	var my := match_screen.my_side
	var foe := MatchState.other_side(my)
	for side in [my, foe]:
		for slot in MatchState.BOARD_SIZE:
			state.board[side][slot] = null


## 手番の切り替わりで出る実況の幕(「対局開始」「あなたの番」)を出させない。
## 台本の途中で幕を挟まないための撮影専用の処置で、`_interactive` を
## 一瞬だけ倒して `CardMatchTurnFeed` の表示条件を外す(呼び出しは同期関数のため、
## この間にフレームが描かれることはない)。
func _quietly(call: Callable) -> void:
	var was_interactive: bool = match_screen._interactive
	match_screen._interactive = false
	call.call()
	match_screen._interactive = was_interactive


func _dress_hand(ids: Array) -> void:
	var hand: Array = []
	for id in ids:
		hand.append(_card(id))
	match_screen.state.hand[match_screen.my_side] = hand


## カメラ寄り。**駒そのものを基準点にして拡大する**ため、scaleが変わっても
## position/pivot_offset を動かし直さずに済む(scale=1へ戻せば必ず等倍の元の見た目に戻る)。
func _zoom_set_pivot(point: Vector2) -> void:
	match_screen.pivot_offset = point
	match_screen.position = Vector2.ZERO


func _setup_match() -> void:
	match_screen.start_cpu_match(_deck(), _deck())
	match_screen._opening.stop()
	# CPUに勝手に指させない(GameDesign.md仕様ではなく撮影の都合)。台本の手だけで進める。
	match_screen._cpu = null
	# 対局の勝敗・砂金・戦績・リプレイは実データへ書かない(Pitfalls.md「触れてはいけないもの」)。
	# 決着の後始末(CardMatchOutcome)は通さない。
	match_screen.state.match_ended.disconnect(match_screen._on_match_ended)
	_quietly(match_screen._on_mulligan_confirmed.bind([]))
	# 対局を開くと手札は隠れ、戻すのはマリガン画面が閉じる合図。前の場面を飛ばすと出ないので直接戻す。
	match_screen._hand.fade(true, 0.0)
	_dress_hand(HAND_IDS)
	var my := match_screen.my_side
	var foe := MatchState.other_side(my)
	match_screen.state.mana[my] = 7
	match_screen.state.max_mana[my] = 7
	match_screen.state.mana[foe] = 7
	match_screen.state.max_mana[foe] = 7
	match_screen.refresh()


## 1本ぶんの流れ。継ぐ側が書く。
func _run() -> void:
	pass


## 図鑑の一覧は `open()` で並び、足元の砂の丘は `settle()` で入る(どちらもゲームでは `Main` が呼ぶ)。
## 持っていないカードも見せ、撮る人の持ち物で変わる「収集 N / M種」は出さない(撮影専用の見せ方)。
func _open_almanac() -> void:
	list_screen._dune.owned = func(_card: CardData) -> bool: return true
	list_screen.open()
	list_screen.settle()
	list_screen._count.visible = false


## 一覧の器の絵は1コマに1枚ずつ後から焼かれ、流している間には追いつかないため、先に頼んでおく。
## 撮る前に `StillBaker.finish()` で出そろうのを待つ。
func _prepare_almanac() -> void:
	for card in CardLibrary.sorted_by_cost():
		AlmanacPiece.prepare(list_screen._dune._plan.tall, card)

class_name ChallengeScreen
extends SandScreen
## 関門と今週の主の画面の土台(GameDesign.md 27章「画面」、Architecture.md 10.15節)。
## 空に相手の砂時計、黒い板に相手の中身と「挑む」、手前の砂に使うデッキ。継いだ側は空に置く物だけを足す。

signal back_pressed
signal battle_requested(challenge: SoloChallenge)
signal deck_change_requested

const SHORT_DECK := HomePlank.SHORT_DECK
const BOSS_PRIZE := "倒すと 砂金 %d"
const WITH_CARD := "%s と %s"
const BACK_AT := Vector2(56.0, 60.0)
const BACK_PX := 34
const PORTRAIT_BACK_AT := Vector2(30.0, 80.0)
const PORTRAIT_BACK_PX := 44
## ヘッダーの右の1〜2行。
const HEAD_AT := Vector2(1228.0, 56.0)
const PORTRAIT_HEAD_AT := Vector2(692.0, 76.0)
const HEAD_PX := Vector2i(17, 15)
const PORTRAIT_HEAD_PX := Vector2i(22, 20)
const HEAD_STEP := 26.0
const PORTRAIT_HEAD_STEP := 30.0

var _back: SandWord
var _head := Control.new()
var _plank := ChallengePlank.new()
var _deck_row := DeckRow.new()


func _init(pose_name: String, title: String) -> void:
	super(pose_name)
	visible = false
	_back = SandWord.make_back(title)
	_back.pressed.connect(func() -> void: back_pressed.emit())
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.draw.connect(_draw_head)
	face.add_child(_head)
	face.add_child(_deck_row)
	face.add_child(_back)
	_plank.go_pressed.connect(func() -> void: battle_requested.emit(_challenge()))
	_deck_row.change_pressed.connect(func() -> void: deck_change_requested.emit())


func _ready() -> void:
	EscClose.attach(self, back_pressed.emit)
	_view.buried().add_child(_plank)
	var sand := PlankSand.new(_pose_name)
	_view.over_sand().add_child(sand)
	_plank.take_sand(sand)
	apply_orientation(ScreenOrientation.is_portrait())


## 開くたびに、使うデッキと進み具合を読み直す。
func open() -> void:
	_deck_row.reload()
	_show_challenge()


## 出し終えたとき(`Main` が呼ぶ)。
func opened() -> void:
	pass


## いま挑もうとしている1局。
func _challenge() -> SoloChallenge:
	return null


func _show_challenge() -> void:
	pass


## ヘッダーの右に出す行。2行目は砂色。
func _head_lines() -> PackedStringArray:
	return PackedStringArray()


## 主を倒すと届くもの。限定カードをまだ受け取っていなければ、砂金に並べる。
static func _boss_prize(uid: String, gold: int) -> String:
	var line := BOSS_PRIZE % gold
	var card := SoloProgress.next_card(uid, SoloRewards.BOSSES)
	return line if card.is_empty() else WITH_CARD % [line, SoloRewards.card_name(card)]


func _deck_ready() -> bool:
	return CardDeckSave.selected_deck().size() == MatchState.DECK_SIZE


func _compose() -> void:
	if not is_node_ready():
		return
	if portrait:
		_back.place(PORTRAIT_BACK_AT, PORTRAIT_BACK_PX)
	else:
		_back.place(BACK_AT, BACK_PX)
	_plank.arrange(portrait)
	_deck_row.arrange(portrait)
	_head.queue_redraw()


func _draw_head() -> void:
	var palette := SandPalette.today()
	var at := PORTRAIT_HEAD_AT if portrait else HEAD_AT
	var px := PORTRAIT_HEAD_PX if portrait else HEAD_PX
	var rows := _head_lines()
	for i in rows.size():
		var color := palette.soft if i == 0 else palette.accent
		var size_px := px.x if i == 0 else px.y
		SandText.line(_head, rows[i], at, size_px, color, HORIZONTAL_ALIGNMENT_RIGHT)
		at.y += PORTRAIT_HEAD_STEP if portrait else HEAD_STEP

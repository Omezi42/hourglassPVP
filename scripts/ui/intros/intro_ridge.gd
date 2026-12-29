class_name IntroRidge
extends SandTap
## みんなのデッキの一覧の、紹介1件(GameDesign.md 26章)。砂丘の尾根1本で、左の高い所に字、右の低い所に
## コストの高い5種の砂時計が立つ。触れると砂が明るくなって器がせり上がり、押すと尾根が沈む。

const VESSELS := 5
const FOOT_DROP := 3.0
const PRESS_DROP := 4.0
const HOVER_LIGHT := 0.07
## 奥へ離れるほど沈む色。
const FAR := Color(0.80, 0.78, 0.88)
## 上へ送られて、この濃さより薄れたら押せない。
const TOUCHABLE := 0.5
## 一覧が開くとき、下からせり上がる量。
const ENTER_DROP := 54.0
## 開く動きの中で、尾根が着く所と、器が左から順に立つ始まり・ずれ・1つの長さ(全体に対する比)。
const RIDGE_SHARE := 0.6
const STAND_FROM := 0.3
const STAND_SPREAD := 0.3
const STAND_SHARE := 0.4
const EASE := 0.4


## 向きごとの大きさ。高さは、右の低い所の尾根の線から。
class Look:
	extends RefCounted
	var wide: float
	## 最初の尾根の、右の低い所の画面の上の高さ。
	var first: float
	## 尾根の左上から、右の低い所までの高さ(器と盛り上がりが収まる)。
	var head: float
	## 左の盛り上がり。
	var rise: float
	## 次の尾根までの長さと、コメントが短いときの下限。
	var pitch: float
	var shortest: float
	var tall: float
	var step: float
	var right: float
	var name_at: Vector2
	var name_px: int
	var name_room: float
	var credit_drop: float
	var sub_px: int
	var comment_at: Vector2
	var comment_room: float
	var leading: float
	var pattern_scale: float

	static func landscape() -> Look:
		var look := Look.new()
		look.wide = 1280.0
		look.first = 232.0
		look.head = 116.0
		look.rise = 78.0
		look.pitch = 152.0
		look.shortest = 128.0
		look.tall = 104.0
		look.step = 92.0
		look.right = 1192.0
		look.name_at = Vector2(56.0, -42.0)
		look.name_px = 28
		look.name_room = 420.0
		look.credit_drop = 27.0
		look.sub_px = 17
		look.comment_at = Vector2(57.0, 17.0)
		look.comment_room = 600.0
		look.leading = 25.0
		look.pattern_scale = 1.0
		return look

	static func portrait() -> Look:
		var look := Look.new()
		look.wide = 720.0
		look.first = 296.0
		look.head = 122.0
		look.rise = 74.0
		look.pitch = 236.0
		look.shortest = 0.0
		look.tall = 92.0
		look.step = 74.0
		look.right = 664.0
		look.name_at = Vector2(32.0, -24.0)
		look.name_px = 34
		look.name_room = 300.0
		look.credit_drop = 43.0
		look.sub_px = 22
		look.comment_at = Vector2(33.0, 60.0)
		look.comment_room = 656.0
		look.leading = 33.0
		look.pattern_scale = 1.35
		return look


var intro: Dictionary
var _look: Look
var _kind := 0
var _rows: PackedStringArray
var _lacking := 0
var _stands: Array[DeckStand] = []
var _body := Node2D.new()
var _sand := TextureRect.new()
var _words := PaintedShape.new(_paint_words)
var _seen := 1.0


func _init(p_intro: Dictionary) -> void:
	super()
	intro = p_intro
	_lacking = CardDeckSave.shortage(intro["cards"])
	mouse_filter = Control.MOUSE_FILTER_PASS
	_sand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_body)
	var kinds := DeckDune.kinds_of(intro["cards"])
	for card in kinds.slice(-VESSELS):
		var stand := DeckStand.new(card, false, false)
		_stands.append(stand)
		_body.add_child(stand)
	add_child(_sand)
	add_child(_words)
	felt.connect(_respond)
	mouse_entered.connect(_lift_vessels.bind(true))
	mouse_exited.connect(_lift_vessels.bind(false))


## コメントの行数で決まる、次の尾根までの長さ。
static func advance(look: Look, comment: String) -> float:
	var rows := IntroWords.excerpt_rows(comment, look.sub_px, look.comment_room)
	return maxf(look.pitch - (IntroWords.EXCERPT_ROWS - rows) * look.leading, look.shortest)


func fit(look: Look, sand: IntroSand, kind: int) -> void:
	_look = look
	_kind = kind
	_rows = IntroWords.excerpt(intro["comment"], look.sub_px, look.comment_room)
	size = Vector2(look.wide, look.head + advance(look, intro["comment"]))
	_sand.texture = sand.texture_of(kind)
	_sand.size = sand.size_of(kind)
	for i in _stands.size():
		var x := look.right - (_stands.size() - 1 - i) * look.step
		var foot := IntroSand.crest_at(look, kind, x) + FOOT_DROP
		_stands[i].settle(Vector2(x, foot), look.tall)
	_words.repaint()


## 画面の上の高さで決まる見え方。`far` は奥へ離れた度合い、`seen` は上へ送られて残っている濃さ。
func shade(far: float, seen: float) -> void:
	_seen = seen
	_sand.self_modulate = Color.WHITE.lerp(FAR, far)
	modulate.a = seen
	visible = seen > 0.0


## 一覧が開くとき。0 = 砂の下、1 = 着いた。器は尾根が上がってから立つ。
func enter(gone: float) -> void:
	var up := ease(clampf(gone / RIDGE_SHARE, 0.0, 1.0), EASE)
	_body.position.y = ENTER_DROP * (1.0 - up)
	_sand.position.y = _body.position.y
	_words.position.y = _body.position.y
	_words.modulate.a = up
	# 砂が濃くなりきるまで、その下の器を出さない(透けて見えないように)。
	_sand.self_modulate.a = clampf(gone / STAND_FROM, 0.0, 1.0)
	_body.visible = gone >= STAND_FROM
	for i in _stands.size():
		var start := STAND_FROM + STAND_SPREAD * i / VESSELS
		_stands[i].rise(ease(clampf((gone - start) / STAND_SHARE, 0.0, 1.0), EASE))


func _has_point(point: Vector2) -> bool:
	if _seen < TOUCHABLE or not Rect2(Vector2.ZERO, _sand.size).has_point(point):
		return false
	if point.y > IntroSand.crest_at(_look, _kind, point.x):
		return true
	return _stands.any(func(stand: DeckStand) -> bool: return stand.body().has_point(point))


func _lift_vessels(on: bool) -> void:
	for stand in _stands:
		stand.hover(on)


func _respond() -> void:
	var drop := PRESS_DROP * _press
	for part: CanvasItem in [_body, _sand, _words]:
		part.set("position", Vector2(0.0, drop))
	_sand.modulate = Color.WHITE * (1.0 + HOVER_LIGHT * _hover * (1.0 - _press))
	_sand.modulate.a = 1.0


func _paint_words(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var ground := Vector2(0.0, _look.head)
	var at := ground + _look.name_at
	SandText.line(shape, intro["name"], at, _look.name_px, palette.text, left, _look.name_room)
	IntroWords.credit(shape, intro, at + Vector2(1.0, _look.credit_drop), _look.sub_px, _lacking)
	at = ground + _look.comment_at
	for row in _rows:
		SandText.line(shape, row, at, _look.sub_px, palette.text)
		at.y += _look.leading

class_name IntroDunes
extends Control
## みんなのデッキの一覧(GameDesign.md 26章)。紹介1件が尾根1本で、縦に送る。見えている尾根だけを作る
## (50件の器を全部置くと、絵の控えが端末の記憶を使い切るため)。

signal picked(intro: Dictionary)

## 送る範囲。右の余りは、送りの棒を端から離すぶん。
const AREA := Rect2(0.0, 116.0, 1274.0, 604.0)
const PORTRAIT_AREA := Rect2(0.0, 174.0, 714.0, 1106.0)
## 上へ送った尾根が薄れ始める所と、消える所(最初の尾根の高さから上へ)。
const FADE := Vector2(10.0, 74.0)
const PORTRAIT_FADE := Vector2(12.0, 92.0)
## いちばん奥の色から、手前の色になるまでの尾根の数。
const DEPTH_ROWS := 4.0
## 開くとき、奥から順に立つ1本ごとの遅れと、1本の長さ。
const ENTER_STAGGER := 0.045
const ENTER_SECONDS := 0.32


## 尾根1本ぶんの場所。`top` は右の低い所の、並びの中での高さ。
class Place:
	extends RefCounted
	var intro: Dictionary
	var top := 0.0
	var next := 0.0


var _portrait := false
var _look: IntroRidge.Look
var _sand: IntroSand
var _intros: Array = []
var _places: Array[Place] = []
var _ridges: Dictionary[int, IntroRidge] = {}
var _scroll := ScrollContainer.new()
var _field := Control.new()
var _entering: Tween


func _init(sand: IntroSand) -> void:
	_sand = sand
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# 上へ送った尾根は、範囲の端で切らずに空へ薄れさせる。
	_scroll.clip_contents = false
	_field.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_field)
	add_child(_scroll)
	TouchScroll.enable(_scroll)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: _sync())


func arrange(look: IntroRidge.Look, portrait: bool) -> void:
	_look = look
	_portrait = portrait
	var area := PORTRAIT_AREA if portrait else AREA
	position = area.position
	size = area.size
	_scroll.size = area.size
	SandScroll.dress(_scroll, 1.0, true)
	_build()


## 並べる。`moving` のとき、奥から順にせり上がる。
func show_intros(intros: Array, moving: bool) -> void:
	_intros = intros
	_scroll.scroll_vertical = 0
	_build()
	if not moving or _ridges.is_empty():
		return
	_enter(0.0)
	var seconds := ENTER_SECONDS + ENTER_STAGGER * (_ridges.size() - 1)
	_entering = create_tween()
	_entering.tween_method(_enter, 0.0, seconds, seconds)


func _enter(gone: float) -> void:
	for i: int in _ridges:
		_ridges[i].enter(clampf((gone - i * ENTER_STAGGER) / ENTER_SECONDS, 0.0, 1.0))


func _build() -> void:
	if _entering != null and _entering.is_valid():
		_entering.kill()
	for i: int in _ridges:
		_field.remove_child(_ridges[i])
		_ridges[i].queue_free()
	_ridges.clear()
	_places.clear()
	var at := _look.first - position.y
	for intro: Dictionary in _intros:
		var place := Place.new()
		place.intro = intro
		place.top = at
		at += IntroRidge.advance(_look, intro["comment"])
		place.next = at
		_places.append(place)
	_field.custom_minimum_size = Vector2(size.x, at)
	_sync()


## 見えている尾根だけを作り、奥の色と薄れを合わせる。
func _sync() -> void:
	if _look == null:
		return
	var fade := PORTRAIT_FADE if _portrait else FADE
	var shift := position.y - _scroll.scroll_vertical
	for i in _places.size():
		var y := _places[i].top + shift
		var seen := smoothstep(_look.first - fade.y, _look.first - fade.x, y)
		var shown := seen > 0.0 and y - _look.head < position.y + size.y
		if not shown:
			_drop(i)
			continue
		if not _ridges.has(i):
			_raise(i)
		var far := 1.0 - clampf((y - _look.first) / (_look.pitch * DEPTH_ROWS), 0.0, 1.0)
		_ridges[i].shade(far, seen)


func _raise(i: int) -> void:
	var ridge := IntroRidge.new(_places[i].intro)
	var last := i == _places.size() - 1
	ridge.fit(_look, _sand, IntroSand.LAST if last else i % IntroSand.KINDS)
	ridge.position = Vector2(0.0, _places[i].top - _look.head)
	ridge.pressed.connect(picked.emit.bind(ridge.intro))
	_ridges[i] = ridge
	_field.add_child(ridge)
	# 手前の尾根ほど後ろの子にする。
	var before := _ridges.keys().filter(func(other: int) -> bool: return other < i)
	_field.move_child(ridge, before.size())


func _drop(i: int) -> void:
	if _ridges.has(i):
		_ridges[i].queue_free()
		_field.remove_child(_ridges[i])
		_ridges.erase(i)

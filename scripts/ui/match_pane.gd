class_name MatchPane
extends Control
## 本物の対局画面(`CardMatchScreen`)を枠の中に映す土台(Architecture.md 10.6節)。能力の実演(`CardEffectPreview`)と
## 覚える画面の盤面(`GuideBoard`)が継ぐ。教材用の絵を別に持つと、対局画面と食い違った時点で誤った予習になるため。
##
## 対局は音を出さず(`CardMatchScreen.silent`)、操作も受けず、勝敗・戦績・ミッションへは何も書かない。

const MIN_SIZE := Vector2(320, 176)
## 対局画面はパスで読み、型を書かない。書くと対局画面の輪(約50本)がこのスクリプトと一緒に
## 起動の裏読み込みでコンパイルされ、タイトルが止まる(Architecture.md 4.0.6節)。
const MATCH_SCREEN_SCRIPT := "res://scripts/ui/card_match_screen.gd"
const SMALLEST_SCALE := 0.1

var _viewport: SubViewport
## `CardMatchScreen`。
var _screen: Control
var _view: TextureRect
## 対局画面をいま縦に組んであるか。
var _portrait := false


func _ready() -> void:
	# 置き場所によって使える高さが違うため、**呼び出し側が指定していれば尊重する**。
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = MIN_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_viewport = SubViewport.new()
	_viewport.gui_disable_input = true
	_viewport.size_2d_override_stretch = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_view = TextureRect.new()
	_view.texture = _viewport.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	resized.connect(_fit)
	visibility_changed.connect(_sync_updates)
	_fit()


## 映す範囲(対局画面の座標)。
func _crop() -> Rect2:
	return Rect2(Vector2.ZERO, _layout().screen_size)


## 映すものがあるか。
func _busy() -> bool:
	return _screen != null


## 対局画面は初めて見えている間に映すときに作る。画面を組み立てた時点で作ると、
## `Main.warm_up()` が分けて読む前に対局画面まわりのコンパイルが1コマに集まる(Architecture.md 4.0.6節)。
func _ensure_screen() -> void:
	if _screen != null:
		return
	_screen = (load(MATCH_SCREEN_SCRIPT) as GDScript).new()
	_screen.set("silent", true)
	_screen.size = CardMatchLayout.current().screen_size
	_viewport.add_child(_screen)
	_portrait = not ScreenOrientation.is_portrait()
	_fit()


## `CardMatchLayout`。
func _layout() -> Variant:
	return _screen.get("layout")


## 縦横が変わっていたら、対局画面を組み直す(座標の組は画面全体で1つなので、片方だけ残せない)。
func _turn() -> void:
	var portrait := ScreenOrientation.is_portrait()
	if portrait == _portrait and _layout().portrait == portrait:
		return
	_portrait = portrait
	_screen.apply_orientation(portrait)
	_screen.size = _layout().screen_size


func _fit() -> void:
	if _screen == null:
		return
	_turn()
	var crop := _crop()
	_view.size = size
	_screen.position = -crop.position
	_viewport.size_2d_override = Vector2i(crop.size)
	# 描く解像度は枠の大きさに合わせる(1280x720 を描いてから縮めない)。
	var fitting := minf(size.x / crop.size.x, size.y / crop.size.y)
	var pixels := maxf(fitting * ScreenOrientation.pixel_scale(), SMALLEST_SCALE)
	_viewport.size = Vector2i((crop.size * pixels).ceil())
	_sync_updates()


func _sync_updates() -> void:
	if _viewport == null:
		return
	var showing := _busy() and is_visible_in_tree()
	_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if showing else SubViewport.UPDATE_DISABLED
	)


## 局面を作り直す。CPUも持ち時間も持たない、操作を受けない対局を1つ作る。
func _begin() -> void:
	_screen._reset_for_new_match()
	_screen._interactive = false
	_screen._match_kind = CurrencyRules.MatchKind.NONE
	_screen.my_side = MatchState.Side.A
	_screen._begin_state(CardPresetDecks.basic(), CardPresetDecks.basic(), 1, false)
	_screen._cpu = null

class_name AccountFace
extends Control
## アカウント画面の空の左(GameDesign.md 14章)。日の中に選んだアイコン、その脇に称号と表示名。
## 表示名は、押すとその場で書き換えられる。

signal typed(text: String)
## 入力欄から離れた・Enterを押した。1字ごとには保存しない。
signal committed

const POSE := "account"
const HINT := "名前(10文字まで)"
const REFUSED := "この文字は使えません"
const FIELD := "表示名"
## 日の半径に対する、アイコンの半分の大きさ。
const EMBLEM := 0.62
const TURN_SECONDS := 0.22
const TURN_FROM := 0.86
const GRAINS := 80
const GRAIN_FALL := Vector2(0.0, 40.0)

var name_text: String:
	get:
		return _name.text
var _icon := ""
var _title := ""
var _refused := false
var _portrait := false
var _emblem := PaintedShape.new(_paint_emblem)
var _name := LineEdit.new()
var _grains := SandGrains.new()
var _turn: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.max_length = AccountService.DISPLAY_NAME_MAX_LENGTH
	_name.placeholder_text = HINT
	_name.text_changed.connect(_on_text_changed)
	_name.text_submitted.connect(func(_text: String) -> void: _name.release_focus())
	_name.focus_exited.connect(_on_left)
	MobileTextInput.wire(_name, FIELD)
	for part: CanvasItem in [_emblem, _name, _grains]:
		add_child(part)


func compose(portrait: bool) -> void:
	_portrait = portrait
	_emblem.position = SandLand.disc_of(POSE)
	_emblem.repaint()
	var box := _box()
	_name.position = box.position
	_name.size = box.size
	SandField.dress(_name, _name_px())
	queue_redraw()


func show_profile(name: String, icon_id: String, title_id: String) -> void:
	if _name.text != name:
		_name.text = name
	_refused = false
	_icon = icon_id
	_title = title_id
	_emblem.repaint()
	SandField.dress(_name, _name_px())
	queue_redraw()


## いまのアイコンが砂になって落ち、選んだアイコンが日の中に現れる。
func turn_to(icon_id: String) -> void:
	if icon_id == _icon:
		return
	_icon = icon_id
	var palette := SandPalette.today()
	var reach := SandLand.disc_radius_of(POSE) * EMBLEM
	var spray := SandGrains.spray(
		GRAINS, [palette.ink, palette.plate_hi], Vector2.ONE * reach, GRAIN_FALL
	)
	_grains.burst(_emblem.position, spray)
	_emblem.repaint()
	if _turn != null and _turn.is_valid():
		_turn.kill()
	_turn = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_turn.tween_property(_emblem, "modulate:a", 1.0, TURN_SECONDS).from(0.0)
	_turn.tween_property(_emblem, "scale", Vector2.ONE, TURN_SECONDS).from(Vector2.ONE * TURN_FROM)


func show_title(title_id: String) -> void:
	_title = title_id
	queue_redraw()


func _box() -> Rect2:
	return Rect2(292.0, 250.0, 396.0, 64.0) if _portrait else Rect2(352.0, 222.0, 262.0, 58.0)


## 長い名前は、欄に収まるまで字を縮める。
func _name_px() -> int:
	var words := _name.text if not _name.text.is_empty() else HINT
	return SandText.fit(words, 44 if _portrait else 38, _box().size.x - SandField.SIDE * 2.0)


func _on_text_changed(text: String) -> void:
	var kept := TextGlyphs.sanitize(text)
	_refused = kept != text
	if _refused:
		var caret := maxi(_name.caret_column - (text.length() - kept.length()), 0)
		_name.text = kept
		_name.caret_column = caret
	_name.add_theme_font_size_override("font_size", _name_px())
	queue_redraw()
	typed.emit(kept)


func _on_left() -> void:
	_refused = false
	queue_redraw()
	committed.emit()


func _draw() -> void:
	var palette := SandPalette.today()
	var box := _box()
	var small := 24 if _portrait else 18
	var at := Vector2(box.position.x + SandField.SIDE, box.position.y - small * 0.5)
	SandText.line(self, UserProfileLibrary.get_title_display(_title), at, small, palette.accent)
	if _refused:
		at.y = box.end.y + small * 1.5
		SandText.line(self, REFUSED, at, small, SandPalette.danger)


## 紋章は日を背にした影の色で、色のついた絵(すなえる)はそのままの色で描く。
func _paint_emblem(shape: PaintedShape) -> void:
	var texture := UserProfileLibrary.get_icon_texture(_icon)
	if texture == null:
		return
	var half := Vector2.ONE * SandLand.disc_radius_of(POSE) * EMBLEM
	var tint := SandPalette.today().ink if UserProfileLibrary.is_emblem(_icon) else Color.WHITE
	shape.draw_texture_rect(texture, Rect2(-half, half * 2.0), false, tint)

class_name CardViewPaint
extends RefCounted
## `CardView` の描画のうち、砂に残る印(くぼみ・輪)と、数字に重ねる予測、名前の下の1行の中身
## (Architecture.md 10.10.1節)。
##
## 状態(`unit` / `card` / `selected` / `unselect_amount` 等)は `CardView` に残し、ここは描画だけを持つ。
## 描く先は `canvas` で受け取る(くぼみは足元の層、予測は手前の層が呼ぶ)。

## 予測・添え字の札の地の濃さと、角・縁の太さ。
const GROUND_ALPHA := 0.95
const BADGE_CORNER := 4.0
const BADGE_LINE := 1.0
## 攻撃の予測の円の中の字(「破壊」と数字)。
const PREVIEW_DEAD_FONT := 14
const PREVIEW_HEALTH_FONT := 16
const PILL_HEIGHT := 30.0
const PILL_PADDING := 5.0
const PILL_HEAD_FONT := 20
const PILL_TAIL_FONT := 16
## くぼみ・輪の中心を、足元からどれだけ上げるか。
const GROUND_RAISE := 2.0
const RIM_DROP := 1.5
const RIM_WIDTH := 1.5
## 輪の大きさ(くぼみに対する比)。内側から 守護の二重・選択。
const GUARD_RINGS: Array[float] = [1.14, 1.30]
const GUARD_WIDTH := 3.0
const GUARD_ALPHA := 0.95
const SELECT_RING := 1.46
const SELECT_WIDTH := 4.0
## 空いたくぼみは、輪が大きいと隣へ掛かるため一回り小さくする。
const EMPTY_SELECT_RING := 1.12
const PIN_RING := 1.46
const PIN_WIDTH := 5.0
const RING_SEGMENTS := 48
## 輪の手前の切れ目と名前のあき。
const RING_NAME_GAP := 7.0
const READY_RING := 1.12
const READY_WIDTH := 1.6
const READY_ALPHA := 0.75
## 後ろの光(選択・乗せたとき)。器の胴の高さに広げる。
const HALO_RISE := 0.40
const HALO_RADII := Vector2(0.60, 0.62)
const HALO_ALPHA := 0.55
const HOVER_HALO := 0.18
const HOVER_HALO_OPERABLE := 0.34
## ターン終了で割れる駒のひび。ガラスの前に置く(器の枠に対する比)。
const CRACK_BOX := Vector2(0.26, 0.56)
const CRACK_DROP := 0.02
const CRACK_DARK := 2.4
const CRACK_LIT := 1.0
const CRACK_PATHS := [
	[Vector2(0.55, 0.05), Vector2(0.45, 0.3), Vector2(0.58, 0.5), Vector2(0.48, 0.8)],
	[Vector2(0.45, 0.3), Vector2(0.25, 0.4)],
	[Vector2(0.58, 0.5), Vector2(0.78, 0.6)],
]


## 砂に残る印。空いた枠のくぼみと、駒の足元の輪。
static func ground(view: CardView, canvas: CanvasItem) -> void:
	var ci := canvas.get_canvas_item()
	var at := Vector2(view.size.x * 0.5, CardView.FOOT_Y - GROUND_RAISE)
	var under := view.ground if view.ground != null else SandGround.loose()
	var rise: float = view.art_layer.rise
	if not view.stands() or view.striking or rise <= 0.0:
		_hollow(ci, at, under, 1.0)
		_select_ring(view, ci, at, EMPTY_SELECT_RING)
		return
	if rise < 1.0:
		_hollow(ci, at, under, 1.0 - rise)
	_halo(view, ci)
	if view._has_live_keyword(CardEnums.Keyword.GUARD):
		var white := Color(SandPalette.today().text, GUARD_ALPHA * view.guard_blink)
		for grow in GUARD_RINGS:
			_ring(view, ci, at, CardView.HOLLOW_RADIUS * grow, white, GUARD_WIDTH)
	elif view.ready_mark and not view.selected:
		var lit := Color((under.dust[0] as Color).lightened(0.5), READY_ALPHA)
		UiPaint.draw_ellipse_ring(
			ci, at, CardView.HOLLOW_RADIUS * READY_RING, lit, READY_WIDTH, RING_SEGMENTS
		)
	if view.pinned:
		var tone := SandPalette.today().accent
		_ring(view, ci, at, CardView.HOLLOW_RADIUS * PIN_RING, tone, PIN_WIDTH)
	_select_ring(view, ci, at, SELECT_RING)


## 空いた枠。奥が暗い浅い窪みと、手前の縁の細い照り。
static func _hollow(ci: RID, at: Vector2, under: SandGround, alpha: float) -> void:
	var dark := under.hollow
	(
		UiKit
		. vgrad(
			ci,
			UiKit.ellipse(at, CardView.HOLLOW_RADIUS),
			[
				[0.0, Color(dark, SandGround.HOLLOW_ALPHA.x * alpha)],
				[1.0, Color(dark, SandGround.HOLLOW_ALPHA.y * alpha)],
			],
			true
		)
	)
	UiPaint.draw_ellipse_ring(
		ci,
		at + Vector2(0.0, RIM_DROP),
		CardView.HOLLOW_RADIUS,
		Color(under.rim, under.rim.a * alpha),
		RIM_WIDTH,
		RING_SEGMENTS
	)


## 選択・対象の水色の輪。出るときは大きく薄い輪から締まり、取り消すと縮んで消える。
## 身構え(狙う指が乗った相手)のあいだは、濃さだけがゆっくり脈打つ。
static func _select_ring(view: CardView, ci: RID, at: Vector2, grow: float) -> void:
	var color := SandPalette.select
	var radius := CardView.HOLLOW_RADIUS * grow
	if view.selected:
		color.a = lerpf(CardViewRing.SELECT_START_ALPHA, 1.0, view.select_amount)
		radius *= lerpf(CardViewRing.SELECT_START_SCALE, 1.0, view.select_amount)
	elif view.unselect_amount > 0.01:
		color.a = view.unselect_amount
		radius *= lerpf(CardView.UNSELECT_SHRINK, 1.0, view.unselect_amount)
	else:
		return
	if view.brace:
		var pulse := (sin(view._brace_pulse) + 1.0) * 0.5
		color.a *= lerpf(CardView.BRACE_PULSE_MIN, CardView.BRACE_PULSE_MAX, pulse)
	if view.stands():
		_ring(view, ci, at, radius, color, SELECT_WIDTH)
	else:
		UiPaint.draw_ellipse_ring(ci, at, radius, color, SELECT_WIDTH, RING_SEGMENTS)


## 足元の輪。手前の弧は、駒の名前が入る幅だけ空ける(輪の線が名前の字を横切らないため)。
static func _ring(
	view: CardView, ci: RID, at: Vector2, radius: Vector2, color: Color, width: float
) -> void:
	var gap := minf(CardViewText.name_row_half(view) + RING_NAME_GAP, radius.x * 0.9)
	var name_top := CardViewText.name_baseline(view) - CardViewText.name_font(view)
	if at.y + radius.y + width < name_top:
		gap = 0.0
	var from := acos(gap / radius.x)
	if gap <= 0.0:
		UiPaint.draw_ellipse_ring(ci, at, radius, color, width, RING_SEGMENTS)
		return
	var points := PackedVector2Array()
	for i in RING_SEGMENTS + 1:
		var angle := lerpf(PI - from, TAU + from, float(i) / RING_SEGMENTS)
		points.append(at + Vector2(cos(angle), sin(angle)) * radius)
	ShapePaint.polyline(ci, points, color, width, true)


## 器の後ろの光。選んだ駒は水色、乗せただけの駒は薄い白。
static func _halo(view: CardView, ci: RID) -> void:
	var tall := CardView.BOARD_ART_SIDE
	var at := Vector2(view.size.x * 0.5, CardView.FOOT_Y - tall * HALO_RISE)
	if view.selected:
		var tone := Color(SandPalette.select, HALO_ALPHA * view.select_amount)
		UiKit.glow(ci, at, HALO_RADII * tall, tone)
	elif view._hovering and view.enabled:
		var alpha := HOVER_HALO_OPERABLE if view.operable else HOVER_HALO
		UiKit.glow(ci, at, HALO_RADII * tall, Color(SandPalette.today().text, alpha))


## 右上の小さな添え字(デッキ編集の「2/2」など)。
static func badge(view: CardView, rect: Rect2) -> void:
	var width := view._font.get_string_size(view.badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12.0
	var chip := Rect2(rect.size.x - width - 5, 5, width, 22)
	var ci := view.get_canvas_item()
	UiKit.fill(ci, UiKit.rr(chip, BADGE_CORNER), Color(SandPalette.today().plate_low, GROUND_ALPHA))
	UiKit.stroke(ci, UiKit.rr(chip, BADGE_CORNER), SandPalette.today().accent, BADGE_LINE)
	view.draw_string(
		view._font,
		chip.position + Vector2(6, 17),
		view.badge,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		15,
		SandPalette.today().accent
	)


## 「この攻撃の後どうなるか」を体力の数字の上へ出す。相打ちのため攻撃側にも出る。
## 数字の上は絵だけで文字が無く、名前とキーワードの行に掛からない。大きさは数字の倍率に合わせる。
static func preview(view: CardView, canvas: CanvasItem, anchor: Vector2) -> void:
	var health := view.preview_health
	var dead := view.preview_dead
	var fade := 1.0
	if health < 0:
		var closing := view.preview_fade
		if not closing.active:
			return
		health = closing.value
		dead = closing.dead
		fade = closing.amount
	var zoom := view.stat_scale * lerpf(CardView.UNSELECT_SHRINK, 1.0, fade)
	var color := SandPalette.danger if dead else SandPalette.select
	color.a *= fade
	var center := preview_center(anchor, view.stat_scale)
	var radius := CardView.PREVIEW_RADIUS * zoom
	var ci := canvas.get_canvas_item()
	ShapePaint.circle(ci, center, radius, Color(SandPalette.today().plate_low, GROUND_ALPHA * fade))
	ShapePaint.arc(ci, center, radius, 0.0, TAU, 20, color, UiKit.LINE_MIN * zoom)
	var text := "破壊" if dead else str(health)
	var px := roundi((PREVIEW_DEAD_FONT if dead else PREVIEW_HEALTH_FONT) * zoom)
	_centered(canvas, view._font, text, center, px, color)


## 予測の丸・札の中心。体力の数字の上へ、数字に `PREVIEW_TUCK` だけ食い込ませて置く。
static func preview_center(anchor: Vector2, zoom: float) -> Vector2:
	return anchor - Vector2(0, CardView.PREVIEW_RISE * zoom)


## 「反転」ボタンにカーソルがある間、攻撃力・体力の数字の上へ1枚ずつ札を出す
## (GameDesign.md 9章)。大きい数字が反転後、小さい数字がこの手番の終わりに砂が落ちた後。
static func flip_preview(view: CardView, canvas: CanvasItem) -> void:
	var forecast := view.flip_preview
	var health_after: int = forecast["health_after"]
	var attack_at := view.stats.at(false)
	var health_at := view.stats.at(true)
	var after := str(forecast["attack_after"])
	_forecast_pill(view, canvas, attack_at, forecast["attack"], after, false)
	var tail := "破壊" if health_after <= 0 else str(health_after)
	_forecast_pill(view, canvas, health_at, forecast["health"], tail, health_after <= 0)


static func _forecast_pill(
	view: CardView, canvas: CanvasItem, anchor: Vector2, now: int, after: String, dead: bool
) -> void:
	var font := view._font
	var head := str(now)
	var tail := "›" + after
	var head_width := font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, PILL_HEAD_FONT).x
	var tail_width := font.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, PILL_TAIL_FONT).x
	var face := Vector2(head_width + tail_width + PILL_PADDING * 2.0, PILL_HEIGHT)
	var center := preview_center(anchor, view.stat_scale)
	var rect := Rect2(center - face * 0.5, face)
	var palette := SandPalette.today()
	var ci := canvas.get_canvas_item()
	UiKit.fill(ci, UiKit.rr(rect, BADGE_CORNER), Color(palette.plate_low, GROUND_ALPHA))
	UiKit.stroke(ci, UiKit.rr(rect, BADGE_CORNER), SandPalette.select, UiKit.LINE_MIN)
	var at := Vector2(rect.position.x + PILL_PADDING, center.y + PILL_HEAD_FONT * 0.36)
	canvas.draw_string(
		font, at, head, HORIZONTAL_ALIGNMENT_LEFT, -1, PILL_HEAD_FONT, SandPalette.select
	)
	at.x += head_width
	var tone := SandPalette.danger if dead else palette.accent
	canvas.draw_string(font, at, tail, HORIZONTAL_ALIGNMENT_LEFT, -1, PILL_TAIL_FONT, tone)


## 「ターン終了」で割れる駒のひび。体力の溝のひびと同じ描き方(暗い筋 + 明るい筋)。
static func crack(view: CardView, canvas: CanvasItem) -> void:
	var tall := CardView.BOARD_ART_SIDE
	var box := CRACK_BOX * tall
	var corner := Vector2(
		view.size.x * 0.5 - box.x * 0.5, CardView.FOOT_Y - tall * (0.5 + CRACK_DROP) - box.y * 0.5
	)
	var ci := canvas.get_canvas_item()
	var dark := SandPalette.today().plate_low
	for path: Array in CRACK_PATHS:
		var points := PackedVector2Array()
		var lit := PackedVector2Array()
		for p: Vector2 in path:
			points.append(corner + box * p)
			lit.append(corner + box * p + Vector2(1.4, 0.0))
		ShapePaint.polyline(ci, points, dark, CRACK_DARK, true)
		ShapePaint.polyline(ci, lit, SandPalette.today().text, CRACK_LIT, true)


static func _centered(
	canvas: CanvasItem, font: Font, text: String, center: Vector2, px: int, color: Color
) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := center + Vector2(-width * 0.5, px * 0.36)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## 名前の下の1行。**語として見せるキーワードだけを語で出し**、それ以外は短い言い換えで
## 書く(GameDesign.md 6章)。1行しか無いので、全文は詳細パネルに任せる。
static func keyword_text(view: CardView) -> String:
	var words: PackedStringArray = []
	if view.card != null and view.card.cannot_attack:
		words.append("攻撃不可")
	if view.card != null and view.card.cannot_flip:
		words.append("反転不可")
	# 場に出ている駒は**その駒がいま持っている**キーワードを出す。CardData を直接見ると、
	# 効果で与えられたキーワードと、消された状態が面に出ない。
	for keyword in _live_keywords(view):
		if CardEnums.is_named(keyword):
			words.append(CardEnums.keyword_name(keyword))
		else:
			words.append(CardEnums.keyword_short_text(keyword))
	if view.unit != null and view.unit.silenced:
		return "効果なし" if words.is_empty() else " ".join(words)
	if words.is_empty() and not view.card.rules_text.is_empty():
		return view.card.category_name()
	return " ".join(words)


## いま持っているキーワード。手札のカードは定義そのまま、場の駒は付与・消去を反映する。
static func _live_keywords(view: CardView) -> Array:
	if view.unit != null:
		return view.unit.keywords()
	var found: Array = []
	for keyword in view.card.named_keywords():
		found.append(keyword)
	for keyword in view.card.plain_keywords():
		found.append(keyword)
	return found

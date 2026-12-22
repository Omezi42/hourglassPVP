class_name MatchBackdrop
extends Control
## 対局画面専用の下地(GameDesign.md 9章「対局画面の再構築」)。
## `ScreenBackdrop.PLAIN` の代わりに使い、「暗い石の広間に、吊りランプ1つで照らされた卓」
## という質感を足す。
##
## 描くのは背面から順に、床 → 石壁の気配 → 卓の中心の光だまり →
## 卓・手札・情報帯・行動の列への落ち影 → 四辺のビネット。吊りランプは子の `SwingingLamp`。
## `CardMatchScreen` の座標は**関数の中で実行時に読む**(Architecture.md 11章「class_nameを持つ2つのスクリプトが、
## 互いのconstをconstから参照してはいけない」)。

## 床の縦グラデーション。`ScreenBackdrop.STOPS` よりやや暖色寄り・やや暗め。
const FLOOR_STOPS := [
	[0.0, Color(0.05, 0.055, 0.085, 1.0)],
	[0.5, Color(0.075, 0.08, 0.12, 1.0)],
	[1.0, Color(0.03, 0.035, 0.06, 1.0)],
]
const FLOOR_GRAIN_ALPHA := 0.05

## 卓の中心に置く光だまり。同心の楕円を外へ向かって透明にしながら重ねる。
const GLOW_PEAK_ALPHA := 0.12
const GLOW_WIDTH_RATIO := 1.8
const GLOW_HEIGHT_RATIO := 1.5

## 四辺のビネット。`ScreenBackdrop._draw_vignette()` と同じ書き方(半透明の帯を
## 段階的に重ねる)を、上下左右の4辺すべてへ広げる。
const VIGNETTE_STEPS := 6
const VIGNETTE_WIDTH_RATIO := 0.18
const VIGNETTE_ALPHA := 0.45

## 石壁の気配(GameDesign.md 9章「対局画面の再構築」)。上端と左右の端にだけ薄く見せ、
## 床のグラデーションで上から被せて「見えるか見えないか」に落とす。
const WALL_TOP_HEIGHT := 120.0
const WALL_SIDE_WIDTH := 150.0
const WALL_TINT := Color(0.30, 0.36, 0.55)
const WALL_FADE_ALPHA := 0.55
const WALL_SEED_TOP := 7
const WALL_SEED_LEFT := 11
const WALL_SEED_RIGHT := 13

## 吊りランプ(唯一の光源)は揺れるため子の `SwingingLamp` が描く。光だまりはその真下へ置く。
const LAMP_GLOW_OFFSET_Y := -40.0

## 落ち影。光源は上・中央にあるものとして、影は真下へわずかにずらす。
const SHADOW_OFFSET := Vector2(0.0, 8.0)
const SHADOW_STEPS := 5
const SHADOW_GROW_MIN := 4.0
const SHADOW_GROW_MAX := 12.0
const SHADOW_ALPHA_MIN := 0.03
const SHADOW_ALPHA_MAX := 0.32
const SHADOW_CORNER_RADIUS := 18.0
const SHADOW_CORNER_SEGMENTS := 8
## 卓の影だけは、盤面が1つの卓であることを強調するためもう少し濃く広くする。
const TABLE_SHADOW_STEPS := 6
const TABLE_SHADOW_GROW_MAX := 26.0
const TABLE_SHADOW_ALPHA_MAX := 0.42

static var _glow_cache: GradientTexture2D

var _lamp: SwingingLamp
var _hand_shadow := true
var _action_shadow := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	_lamp = SwingingLamp.new()
	add_child(_lamp)


## 手札の面と行動の列の落ち影。面を出さない誘導対局では、影だけが残らないよう一緒に消す。
func show_shadows(hand: bool, action: bool) -> void:
	if hand == _hand_shadow and action == _action_shadow:
		return
	_hand_shadow = hand
	_action_shadow = action
	queue_redraw()


## 向きが変わった(`CardMatchArrange`)。縦では吊りランプを下ろさない(情報帯と直前の手に重なるため)。
func redraw_layout(layout: CardMatchLayout) -> void:
	_lamp.visible = not layout.portrait
	_lamp.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var ci := get_canvas_item()
	var rect := Rect2(Vector2.ZERO, size)
	_draw_floor(ci, rect)
	_draw_wall_hint(rect)
	_draw_glow_pool(ci)
	_draw_drop_shadows(ci)
	_draw_vignette()


func _draw_floor(ci: RID, rect: Rect2) -> void:
	var points := PackedVector2Array(
		[rect.position, Vector2(rect.end.x, 0.0), rect.end, Vector2(0.0, rect.end.y)]
	)
	UiPaint.fill_gradient_polygon(ci, points, rect, FLOOR_STOPS)
	UiPaint.apply_grain(ci, rect, FLOOR_GRAIN_ALPHA)


## 石の広間の気配。上端・左右の端だけへ薄い壁を描き、床の色を上から被せて沈める。
func _draw_wall_hint(rect: Rect2) -> void:
	var top_rect := Rect2(rect.position, Vector2(rect.size.x, WALL_TOP_HEIGHT))
	var left_rect := Rect2(rect.position, Vector2(WALL_SIDE_WIDTH, rect.size.y))
	var right_rect := Rect2(
		Vector2(rect.end.x - WALL_SIDE_WIDTH, rect.position.y),
		Vector2(WALL_SIDE_WIDTH, rect.size.y)
	)
	RoomPaint.wall(self, top_rect, WALL_SEED_TOP, WALL_TINT)
	RoomPaint.wall(self, left_rect, WALL_SEED_LEFT, WALL_TINT)
	RoomPaint.wall(self, right_rect, WALL_SEED_RIGHT, WALL_TINT)
	for wall_rect in [top_rect, left_rect, right_rect]:
		_fade_with_floor(wall_rect, rect.size.y)


## 壁の上へ、その位置に相当する床の色をalpha 0.55で被せて薄く沈める。
func _fade_with_floor(rect: Rect2, full_height: float) -> void:
	var t: float = clampf(rect.get_center().y / full_height, 0.0, 1.0)
	var color := UiPaint.sample_gradient(FLOOR_STOPS, t)
	draw_rect(rect, Color(color.r, color.g, color.b, WALL_FADE_ALPHA))


## 卓の後ろに広がる淡い光。空気そのものを暖色でわずかに持ち上げる。**吊りランプの真下にあたるよう、
## 中心を卓の中心より40px上へずらす**(GameDesign.md 9章「対局画面の再構築」)。
func _draw_glow_pool(_ci: RID) -> void:
	var table := CardMatchLayout.current().table_rect
	var center: Vector2 = table.get_center() + Vector2(0.0, LAMP_GLOW_OFFSET_Y)
	var half := Vector2(
		table.size.x * GLOW_WIDTH_RATIO * 0.5, table.size.y * GLOW_HEIGHT_RATIO * 0.5
	)
	# 同心の楕円を重ねると段が見えるため、放射状のグラデーションを1枚で敷く。
	draw_texture_rect(_glow_texture(), Rect2(center - half, half * 2.0), false)


static func _glow_texture() -> GradientTexture2D:
	if _glow_cache != null:
		return _glow_cache
	var gradient := Gradient.new()
	var amber := UiPalette.SAND
	gradient.set_color(0, Color(amber.r, amber.g, amber.b, GLOW_PEAK_ALPHA))
	gradient.set_color(1, Color(amber.r, amber.g, amber.b, 0.0))
	gradient.add_point(0.45, Color(amber.r, amber.g, amber.b, GLOW_PEAK_ALPHA * 0.45))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	_glow_cache = texture
	return texture


## 卓・手札・行動の列それぞれの下へ落ち影を敷く。
func _draw_drop_shadows(ci: RID) -> void:
	var layout := CardMatchLayout.current()
	_draw_shadow_layers(
		ci,
		layout.table_rect,
		TABLE_SHADOW_STEPS,
		SHADOW_GROW_MIN,
		TABLE_SHADOW_GROW_MAX,
		SHADOW_ALPHA_MIN,
		TABLE_SHADOW_ALPHA_MAX
	)
	if _hand_shadow:
		_draw_shadow_layers(
			ci,
			layout.hand_area,
			SHADOW_STEPS,
			SHADOW_GROW_MIN,
			SHADOW_GROW_MAX,
			SHADOW_ALPHA_MIN,
			SHADOW_ALPHA_MAX
		)
	# 情報帯は1枚の板ではなく器具の並びになったため、影は `PlayerInfoBar` が器具ごとに持つ。
	# ActionColumnPanel(真鍮枠の操作盤)と同じ矩形に合わせる。縦では行動の列を置かない。
	var action_rect := layout.action_panel_rect
	if not _action_shadow or not action_rect.has_area():
		return
	_draw_shadow_layers(
		ci,
		action_rect,
		SHADOW_STEPS,
		SHADOW_GROW_MIN,
		SHADOW_GROW_MAX,
		SHADOW_ALPHA_MIN,
		SHADOW_ALPHA_MAX
	)


## 1つの矩形ぶんの落ち影。大きく薄い層から小さく濃い層へ順に重ね、輪郭を柔らかくする。
func _draw_shadow_layers(
	ci: RID,
	rect: Rect2,
	steps: int,
	grow_min: float,
	grow_max: float,
	alpha_min: float,
	alpha_max: float
) -> void:
	var base_rect := Rect2(rect.position + SHADOW_OFFSET, rect.size)
	for i in steps:
		var t: float = float(i) / float(steps - 1) if steps > 1 else 1.0
		var grow := lerpf(grow_max, grow_min, t)
		var alpha := lerpf(alpha_min, alpha_max, t)
		var layer_rect := base_rect.grow(grow)
		var radius := SHADOW_CORNER_RADIUS + grow
		var points := UiPaint.rounded_rect_points_uniform(
			layer_rect, radius, SHADOW_CORNER_SEGMENTS
		)
		var color := Color(0.0, 0.0, 0.0, alpha)
		UiPaint.fill_gradient_polygon(ci, points, layer_rect, [[0.0, color], [1.0, color]])


## 端の落ち込み。`ScreenBackdrop._draw_vignette()` と同じ書き方を四辺すべてへ広げる。
func _draw_vignette() -> void:
	var band_x := size.x * VIGNETTE_WIDTH_RATIO / float(VIGNETTE_STEPS)
	var band_y := size.y * VIGNETTE_WIDTH_RATIO / float(VIGNETTE_STEPS)
	for i in VIGNETTE_STEPS:
		var alpha := VIGNETTE_ALPHA * float(VIGNETTE_STEPS - i) / float(VIGNETTE_STEPS)
		var shade := Color(0.0, 0.0, 0.0, alpha)
		draw_rect(Rect2(float(i) * band_x, 0.0, band_x, size.y), shade)
		draw_rect(Rect2(size.x - float(i + 1) * band_x, 0.0, band_x, size.y), shade)
		draw_rect(Rect2(0.0, float(i) * band_y, size.x, band_y), shade)
		draw_rect(Rect2(0.0, size.y - float(i + 1) * band_y, size.x, band_y), shade)

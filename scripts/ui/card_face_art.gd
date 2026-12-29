class_name CardFaceArt
extends Control
## 札の面(GameDesign.md 9章「カードの面」)。空・日・砂丘の一場面に器が立つ。砂術は砂に描いた模様。
##
## 組んだものは `picture()` が1枚の絵にして控える。名前・数字・紋章は対局中に変わるので、
## 絵には入れず `HandCardPaint` が上へ描く。長さはすべて「札の幅 = 118」を単位にする。

enum Face { FRONT, BACK }

const SHADER := preload("res://resources/shaders/card_face.gdshader")
const SPELL_DIR := "res://assets/spells"
const WIDTH := 118.0
## 砂地が始まる高さ(札の高さに対する比)。下に名前と2段の一言が入る。
const GROUND_RATIO := 0.652
## 絵が札の外へはみ出す量。上はレジェンドの器、ほかは影のぶん。
const BLEED_SIDE := 10.0
const BLEED_TOP := 20.0
const BLEED_BOTTOM := 14.0
const SHADOW_CORNER := 5.0
const SHADOW_BLUR := 10.0
const SHADOW_ALPHA := 0.5
## 器の高さ(砂地までの高さに対する比)と、足を砂へ沈める量。レジェンドだけ札の上へはみ出す。
const VESSEL_RATIO := 0.985
const LEGEND_VESSEL_RATIO := 1.13
const VESSEL_SINK := 2.0
## 1単位を何画素で焼くか。拡大して見せる場所だけ細かいほうを使う。
const FINENESS: Array[float] = [2.0, 4.0]
const SEED_RANGE := 997
const WARM_CARD := "sand"


## `size` の札に使う面の絵。`pixels` は画面に出る幅(画素)。置く場所は `picture_rect()`。
static func picture(
	card: CardData, size: Vector2, pixels: float, rank := StillBaker.Rank.NOW
) -> Texture2D:
	return _picture(card, Face.FRONT, size, pixels, rank)


## `picture()` の控えを手放す(どこにも出ていないときだけ)。
static func release(card: CardData, size: Vector2, pixels: float) -> void:
	StillBaker.release(_key(card, Face.FRONT, _face_size(size, pixels)))


## カードの裏。どのカードも同じ1枚。
static func back_picture(size: Vector2, pixels: float) -> Texture2D:
	return _picture(null, Face.BACK, size, pixels, StillBaker.Rank.NOW)


static func picture_rect(rect: Rect2) -> Rect2:
	var u := rect.size.x / WIDTH
	return rect.grow_individual(BLEED_SIDE * u, BLEED_TOP * u, BLEED_SIDE * u, BLEED_BOTTOM * u)


## 幅 `pixels` で出す札の中の器が使う、部品の段(`HourglassForms.request()` へ渡す)。
static func layer_step(size: Vector2, pixels: float) -> float:
	var height := grain(pixels) * WIDTH * size.y / size.x * GROUND_RATIO
	return HourglassForms.scale_for(height * VESSEL_RATIO)


## 幅 `pixels` で出す札の絵を焼く細かさ。同じ値なら同じ絵になる。
static func grain(pixels: float) -> float:
	return FINENESS[0] if pixels <= FINENESS[0] * WIDTH else FINENESS[1]


static func _face_size(size: Vector2, pixels: float) -> Vector2:
	return Vector2(WIDTH, roundf(WIDTH * size.y / size.x)) * grain(pixels)


static func _key(card: CardData, part: Face, face: Vector2) -> String:
	var id := card.id if part == Face.FRONT else "back"
	return "face|%s|%d|%d" % [id, part, int(face.y)]


static func _picture(
	card: CardData, part: Face, size: Vector2, pixels: float, rank: StillBaker.Rank
) -> Texture2D:
	var face := _face_size(size, pixels)
	var whole := picture_rect(Rect2(Vector2.ZERO, face))
	return StillBaker.render(
		_key(card, part, face),
		Vector2i(whole.size.ceil()),
		func() -> Control:
			var art := CardFaceArt.new()
			art.position = -whole.position
			art.size = face
			art.compose(card, part)
			return art,
		rank
	)


## 札の面・ガラス・仕上げのシェーダーのコンパイルを、サンドの札を1枚焼いて済ませる。
## シェーダーは `SHADER` などの定数が持ち続けるため、Web版でもコンパイルし直しにならない。
static func warm() -> void:
	picture(CardLibrary.find_by_id(WARM_CARD), CardView.HAND_SIZE_PX, CardView.hand_pixels())
	await StillBaker.finish()


func compose(card: CardData, part: Face) -> void:
	var u := size.x / WIDTH
	var ground := size.y / u * GROUND_RATIO
	var palette := SandPalette.of(_sand_of(card, part))
	add_child(_scene(card, part, palette, size, ground))
	if part == Face.BACK or not HourglassForms.has_vessel(card.art_key()):
		return
	var height := vessel_height(card, ground * u)
	var vessel := HourglassVessel.new()
	vessel.show_form(card.art_key(), height, height)
	vessel.pour_stats(card.initial_health(), card.initial_attack, card.total_sand)
	vessel.position = Vector2(size.x * 0.5, (ground + VESSEL_SINK) * u)
	add_child(vessel)


## 砂地までの高さが `ground` 画素の札に立つ、器の高さ。
static func vessel_height(card: CardData, ground: float) -> float:
	var legend := RarityPaint.marked(card) and card.rarity == CardEnums.Rarity.LEGENDARY
	return ground * (LEGEND_VESSEL_RATIO if legend else VESSEL_RATIO)


## 器を除いた札の面だけ(`HandCard` が育つ間の生の面に使う)。
static func scene(card: CardData, box: Vector2) -> ColorRect:
	var palette := SandPalette.of(_sand_of(card, Face.FRONT))
	return _scene(card, Face.FRONT, palette, box, box.y / box.x * WIDTH * GROUND_RATIO)


func _draw() -> void:
	var u := size.x / WIDTH
	UiKit.shadow(
		get_canvas_item(),
		Rect2(Vector2.ZERO, size),
		SHADOW_CORNER * u,
		SHADOW_BLUR * u,
		SHADOW_ALPHA
	)


static func _scene(
	card: CardData, part: Face, palette: SandPalette, box: Vector2, ground: float
) -> ColorRect:
	var u := box.x / WIDTH
	var face := ColorRect.new()
	face.size = box
	var look := ShaderMaterial.new()
	look.shader = SHADER
	face.material = look
	for key in [
		"sky_top",
		"sky_low",
		"haze",
		"far_lit",
		"far_shade",
		"sand_hi",
		"sand_mid",
		"sand_low",
		"disc_color"
	]:
		look.set_shader_parameter(key, palette.get(key))
	look.set_shader_parameter("plate", palette.plate_low)
	look.set_shader_parameter("px", box / u)
	look.set_shader_parameter("unit", u)
	look.set_shader_parameter("ground", ground)
	if part == Face.BACK:
		look.set_shader_parameter("mode", 2)
		return face
	look.set_shader_parameter("mode", 1 if card.is_spell else 0)
	look.set_shader_parameter("seed", float(card.id.hash() % SEED_RANGE))
	if RarityPaint.marked(card):
		var metal := RarityPaint.color(card.rarity)
		look.set_shader_parameter("rarity", card.rarity)
		look.set_shader_parameter("metal", Vector3(metal.r, metal.g, metal.b))
	if card.is_spell:
		var path := "%s/%s.png" % [SPELL_DIR, card.art_key()]
		if ResourceLoader.exists(path):
			look.set_shader_parameter("sdf", load(path))
	return face


static func _sand_of(card: CardData, part: Face) -> Color:
	if part == Face.BACK:
		return HourglassForms.DEFAULT_SAND
	return HourglassForms.sand_color(card.art_key())

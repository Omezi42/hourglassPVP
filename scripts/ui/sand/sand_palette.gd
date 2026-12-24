class_name SandPalette
extends RefCounted
## 1つの砂の色から、画面と札の色を全部作る(GameDesign.md 9章 / Architecture.md 10.24節)。
##
## 明るさの段は固定し、色相と鮮やかさだけを砂から取る(OKLCH)。どの砂の日でも、文字と面の
## 明るさの差が変わらないようにするため。`of()` で受け取り、作った組は控えて使い回す。

## 陰と夜が寄っていく色相(紫)。
const COOL_HUE := 285.0
const NIGHT_PULL := 0.62
const DUSK_PULL := 0.34
## 鮮やかすぎる砂は、画面の広い面では抑える。
const MAX_CHROMA := 0.122
const DEFAULT_KEY := "sand"

## 数値の色(コスト・攻撃力・体力)。砂の色が変わっても変えない。
static var cost := lch(0.50, 0.13, 256.0)
static var attack := lch(0.62, 0.135, 62.0)
static var health := lch(0.53, 0.19, 24.0)
## 選択・対象の水色と、相手・取り返せない操作の朱。
static var select := lch(0.88, 0.10, 215.0)
static var foe := lch(0.62, 0.19, 25.0)
static var danger := lch(0.76, 0.12, 25.0)
## 砂の上に書く、取り返せない操作と警告の字。
static var danger_ink := lch(0.42, 0.16, 25.0)
static var mana := lch(0.62, 0.13, 250.0)
static var good := lch(0.80, 0.13, 150.0)
## 暗い空に直に書く、コスト・攻撃力・体力の数字。
static var cost_ink := lch(0.76, 0.10, 250.0)
static var attack_ink := lch(0.80, 0.12, 74.0)
static var health_ink := lch(0.74, 0.14, 24.0)
static var _made := {}
static var _today: SandPalette
static var _today_key := DEFAULT_KEY

var sky_top: Color
var sky_low: Color
var haze: Color
var disc_color: Color
var far_lit: Color
var far_shade: Color
var mid_lit: Color
var mid_shade: Color
var sand_hi: Color
var sand_mid: Color
var sand_low: Color
## 砂の上の文字と、控えめな文字。
var ink: Color
var ink_soft: Color
## 板の上の縁・面・いちばん暗いところ。
var plate_top: Color
var plate_hi: Color
var plate_low: Color
## 暗い面の上の文字と、控えめな文字。
var text: Color
var soft: Color
var accent: Color
## 対局の2つの砂丘の、明るい所・中・陰。自分=日の側、相手=夜の側。
var warm: PackedColorArray
var cold: PackedColorArray


## 画面の色。「今日のカード」の砂の色から作る(GameDesign.md 26章)。読めないあいだはサンドの色。
static func today() -> SandPalette:
	if _today == null:
		_today = of(HourglassForms.sand_color(_today_key))
	return _today


## 今日のカードの絵のキー。立てる器も、この1枚。
static func today_key() -> String:
	return _today_key


static func set_today(art_key: String) -> void:
	_today_key = art_key if HourglassForms.has_vessel(art_key) else DEFAULT_KEY
	_today = of(HourglassForms.sand_color(_today_key))


static func of(sand: Color) -> SandPalette:
	if not _made.has(sand):
		_made[sand] = SandPalette.new(sand)
	return _made[sand]


func _init(sand: Color) -> void:
	var base := to_lch(sand)
	var chroma := minf(base.y, MAX_CHROMA)
	var hue := base.z
	var night := _toward_cool(hue, NIGHT_PULL)
	var dusk := _toward_cool(hue, DUSK_PULL)
	var air := 0.035 + chroma * 0.32
	sky_top = lch(0.205, air * 0.95, night)
	sky_low = lch(0.43, air * 1.35, dusk)
	haze = lch(0.52, air * 1.5, dusk)
	disc_color = lch(0.80, chroma * 0.72, hue)
	far_lit = lch(0.44, air * 1.35, dusk)
	far_shade = lch(0.335, air * 1.15, night)
	mid_lit = lch(0.56, chroma * 0.80, _toward_cool(hue, 0.12))
	mid_shade = lch(0.36, air * 1.2, dusk)
	sand_hi = lch(0.90, chroma * 0.70, hue)
	sand_mid = lch(0.815, chroma * 0.98, hue)
	sand_low = lch(0.715, chroma * 1.05, _toward_cool(hue, 0.06))
	ink = lch(0.215, air * 0.9, night)
	ink_soft = lch(0.36, air, night)
	plate_top = lch(0.36, air * 0.9, night)
	plate_hi = lch(0.235, air * 0.85, night)
	plate_low = lch(0.155, air * 0.7, night)
	text = lch(0.965, chroma * 0.10, hue)
	soft = lch(0.80, chroma * 0.22, hue)
	accent = lch(0.86, chroma * 0.95, hue)
	warm = [
		lch(0.80, chroma * 0.72, hue),
		lch(0.71, chroma * 0.86, _toward_cool(hue, NIGHT_PULL * 0.12)),
		lch(0.60, chroma * 0.84, _toward_cool(hue, NIGHT_PULL * 0.28)),
	]
	cold = [lch(0.46, air * 1.35, dusk), lch(0.385, air * 1.3, dusk), lch(0.30, air * 1.2, night)]


static func _toward_cool(hue: float, amount: float) -> float:
	return hue + rad_to_deg(angle_difference(deg_to_rad(hue), deg_to_rad(COOL_HUE))) * amount


## OKLCH(色相は度)から色を作る。画面で出せない色は端で止める。
static func lch(lightness: float, chroma: float, hue: float) -> Color:
	var a := chroma * cos(deg_to_rad(hue))
	var b := chroma * sin(deg_to_rad(hue))
	var l := pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3.0)
	var m := pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3.0)
	var s := pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3.0)
	var red := 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
	var green := -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
	var blue := -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
	var linear := Color(clampf(red, 0.0, 1.0), clampf(green, 0.0, 1.0), clampf(blue, 0.0, 1.0))
	return linear.linear_to_srgb()


## 色 → (明るさ, 鮮やかさ, 色相の度)。
static func to_lch(color: Color) -> Vector3:
	var c := color.srgb_to_linear()
	var l := pow(0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b, 1.0 / 3.0)
	var m := pow(0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b, 1.0 / 3.0)
	var s := pow(0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b, 1.0 / 3.0)
	var a := 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
	var b := 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
	var lightness := 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
	return Vector3(lightness, sqrt(a * a + b * b), rad_to_deg(atan2(b, a)))

extends RefCounted
## 砂の配色を、ゲームの外(攻略サイト・共有の画像)が読む「名前 → #色」の表にする(Architecture.md 10.21節)。

const KEYS: Array[String] = [
	"sky_top",
	"sky_low",
	"haze",
	"disc_color",
	"far_lit",
	"far_shade",
	"mid_lit",
	"mid_shade",
	"sand_hi",
	"sand_mid",
	"sand_low",
	"ink",
	"ink_soft",
	"plate_top",
	"plate_hi",
	"plate_low",
	"text",
	"soft",
	"accent",
]
const COLD_KEYS: Array[String] = ["cold_hi", "cold_mid", "cold_low"]


static func of_card(card_id: String) -> Dictionary:
	var made := SandPalette.of(HourglassForms.sand_color(card_id))
	var colors := {}
	for key in KEYS:
		colors[key] = hex(made.get(key))
	for i in COLD_KEYS.size():
		colors[COLD_KEYS[i]] = hex(made.cold[i])
	return colors


static func hex(color: Color) -> String:
	return "#" + color.to_html(false)

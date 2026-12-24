extends RefCounted
## 器の形のデータとカードの結びつきの検証(Architecture.md 10.19節)。
## 記述を直して作り直し忘れたものは `tools/check_forms.py` が見る。

## 形がまだ無いカードを許す。全カードの形がそろったら false にする(公開版へ出す条件)。
const PENDING_ALLOWED := true
const SPELL_DIR := "res://assets/spells"
const HALF_BOX := 220.0
## 紋章の抜けを見るときの大きさ。1画素が設計図の10目盛り。
const MARK_SCALE := 0.1
## 表の補間で出る面の高さのずれの上限(設計図の長さ。場の駒では1画素が約5)。
const LEVEL_TOLERANCE := 6.0
const CHECK_RATES: Array[float] = [0.08, 0.27, 0.5, 0.73, 0.95]
const CHECK_TURNS: Array[float] = [0.0, 0.2, 0.45, 1.0, 1.9, 2.6, PI]

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	var table: HourglassSandTable = load(HourglassForms.TABLE_PATH)
	_assert.call(table != null, "砂の色の表が読める")
	for art_id: String in table.entries.keys():
		var kind := table.texture_of(art_id)
		var known := kind.is_empty() or HourglassForms.KINDS.has(kind)
		_assert.call(known, "%s の砂の質感が既知(%s)" % [art_id, kind])

	var cards := CardLibrary.all_cards()
	_assert.call(cards.size() > 0, "カードが読める")
	var pending := 0
	for card in cards:
		var key := card.art_key()
		_assert.call(key == card.id, "%s が他のカードの絵を借りていない(%s)" % [card.id, key])
		var form := HourglassForms.form(key)
		if form == null:
			pending += 1
			_assert.call(PENDING_ALLOWED, "%s の形がある" % card.id)
			continue
		_assert.call(table.has(key), "%s の砂の色が表にある" % card.id)
		_assert.call(form.is_vessel() != card.is_spell, "%s が器と砂術を取り違えていない" % card.id)
		_assert.call(form.svg("mark").begins_with("<svg"), "%s の紋章が読める" % card.id)
		if card.is_spell:
			var pattern := "%s/%s.png" % [SPELL_DIR, key]
			_assert.call(ResourceLoader.exists(pattern), "%s の模様の絵がある" % card.id)
		else:
			_check_vessel(card.id, form)
	_check_levels()
	print("形がまだ無いカード: %d 枚" % pending)


func _check_vessel(id: String, form: HourglassFormData) -> void:
	for part in ["back", "front"]:
		_assert.call(form.svg(part).begins_with("<svg"), "%s の %s が読める" % [id, part])
	_assert.call(form.glass_widths.size() == 49, "%s のガラスの幅が49個ある" % id)
	var rows := form.levels.size() / (HourglassSandLevels.RATES * HourglassSandLevels.BYTES)
	_assert.call(rows == HourglassSandLevels.TURNS.size() * 2 + 1, "%s の砂の面の表がそろっている" % id)
	var widest := 0.0
	for width in form.glass_widths:
		widest = maxf(widest, width)
	_assert.call(absf(form.neck.x) + widest < HALF_BOX, "%s のガラスが左右の枠に収まる" % id)
	var fits := form.neck.y - form.room_height > 0.0
	fits = fits and form.neck.y + form.room_height < HourglassForms.FOOT_Y
	_assert.call(fits, "%s のガラスが上下の枠に収まる" % id)
	_assert.call(_mark_is_cut(form), "%s の紋章がガラスの形に抜けている" % id)


## 紋章の、上の部屋のまん中が透けているか。
func _mark_is_cut(form: HourglassFormData) -> bool:
	var image := Image.new()
	image.load_svg_from_string(form.svg(HourglassForms.MARK), MARK_SCALE)
	var room := form.neck + Vector2(HourglassForms.MARK_SIDE * 0.5, -form.room_height * 0.5)
	return is_zero_approx(image.get_pixelv(Vector2i(room * MARK_SCALE)).a)


## 表を引いた面の高さが、点を並べて数えた答えと合うか。砂と液を1種ずつ。
func _check_levels() -> void:
	for id: String in ["sand", "flask"]:
		var form := HourglassForms.form(id)
		var liquid := HourglassForms.sand_kind(id) == HourglassForms.LIQUID
		var worst := 0.0
		for turn in CHECK_TURNS:
			for rate in CHECK_RATES:
				var up := HourglassSandLevels.upper(form, rate, turn, 0.0)
				var low := HourglassSandLevels.lower(form, rate, turn, liquid)
				worst = maxf(worst, absf(up.z - _counted_level(form, true, rate, up)))
				worst = maxf(worst, absf(low.z - _counted_level(form, false, rate, low)))
		_assert.call(worst < LEVEL_TOLERANCE, "%s の砂の面の表が合っている(ずれ %.1f)" % [id, worst])


func _counted_level(form: HourglassFormData, up: bool, rate: float, sand: Vector4) -> float:
	var depths: Array[float] = []
	var gravity := Vector2(sand.x, sand.y)
	var side := Vector2(-gravity.y, gravity.x)
	for j in 48:
		var wide := maxf(form.glass_widths[j] - 7.0 * (1.0 if j > 3 else 0.6), 0.5)
		var y := form.room_height * (j + 0.5) / 48.0
		var x := -wide + 2.0
		while x < wide:
			var p := Vector2(x, -y if up else y)
			depths.append(p.dot(gravity) - sand.w * (sqrt(pow(p.dot(side), 2.0) + 60.0) - 7.7))
			x += 5.0
	depths.sort()
	var at := int(depths.size() * (1.0 - rate * HourglassSandLevels.FULL))
	return depths[clampi(at, 0, depths.size() - 1)]

class_name IntroWords
extends RefCounted
## 紹介1件の字(GameDesign.md 26章「みんなのデッキ(ゲーム内)」)。一覧の尾根と、開いた1件の画面で共用する。staticのみ。

const DATE := "%d月%d日"
const DATE_WITH_YEAR := "%d年%d月%d日"
const MORE := "…"
const EXCERPT_ROWS := 2
## 「…」の前に残さない字。
const LOOSE_END := "、。 "
const SECONDS_PER_MINUTE := 60
const LOCK_RADIUS := 0.62
const LOCK_GAP := 0.4
const LOCK_RISE := 0.36


## 紹介した人・紹介した日と、足りない枚数(`lacking` が0なら出さない)を1行で書く。
static func credit(item: CanvasItem, intro: Dictionary, at: Vector2, px: int, lacking := 0) -> void:
	var palette := SandPalette.today()
	at.x += SandText.line(item, intro["author_name"], at, px, palette.accent) + px
	at.x += SandText.line(item, date_text(intro["created_at"]), at, px, palette.soft) + px
	if lacking <= 0:
		return
	var radius := px * LOCK_RADIUS
	UiPaint.draw_lock(item, at + Vector2(radius, -px * LOCK_RISE), radius)
	at.x += radius * 2.0 + px * LOCK_GAP
	SandText.line(item, DeckSlot.SHORT % lacking, at, px, palette.soft)


## 端末の時差で直した日付。今年でなければ年も書く。
static func date_text(unix_time: int) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * SECONDS_PER_MINUTE
	var date := Time.get_date_dict_from_unix_time(unix_time + bias)
	if date["year"] == Time.get_date_dict_from_system()["year"]:
		return DATE % [date["month"], date["day"]]
	return DATE_WITH_YEAR % [date["year"], date["month"], date["day"]]


## `excerpt()` の行数。全件の高さを一度に決めるので、折る所を探さずに幅だけで求める。
static func excerpt_rows(text: String, px: int, room: float) -> int:
	var flat := _flat(text)
	if flat.is_empty():
		return 0
	return 1 if SandText.width_of(flat, px) <= room else EXCERPT_ROWS


## 2行までに切った文。切ったときは末尾を「…」にする。
static func excerpt(text: String, px: int, room: float) -> PackedStringArray:
	var flat := _flat(text)
	if flat.is_empty():
		return PackedStringArray()
	if SandText.width_of(flat, px) <= room * EXCERPT_ROWS:
		var whole := SandText.paragraph(flat, px, room)
		if whole.size() <= EXCERPT_ROWS:
			return whole
	var made := SandText.head_rows(flat, px, room, EXCERPT_ROWS)
	var last := made[-1]
	while not last.is_empty() and (last[-1] in LOOSE_END or _overflows(last, px, room)):
		last = last.left(-1)
	made[-1] = last + MORE
	return made


static func _flat(text: String) -> String:
	return " ".join(text.strip_edges().split("\n", false))


static func _overflows(row: String, px: int, room: float) -> bool:
	return SandText.width_of(row + MORE, px) > room


## 書いた人の改行を残した全文。
static func full(text: String, px: int, room: float) -> PackedStringArray:
	var made := PackedStringArray()
	for part in text.split("\n", false):
		made.append_array(SandText.paragraph(part, px, room))
	return made

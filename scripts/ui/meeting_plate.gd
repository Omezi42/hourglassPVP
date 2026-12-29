class_name MeetingPlate
extends Control
## 向かい合う2人の、片方の名前(アイコン・称号・表示名と、その下の行)。ルームマッチの部屋の中(`RoomLobby`)と
## 対局の前の場面(`CardMatchOpening`)が、同じ場所へ同じ姿で出す。

enum Seat { OWN, FOE }

const ICON_RIM := 2.0
const EMBLEM_RATIO := 1.5
## 使うデッキの名前を収める幅(日と器に重ならない幅)。
const DECK_ROOM := 300.0

var _plan: Plan
var _seat := Seat.OWN


## 片方のプレイヤーについて出すこと。空の欄は出さない。
class Player:
	extends RefCounted
	var icon_id := ""
	var title := ""
	var name := ""
	## 段位(ランクマッチだけ)。
	var standing := ""
	var theme := ""
	var emblem: Texture2D
	## 使うデッキの名前(部屋の中の、自分の席だけ)。
	var deck := ""


## 横と縦の座標の組。字の位置は足元の線。[0] が自分、[1] が相手。
class Plan:
	extends RefCounted
	var align: Array[HorizontalAlignment] = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT]
	var icon_at: Array[Vector2] = [Vector2(84, 166), Vector2(1196, 166)]
	var icon_radius := 36.0
	var text_x: Array[float] = [138.0, 1142.0]
	var title_y := 142.0
	var title_font := 17
	var name_y := 188.0
	var name_font := 42
	var note_y := 222.0
	var note_font := 20
	var note_pitch := 34.0
	var room := 380.0


static func plan(portrait: bool) -> Plan:
	var p := Plan.new()
	if portrait:
		p.align = [HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_CENTER]
		p.icon_at = [Vector2(190, 216), Vector2(530, 216)]
		p.icon_radius = 46.0
		p.text_x = [190.0, 530.0]
		p.title_y = 302.0
		p.title_font = 22
		p.name_y = 350.0
		p.name_font = 40
		p.note_y = 390.0
		p.note_font = 25
		p.note_pitch = 40.0
		p.room = 316.0
	return p


static func make(player: Player, seat: Seat, portrait: bool) -> MeetingPlate:
	var plate := MeetingPlate.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate._plan = plan(portrait)
	plate._seat = seat
	plate._write(player)
	return plate


func _write(player: Player) -> void:
	var p := _plan
	var palette := SandPalette.today()
	add_child(_make_icon(player.icon_id))
	_line([SandLine.piece(player.title, p.title_font, palette.soft)], p.title_y)
	_line([SandLine.piece(player.name, p.name_font, palette.text)], p.name_y)
	var y := p.note_y
	if not player.standing.is_empty():
		_line([SandLine.piece(player.standing, p.note_font, palette.accent)], y)
		y += p.note_pitch
	if not player.theme.is_empty():
		_write_theme(player, y)
	if not player.deck.is_empty():
		_line([SandLine.piece(player.deck, p.note_font, palette.accent)], y).room = DECK_ROOM


func _line(pieces: Array[SandLine.Piece], y: float) -> SandLine:
	var line := SandLine.new()
	line.align = _plan.align[_seat]
	line.room = _plan.room
	line.position = Vector2(_plan.text_x[_seat], y)
	line.write(pieces)
	add_child(line)
	return line


## テーマの紋章と名前。紋章は名前の左へ、2つで1つの並びとして揃える。
func _write_theme(player: Player, y: float) -> void:
	var px := _plan.note_font
	var palette := SandPalette.today()
	var side := px * EMBLEM_RATIO if player.emblem != null else 0.0
	var room := side + px * 0.4 if side > 0.0 else 0.0
	var line := _line([SandLine.piece(player.theme, px, palette.soft)], y)
	var x := _plan.text_x[_seat]
	var left := x
	match _plan.align[_seat]:
		HORIZONTAL_ALIGNMENT_LEFT:
			line.position.x += room
		HORIZONTAL_ALIGNMENT_CENTER:
			line.position.x += room * 0.5
			left = x - (line.width() + room) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			left = x - line.width() - room
	if side <= 0.0:
		return
	var mark := TextureRect.new()
	mark.texture = player.emblem
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.modulate = palette.accent
	mark.size = Vector2.ONE * side
	mark.position = Vector2(left, y - px * 0.36 - side * 0.5)
	add_child(mark)


func _make_icon(icon_id: String) -> PaintedShape:
	var radius := _plan.icon_radius
	var texture := UserProfileLibrary.get_icon_texture(icon_id)
	var icon := PaintedShape.new(
		func(shape: PaintedShape) -> void:
			var palette := SandPalette.today()
			var ci := shape.get_canvas_item()
			var rim := Vector2.ONE * (radius + ICON_RIM)
			UiKit.fill(ci, UiKit.ellipse(Vector2.ZERO, rim), palette.soft)
			UiKit.fill(ci, UiKit.ellipse(Vector2.ZERO, Vector2.ONE * radius), palette.plate_low)
			if texture != null:
				var half := Vector2.ONE * (radius - 1.0)
				shape.draw_texture_rect(texture, Rect2(-half, half * 2.0), false)
	)
	icon.position = _plan.icon_at[_seat]
	return icon

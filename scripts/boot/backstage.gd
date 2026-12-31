class_name Backstage
extends Node
## タイトルの裏で済ませる下ごしらえの道具(Architecture.md 4.0.6節)。何をどの順で済ませるかは `Main.warm_up()` が持つ。

## 下ごしらえの進み(0〜1)。
signal progressed(ratio: float)

## 1コマに読むスクリプトの予算。
const COMPILE_BUDGET_MSEC := 12
const REDRAWS := 2
## スクリプトを読む段が、下ごしらえの全体に占める割合。
const SCRIPT_SHARE := 0.7

var ratio := 0.0
## 読んだものを持っておく(誰も参照していないスクリプトは手放すとキャッシュから消える)。
var _held: Array[Resource] = []


## スクリプトを、参照される側から1コマ `COMPILE_BUDGET_MSEC` ずつ読む。
## 部品は `CardMatchScreen` を型で持たないため、1本ずつ別のコマでコンパイルできる。
func compile(paths: Array[String]) -> void:
	var next := 0
	while next < paths.size():
		var started := Time.get_ticks_msec()
		while next < paths.size() and Time.get_ticks_msec() - started < COMPILE_BUDGET_MSEC:
			_held.append(load(paths[next]))
			next += 1
		ratio = SCRIPT_SHARE * next / paths.size()
		progressed.emit(ratio)
		await get_tree().process_frame


## 不透明なタイトルの裏で画面を `REDRAWS` 回描かせる(映らない)。後から作った画面はタイトルより手前に並ぶので、
## 描いているあいだだけいちばん奥へ移す(手前のままでは、映り込み、タイトルへの1押しも奪う)。
## `in_use` が真を返したら(描いている間に本当に出された)、出したままにする。
## `keep_on` を渡すと、偽になったところで残りを描かずにやめる。
func draw(screen: Control, in_use: Callable, keep_on := Callable()) -> void:
	var was_visible := screen.visible
	var place := screen.get_index()
	screen.get_parent().move_child(screen, 0)
	screen.visible = true
	for i in REDRAWS:
		if keep_on.is_valid() and not keep_on.call():
			break
		_redraw_tree(screen)
		# 描いたコマを越えるまで待つ(ヘッドレスでは `frame_post_draw` が来ないため process_frame で数える)。
		await get_tree().process_frame
		await get_tree().process_frame
	screen.get_parent().move_child(screen, place)
	if not in_use.call(screen):
		screen.visible = was_visible


## 器の絵を1つずつ頼んで、描き終わりを待つ。`keep_on` が偽になったらやめる
## (まとめて頼むと、やめた後の動きを残った絵の仕事が止めるため)。
func paint(art_keys: Array, step: float, keep_on: Callable) -> void:
	for art_key: String in art_keys:
		if not keep_on.call():
			return
		HourglassForms.request([art_key], step)
		await StillBaker.finish()


func _redraw_tree(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).queue_redraw()
	for child in node.get_children():
		_redraw_tree(child)

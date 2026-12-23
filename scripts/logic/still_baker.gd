class_name StillBaker
extends RefCounted
## 動かない絵を1枚ずつ作って控える(Architecture.md 10.19節)。
##
## `render()` / `raster()` は**中身がまだ空の絵をその場で返し、出来上がったら同じ絵の中身だけを入れ替える**。
## 描いた側は描き直さなくてよく、画面は止まらずに1〜2コマで埋まる。
## 重ね描きを1枚にして描画の回数を減らし、縮めて出しても荒れないよう縮小版(mipmap)も持たせる。

enum Rank {
	## いま画面に出ている。
	NOW,
	## あとで使う(対局の前に両者のデッキぶんを頼んでおくときなど)。
	LATER,
}

## 画面へ描かない仕事に1コマで使ってよい時間(マイクロ秒)。超えたら次のコマへ回す。
const RASTER_BUDGET_USEC := 4000

static var _made: Dictionary = {}
static var _jobs: Array[Array] = [[], []]
static var _running := false


class Job:
	extends RefCounted
	## 空なら絵を返さない下ごしらえ(`later()`)。
	var key := ""
	var pixels: Vector2i
	var make: Callable
	var needs_drawing := false


## 組んだノードを1枚に描いた絵。`compose` は左上を原点に組んだ Control を返す。
static func render(
	key: String, pixels: Vector2i, compose: Callable, rank: Rank = Rank.NOW
) -> ImageTexture:
	return _ask(key, pixels, compose, true, rank)


## 画面へ描かずに作れる絵。`make` は Image を返す。
static func raster(
	key: String, pixels: Vector2i, make: Callable, rank: Rank = Rank.NOW
) -> ImageTexture:
	return _ask(key, pixels, make, false, rank)


## 絵を返さない下ごしらえ。前に頼んだ絵や下ごしらえと同じ順番で、1コマの時間の枠に収めて済ませる。
static func later(work: Callable) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var job := Job.new()
	job.make = work
	_queue(job, Rank.LATER)


## 前の画面が頼んだまま残っている絵を後回しにする。画面が替わる所で、新しい画面が絵を頼む前に呼ぶ。
## 後回しにした絵も、もう一度画面に出れば `_hurry()` が前へ戻す。
static func make_way() -> void:
	_jobs[Rank.LATER].append_array(_jobs[Rank.NOW])
	_jobs[Rank.NOW].clear()


## 控えを手放す。ほかで使っている絵と、まだ作っている途中の絵は残す。
static func release(key: String) -> void:
	if not _made.has(key) or (_made[key] as RefCounted).get_reference_count() > 1:
		return
	for jobs in _jobs:
		for job: Job in jobs:
			if job.key == key:
				return
	_made.erase(key)


## まだ作り終えていない仕事の数。
static func pending() -> int:
	return _jobs[Rank.NOW].size() + _jobs[Rank.LATER].size()


## 頼んだ絵が出そろうまで待つ。
static func finish() -> void:
	while _running:
		await (Engine.get_main_loop() as SceneTree).process_frame


static func _ask(
	key: String, pixels: Vector2i, make: Callable, needs_drawing: bool, rank: Rank
) -> ImageTexture:
	if _made.has(key):
		if rank == Rank.NOW:
			_hurry(key)
		return _made[key]
	var texture := ImageTexture.create_from_image(
		Image.create_empty(pixels.x, pixels.y, true, Image.FORMAT_RGBA8)
	)
	_made[key] = texture
	# ヘッドレスでは描かれない。
	if DisplayServer.get_name() == "headless":
		return texture
	var job := Job.new()
	job.key = key
	job.pixels = pixels
	job.make = make
	job.needs_drawing = needs_drawing
	_queue(job, rank)
	return texture


static func _queue(job: Job, rank: Rank) -> void:
	_jobs[rank].append(job)
	if not _running:
		_run()


## あとで使うつもりで頼んだ絵が、もう画面に出た。
static func _hurry(key: String) -> void:
	var later: Array = _jobs[Rank.LATER]
	for i in later.size():
		if (later[i] as Job).key == key:
			_jobs[Rank.NOW].append(later[i])
			later.remove_at(i)
			return


static func _run() -> void:
	_running = true
	var tree := Engine.get_main_loop() as SceneTree
	# 呼ばれるのは描画の途中なので、ノードを足せる次のコマまで待つ。
	await tree.process_frame
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tree.root.add_child(viewport)
	var started := Time.get_ticks_usec()
	while pending() > 0:
		var job: Job = _jobs[Rank.NOW if not _jobs[Rank.NOW].is_empty() else Rank.LATER].pop_front()
		if job.needs_drawing:
			_store(job.key, await _draw(viewport, job))
		elif job.key.is_empty():
			job.make.call()
		else:
			_store(job.key, job.make.call())
		if job.needs_drawing or Time.get_ticks_usec() - started >= RASTER_BUDGET_USEC:
			await tree.process_frame
			started = Time.get_ticks_usec()
	viewport.queue_free()
	_running = false


static func _store(key: String, image: Image) -> void:
	if not image.has_mipmaps():
		image.generate_mipmaps()
	(_made[key] as ImageTexture).set_image(image)


static func _draw(viewport: SubViewport, job: Job) -> Image:
	var node: Control = job.make.call()
	viewport.size = job.pixels
	viewport.add_child(node)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.remove_child(node)
	node.queue_free()
	return image

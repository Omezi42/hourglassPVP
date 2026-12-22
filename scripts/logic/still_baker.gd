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

## `raster()` の仕事に1コマで使ってよい時間(マイクロ秒)。超えたら次のコマへ回す。
const RASTER_BUDGET_USEC := 4000

static var _made: Dictionary = {}
static var _jobs: Array[Array] = [[], []]
static var _running := false


class Job:
	extends RefCounted
	var key: String
	var pixels: Vector2i
	var make: Callable
	var needs_drawing: bool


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
	_jobs[rank].append(job)
	if not _running:
		_run()
	return texture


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
		var image: Image
		if job.needs_drawing:
			image = await _draw(viewport, job)
		else:
			image = job.make.call()
		if not image.has_mipmaps():
			image.generate_mipmaps()
		(_made[job.key] as ImageTexture).set_image(image)
		if job.needs_drawing or Time.get_ticks_usec() - started >= RASTER_BUDGET_USEC:
			await tree.process_frame
			started = Time.get_ticks_usec()
	viewport.queue_free()
	_running = false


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

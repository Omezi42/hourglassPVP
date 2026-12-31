class_name SandLand
extends RefCounted
## 全画面でひと続きの地形(GameDesign.md 9章「画面の移り変わり」/ Architecture.md 10.24節)。staticのみ。
##
## 地形の絵は1組だけ描き、`SandView` を持つ画面が同じ絵を貼る。画面が替わっても地形はつながったまま動き、
## 画面の数だけ絵を持たずに済む。対局の画面と結果は、この上へ重なるため自分の `SandScene` を持つ。

const POSE_PATH := "res://resources/sand_poses/%s.tres"
const PORTRAIT := "_portrait"
const TRAVEL_SECONDS := 0.3

static var _scene: SandScene
static var _here := ""
## 日の場所や尾根を画面が決めた姿(「名前」または「名前_portrait」→ 姿の写し)。
static var _moved: Dictionary = {}
## 読んだ姿。持っておかないと、板や器を1つ置くたびにファイルから読み直す。
static var _poses: Dictionary[String, SandPose] = {}


static func scene() -> SandScene:
	if not is_instance_valid(_scene):
		_scene = SandScene.new()
		_scene.unseen = true
		_scene.visible = false
		_here = ""
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_scene)
	return _scene


## いまの地形を動かさずに `name` の姿にする。
static func settle(name: String) -> void:
	_here = name
	scene().show_pose(pose(name), SandPalette.today(), _area())


## `name` の姿へ動く。`way` は 1 で進む、-1 で戻る、0 でその場のまま(色だけが替わるとき)。
static func travel(name: String, way: int) -> void:
	_here = name
	scene().travel(pose(name), SandPalette.today(), _area(), way, TRAVEL_SECONDS)


## `name` の姿の日を `at` へ置く。いまの地形なら、その場で動く。
static func move_disc(name: String, at: Vector2) -> void:
	var key := _key(name)
	if not _moved.has(key):
		_moved[key] = pose(name).duplicate()
	var pose: SandPose = _moved[key]
	pose.disc_at = at
	if _here == name:
		scene().move_disc(at, pose.glow)


## `name` の姿の、いちばん手前の砂の尾根を画面が決める(戦績の砂丘)。地形は動かさない。
static func set_crest(name: String, crest: Array[Vector2]) -> void:
	var made: SandPose = pose(name).duplicate()
	var front: SandFront = made.fronts[-1].duplicate()
	front.crest = crest
	made.fronts = made.fronts.duplicate()
	made.fronts[-1] = front
	_moved[_key(name)] = made


## いまの地形が `name` なら、尾根をその場で `crest` の形にする(動かしているあいだ毎コマ呼ぶ)。
static func mold(name: String, crest: Array[Vector2]) -> void:
	set_crest(name, crest)
	if _here == name:
		scene().mold(pose(name))


## いまの地形が `name` なら、いちばん手前の砂へ一時の盛り上がりを足す。空で元に戻る。姿には残さない。
## 足せたら true(ほかの画面の地形になっているとき・画面の移り変わりのあいだは足せない)。
static func heap(name: String, extra: Array[Vector3]) -> bool:
	return _here == name and scene().heap(extra)


static func front_of(name: String, front: int) -> SandFront:
	return pose(name).fronts[front]


static func disc_of(name: String) -> Vector2:
	return pose(name).disc_at


static func disc_radius_of(name: String) -> float:
	return pose(name).disc_radius


static func front_count(name: String) -> int:
	return pose(name).fronts.size()


## いま地形を使っている画面。
static func here() -> String:
	return _here


## `name` の姿の、いちばん手前の砂(足元へ砂を寄せる物が使う)。
static func ground_of(name: String, front := -1) -> SandGround:
	var pose := pose(name)
	return SandGround.of(pose.fronts[front], SandPalette.today(), _area().y, pose.pattern_scale)


## `name` の姿。いまの向きのもの。
static func pose(name: String) -> SandPose:
	var key := _key(name)
	if _moved.has(key):
		return _moved[key]
	if not _poses.has(key):
		_poses[key] = load(POSE_PATH % key)
	return _poses[key]


static func _key(name: String) -> String:
	return name + (PORTRAIT if ScreenOrientation.is_portrait() else "")


static func _area() -> Vector2:
	return Vector2(ScreenOrientation.base_size())

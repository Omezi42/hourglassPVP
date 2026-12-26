class_name RulePages
extends RefCounted
## 遊び方(GameDesign.md 16章)の中身。章・見出し・文・見本をこの1箇所へ持ち、ページを増やすときはここへ1件足す。
## 見本の動かし方は `LessonStage` が持つ。

const CHAPTERS: Array[Dictionary] = [
	{
		"title": "勝ち方",
		"pages":
		[
			{
				"heading": "相手のHPを先に0にすれば勝ち",
				"body": "HPはおたがい24から始まります。砂時計を場に出し、相手を攻撃してHPを減らしていきます。",
				"act": LessonStage.Act.WIN,
				"glasses": [["boiler", 3, 7]],
			},
		],
	},
	{
		"title": "砂時計の読み方",
		"pages":
		[
			{
				"heading": "上の砂が体力、下の砂が攻撃力",
				"body": "2つを足した数が砂の数で、カードごとに決まっています。ほとんどの砂時計は、砂がすべて上にある姿で場に出るので、攻撃力は0から始まります。",
				"act": LessonStage.Act.READ,
				"glasses": [["sand", 4, 1]],
			},
		],
	},
	{
		"title": "砂が落ちる",
		"pages":
		[
			{
				"heading": "ターンが終わるたび、砂が1粒落ちる",
				"body": "自分のターンの終わりに、自分の砂時計の体力が1減り、攻撃力が1増えます。待つほど強くなりますが、体力が0になると砕けます。",
				"act": LessonStage.Act.DROP,
				"glasses": [["sand", 5, 0]],
			},
		],
	},
	{
		"title": "反転",
		"pages":
		[
			{
				"heading": "反転すると、体力と攻撃力が入れ替わる",
				"body":
				"マナは要りません。1体につき1ターンに1度までで、出したターンはできません。攻撃力が体力を上回ったら返すのが基本です。砕けかけの砂時計も、返せばまた長く戦えます。",
				"act": LessonStage.Act.FLIP,
				"glasses": [["sand", 1, 4]],
			},
			{
				"heading": "反転権で、相手の砂時計も返せる",
				"body":
				"反転権は、1回の対局で先手が2回、後手が3回使えます。敵味方どちらでも、出したばかりの砂時計でも返せます。体力の高い相手を返して弱らせ、同じ番の攻撃で砕くのが定石です。",
				"act": LessonStage.Act.FLIP_RIGHT,
				"glasses": [["gate", 6, 3], ["sand", 4, 1]],
			},
		],
	},
	{
		"title": "場に出す",
		"pages":
		[
			{
				"heading": "マナを払って、場の6枠へ出す",
				"body":
				"カードの左上の数字がコストです。マナは自分のターンが始まるたびに全部戻り、上限も1ずつ増えて7まで伸びます。出したターンは、攻撃も反転もできません。",
				"act": LessonStage.Act.PLAY,
				"glasses": [["crown", 6, 0]],
			},
		],
	},
	{
		"title": "攻撃",
		"pages":
		[
			{
				"heading": "砂時計どうしの攻撃は、相打ちになる",
				"body": "おたがいに、相手の攻撃力ぶんのダメージを受けます。相手の場に守護の砂時計がいなければ、相手を直接攻撃して、攻撃力のぶんだけHPを減らせます。",
				"act": LessonStage.Act.STRIKE,
				"glasses": [["sand", 3, 2], ["lock", 6, 2]],
			},
			{
				"heading": "落ちた砂は残り、ダメージの砂は消える",
				"body": "落ちた砂は攻撃力に変わるので、砂の数は同じままです。ダメージで砕けた砂は器の外へ消え、砂の数が減ります。",
				"act": LessonStage.Act.COMPARE,
				"glasses": [["sand", 4, 1], ["sand", 4, 1]],
			},
		],
	},
	{
		"title": "キーワード",
		"pages":
		[
			{
				"heading": "はじめに覚える言葉は4つ",
				"words":
				[
					CardEnums.Keyword.GUARD,
					CardEnums.Keyword.GLASS,
					CardEnums.Keyword.PIERCE,
					CardEnums.Keyword.QUICK,
				],
				"act": LessonStage.Act.WORDS,
				"cards": ["shield", "mirror", "drill", "dash"],
			},
		],
	},
	{
		"title": "対局の流れ",
		"pages":
		[
			{
				"heading": "はじめの手札は、1度だけ引き直せる",
				"body":
				"好きな枚数を選べます。選んだカードは、代わりを引いてから山札へ戻ります。そのカードがすぐに戻ってくることはありません。デッキは30枚で、同じカードは2枚まで入ります。",
				"act": LessonStage.Act.REDRAW,
				"cards": ["sand", "tower", "crown", "janus"],
				"redrawn": {1: "shield", 3: "dash"},
			},
			{
				"heading": "後手は1枚多く引き、コインも持つ",
				"body":
				"はじめの手札は、先手が3枚、後手が4枚です。コインを使うと、そのターンだけマナが1増えます。山札が無くなると、自分のターンが終わるたびに1ダメージを受けます。",
				"act": LessonStage.Act.BOARD,
				"board": "coin",
			},
		],
	},
]

static var _flat: Array[Dictionary] = []


## 全ページの並び。各ページに、属する章の番号(`chapter`)を添える。
static func pages() -> Array[Dictionary]:
	if _flat.is_empty():
		for chapter in CHAPTERS.size():
			for page: Dictionary in CHAPTERS[chapter]["pages"]:
				var entry := page.duplicate()
				entry["chapter"] = chapter
				_flat.append(entry)
	return _flat


static func titles() -> Array[String]:
	var found: Array[String] = []
	for chapter in CHAPTERS:
		found.append(chapter["title"])
	return found


## その章の先頭のページ。
static func first_page_of(chapter: int) -> int:
	return pages().find_custom(func(page: Dictionary) -> bool: return page["chapter"] == chapter)

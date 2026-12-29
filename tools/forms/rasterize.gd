extends SceneTree
## `build.py` が渡した SVG を PNG へ描く。引数は 仕事の JSON({scale, svgs})と書き出し先のフォルダ。


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	for key: String in job["svgs"]:
		var image := Image.new()
		image.load_svg_from_string(job["svgs"][key], job["scale"])
		image.save_png(args[1].path_join("%s.png" % key))
	quit()

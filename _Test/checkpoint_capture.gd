extends Node
# 營火與劇情文字的實機截圖（非 headless），用玩家自己的鏡頭拍。
# MODE=campfire：第 2 章，把玩家放到營火旁，拍點亮時和坐下拉遠後
# MODE=story：第 1 章起點，拍浮出的劇情文字
# 輸出到環境變數 SHOT_DIR（預設 res://Design/Screenshots/）
const CHAPTERS := {
	"campfire": preload("res://Scene/Chapters/Chapter2/Chapter2.tscn"),
	"story": preload("res://Scene/Chapters/Chapter1/Chapter1.tscn"),
}

var _chapter: Node
var _player: Player
var _t := 0.0
var _dir := ""
var _busy := false
var _shots: Array = []


func _ready() -> void:
	_dir = OS.get_environment("SHOT_DIR")
	if _dir == "":
		_dir = ProjectSettings.globalize_path("res://Design/Screenshots/")
	var mode := OS.get_environment("MODE")
	if mode == "":
		mode = "campfire"
	_chapter = CHAPTERS[mode].instantiate()
	add_child(_chapter)
	_player = _chapter.get_node("PlayerManager/Player")
	if mode == "campfire":
		var campfire: Campfire = _chapter.get_node("TerrainManager/C2_04_Rail/Campfire")
		_player.teleport.call_deferred(campfire.get_spawn_position())
		_shots = [[0.6, "c2_campfire_lit"], [3.5, "c2_campfire_zoom"]]
	else:
		_shots = [[1.6, "c1_story_text"]]


func _process(delta: float) -> void:
	_t += delta
	if _busy:
		return
	if _shots.is_empty():
		get_tree().quit()
		return
	var s: Array = _shots[0]
	if _t < s[0]:
		return
	_shots.pop_front()
	_busy = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	# 專案開了 HDR 2D，畫面紋理是線性色彩，存成 PNG 前要轉回 sRGB
	img.convert(Image.FORMAT_RGBA8)
	img.linear_to_srgb()
	img.save_png(_dir.path_join("%s.png" % s[1]))
	print("saved ", s[1])
	_busy = false

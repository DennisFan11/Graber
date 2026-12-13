extends Node
# 序章的實機截圖（非 headless）。輸出到環境變數 SHOT_DIR（預設 res://Design/Screenshots/）
const CHAPTER := preload("res://Scene/Chapters/Prologue/Prologue.tscn")

var _chapter: Node
var _player: Player
var _cam: Camera2D
var _t := 0.0
var _dir := ""
var _busy := false
# [時間, 名稱, 鏡頭中心（null = 玩家鏡頭）, 縮放]
var _shots := [
	[0.4, "p0_overview", Vector2(400, -1200), 0.24],
	[1.5, "p0_rim", null, 1.0],
	[5.0, "p0_fall", null, 1.0],
	[9.5, "p0_landing", null, 1.0],
]


func _ready() -> void:
	_dir = OS.get_environment("SHOT_DIR")
	if _dir == "":
		_dir = ProjectSettings.globalize_path("res://Design/Screenshots/")
	_chapter = CHAPTER.instantiate()
	_chapter.get_node("Exit").自動切換 = false
	add_child(_chapter)
	_player = _chapter.get_node("PlayerManager/Player")
	_cam = Camera2D.new()
	add_child(_cam)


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
	if s[2] == null:
		_player.get_camera().make_current()
	else:
		_cam.global_position = s[2]
		_cam.zoom = Vector2.ONE * s[3]
		_cam.make_current()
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

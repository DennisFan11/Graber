extends Node
# 第 1 章灰盒的實機截圖（非 headless）。輸出到環境變數 SHOT_DIR（預設 res://Design/Screenshots/）
const CHAPTER := preload("res://Scene/Chapters/Chapter1/Chapter1.tscn")

var _chapter: Node
var _cam: Camera2D
var _t := 0.0
var _dir := ""
# [時間, 名稱, 鏡頭中心（null = 玩家鏡頭）, 縮放, 是否關掉黑暗]
var _shots := [
	[1.5, "c1_start", null, 1.0, false],
	[2.0, "c1_overview", Vector2(1200, -620), 0.3, true],
	[2.5, "c1_shaft_lamp", Vector2(1640, -560), 1.0, false],
	[3.0, "c1_stairs", Vector2(1150, -80), 1.0, true],
]


func _ready() -> void:
	_dir = OS.get_environment("SHOT_DIR")
	if _dir == "":
		_dir = ProjectSettings.globalize_path("res://Design/Screenshots/")
	_chapter = CHAPTER.instantiate()
	add_child(_chapter)
	_cam = Camera2D.new()
	add_child(_cam)


func _process(delta: float) -> void:
	_t += delta
	if _shots.is_empty():
		get_tree().quit()
		return
	var s: Array = _shots[0]
	if _t < s[0]:
		return
	_shots.pop_front()
	var darkness: CanvasModulate = _chapter.get_node("Darkness")
	darkness.visible = not s[4]
	if s[2] == null:
		_chapter.get_node("PlayerManager/Player/RigidBody/Camera2D").make_current()
	else:
		# 把燈掛到豎井中段的掛鉤上，看掛著時的照明
		if s[1] == "c1_shaft_lamp":
			var lamp: Lamp = _chapter.get_node("TerrainManager/C1_01_Landing/Lamp")
			lamp.hang_on(_chapter.get_node("TerrainManager/C1_03_Shaft/Hook4"))
		_cam.global_position = s[2]
		_cam.zoom = Vector2.ONE * s[3]
		_cam.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	# 專案開了 HDR 2D，畫面紋理是線性色彩，存成 PNG 前要轉回 sRGB，不然會比遊戲裡暗很多
	img.convert(Image.FORMAT_RGBA8)
	img.linear_to_srgb()
	img.save_png(_dir.path_join("%s.png" % s[1]))
	print("saved ", s[1])

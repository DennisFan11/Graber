extends Node
# 第 2 章灰盒的實機截圖（非 headless）。輸出到環境變數 SHOT_DIR（預設 res://Design/Screenshots/）
const CHAPTER := preload("res://Scene/Chapters/Chapter2/Chapter2.tscn")

var _chapter: Node
var _cam: Camera2D
var _lamp: Lamp
var _t := 0.0
var _dir := ""
var _busy := false  # 正在等畫面畫完、存檔
# [時間, 名稱, 鏡頭中心, 縮放, 是否關掉黑暗, 燈的位置（null = 不動；"trolley" = 掛到滑輪上）]
var _shots := [
	[1.0, "c2_overview", Vector2(1040, -520), 0.42, true, null],
	[2.0, "c2_chimney_lit", Vector2(600, -360), 0.6, false, Vector2(520, -330)],
	[3.0, "c2_chasm", Vector2(880, -640), 0.75, false, Vector2(1060, -502)],
	[5.5, "c2_rail_lit", Vector2(1600, -660), 0.75, false, "trolley"],
]


func _ready() -> void:
	_dir = OS.get_environment("SHOT_DIR")
	if _dir == "":
		_dir = ProjectSettings.globalize_path("res://Design/Screenshots/")
	_chapter = CHAPTER.instantiate()
	add_child(_chapter)
	_lamp = _chapter.get_node("TerrainManager/C2_01_Entrance/Lamp")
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
	# 截圖前 1.5 秒把燈放好，讓晶石有時間長出來
	if _t >= s[0] - 1.5 and s[5] != null and not s.has("placed"):
		s.append("placed")
		if s[5] is String:
			var trolley: HookTrolley = _chapter.get_node("TerrainManager/C2_04_Rail/Trolley")
			_lamp.hang_on(trolley.get_hook())
		else:
			_lamp.freeze = true
			_lamp.global_position = s[5]
	if _t < s[0]:
		return
	_shots.pop_front()
	_chapter.get_node("Darkness").visible = not s[4]
	_cam.global_position = s[2]
	_cam.zoom = Vector2.ONE * s[3]
	_cam.make_current()
	_busy = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	# 專案開了 HDR 2D，畫面紋理是線性色彩，存成 PNG 前要轉回 sRGB，不然會比遊戲裡暗很多
	img.convert(Image.FORMAT_RGBA8)
	img.linear_to_srgb()
	img.save_png(_dir.path_join("%s.png" % s[1]))
	print("saved ", s[1])
	_busy = false

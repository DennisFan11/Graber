extends Node2D
# 營火與深淵重生測試（第 2 章）：
# 1. 還沒點營火就掉進深淵 → 回到章節起點
# 2. 走到營火 → 點亮、成為重生點；停下來 → 鏡頭拉遠
# 3. 再掉進深淵 → 回到營火旁
const CHAPTER := preload("res://Scene/Chapters/Chapter2/Chapter2.tscn")

var _chapter: Node
var _player: Player
var _cm: CheckpointManager
var _campfire: Campfire
var _abyss: ItemRespawnZone
var _start: Vector2
var _step := 0
var _t := 0.0


func _ready() -> void:
	_chapter = CHAPTER.instantiate()
	add_child(_chapter)
	_player = _chapter.get_node("PlayerManager/Player")
	_cm = _chapter.get_node("CheckpointManager")
	_campfire = _chapter.get_node("TerrainManager/C2_04_Rail/Campfire")
	_abyss = _chapter.get_node("TerrainManager/C2_04_Rail/Abyss")


func _body() -> Vector2:
	return _player.get_body().global_position


func _fail(msg: String) -> void:
	print("FAIL  %s  step=%d t=%.2f body=(%.0f,%.0f)" % [msg, _step, _t, _body().x, _body().y])
	print("RESULT FAILED")
	get_tree().quit(1)


func _next(msg: String) -> void:
	print("ok  %s  body=(%.0f,%.0f)" % [msg, _body().x, _body().y])
	_step += 1
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	match _step:
		0:
			if _t > 0.2:
				_start = _cm.get_spawn_position()
				_player.teleport(_abyss.global_position)
				_next("掉進深淵（還沒點營火）")
		1:
			if _body().distance_to(_start) < 40.0:
				_next("回到章節起點")
			elif _t > 0.5:
				_fail("沒有回到起點 (%.0f,%.0f)" % [_start.x, _start.y])
		2:
			if _t > 0.3:
				_player.teleport(_campfire.get_spawn_position())
				_next("走到營火")
		3:
			if _campfire.is_lit() and _cm.get_campfire() == _campfire:
				_next("營火點亮、成為重生點")
			elif _t > 0.5:
				_fail("營火沒有點亮 lit=%s" % _campfire.is_lit())
		4:
			var zoom := _player.get_camera().zoom.x
			if _campfire.is_zoomed() and zoom < 0.6:
				_next("坐下後鏡頭拉遠 zoom=%.2f" % zoom)
			elif _t > 4.0:
				_fail("鏡頭沒有拉遠 zoomed=%s zoom=%.2f speed=%.0f" % [
					_campfire.is_zoomed(), zoom, _player.get_body().linear_velocity.length()])
		5:
			_player.teleport(_abyss.global_position)
			_next("再掉進深淵")
		6:
			if _body().distance_to(_campfire.get_spawn_position()) < 40.0:
				_next("回到營火旁")
			elif _t > 0.5:
				_fail("沒有回到營火")
		7:
			print("PASS  營火與深淵重生")
			print("RESULT OK")
			get_tree().quit(0)

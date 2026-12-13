extends Node2D
# 量測攀爬能力，給關卡尺寸參考（不是 pass/fail 測試）。
# PROBE=wall：從半空抓住右邊的垂直牆，雙手爬 10 秒，印出上升高度
# PROBE=step：右手拿燈，左手單手爬高度 STEP_H 的岩台
const PLAYER := preload("res://GameLoop/PlayerManager/player/Player.tscn")
const TERRAIN := preload("res://GameLoop/TerrainManager/Terrains/TerrainBase.tscn")
const LAMP := preload("res://GameLoop/Items/Lamp/Lamp.tscn")

var _player: Player
var _bot: ClimbBot
var _t := 0.0
var _probe := ""
var _step_h := 0.0
var _lamp: Lamp
var _start_y := 0.0
var _lip := Vector2.ZERO
var _done_at := -1.0


func _ready() -> void:
	_probe = OS.get_environment("PROBE")
	_step_h = float(OS.get_environment("STEP_H")) if OS.get_environment("STEP_H") != "" else 60.0
	if _probe == "wall":
		_add([Vector2(40, -3000), Vector2(400, -3000), Vector2(400, 3000), Vector2(40, 3000)])
	else:
		_add([Vector2(-600, 50), Vector2(600, 50), Vector2(600, 150), Vector2(-600, 150)])
		# 左邊一階岩台
		_lip = Vector2(-40, 50 - _step_h)
		_add([Vector2(-600, _lip.y), _lip, Vector2(-40, 50), Vector2(-600, 50)])
		_lamp = LAMP.instantiate()
		_lamp.position = Vector2(30, 40)
		add_child(_lamp)
	_player = PLAYER.instantiate()
	add_child(_player)
	_bot = ClimbBot.new(_player)


func _add(points: Array) -> void:
	var t := TERRAIN.instantiate()
	t.polygon = PackedVector2Array(points)
	add_child(t)


func _physics_process(delta: float) -> void:
	_t += delta
	var body := _player.get_body()
	if _probe == "wall":
		if _t < 0.05:
			_start_y = body.global_position.y
		_bot.climb_wall(delta, 40.0, 1.0)
	else:
		if _t < 1.0:
			_bot.reach(1, _lamp.global_position)
			ClimbBot.grab(1, _t > 0.4)
			_start_y = body.global_position.y
			return
		ClimbBot.grab(1, true)
		_bot.reach(1, body.global_position + Vector2(30, -20))
		if _bot.one_hand_step(delta, 0, _lip, -1.0) and _done_at < 0.0:
			_done_at = _t
			print("ON TOP after %.1fs" % (_t - 1.0))
	if fmod(_t, 1.0) < delta or (OS.get_environment("VERBOSE") != "" and fmod(_t, 0.2) < delta):
		var hl := _player.get_hand(0)
		var hr := _player.get_hand(1)
		print("t=%.1f rise=%.0f body=(%.0f,%.0f) L=%s(%.0f,%.0f) R=%s(%.0f,%.0f) holding=%s" % [
			_t, _start_y - body.global_position.y, body.global_position.x, body.global_position.y,
			RigidHand.GRAB_TYPE.keys()[hl.grab_type], hl.global_position.x, hl.global_position.y,
			RigidHand.GRAB_TYPE.keys()[hr.grab_type], hr.global_position.x, hr.global_position.y,
			_lamp != null and _lamp.is_held()])
	if _t > 11.0 or (_done_at > 0.0 and _t > _done_at + 1.0):
		get_tree().quit()

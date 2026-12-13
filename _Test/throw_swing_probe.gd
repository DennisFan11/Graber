extends Node2D
# 量測丟燈和甩盪跳的距離，給第 2 章關卡尺寸參考（不是 pass/fail 測試）。
# PROBE=throw REL=秒：站在地上右手拿燈，往後拉再往前上甩，甩出 REL 秒後放開扳機，印出燈落地的位置
# PROBE=swing REL=秒：左手抓住天花板的握點，把身體拉到左後方再往右前甩，REL 秒後放手，印出身體落地的位置
const PLAYER := preload("res://GameLoop/PlayerManager/player/Player.tscn")
const TERRAIN := preload("res://GameLoop/TerrainManager/Terrains/TerrainBase.tscn")
const LAMP := preload("res://GameLoop/Items/Lamp/Lamp.tscn")
const FLOOR_Y := 50.0

var _player: Player
var _bot: ClimbBot
var _lamp: Lamp
var _probe := ""
var _rel := 0.1
var _t := 0.0
var _swing_t := -1.0
var _released_at := -1.0
var _release_pos := Vector2.ZERO
var _release_vel := Vector2.ZERO
var _peak_y := INF
var _start_floor: Node


func _ready() -> void:
	_probe = OS.get_environment("PROBE")
	if OS.get_environment("REL") != "":
		_rel = float(OS.get_environment("REL"))
	_add([Vector2(-600, FLOOR_Y + 300), Vector2(3000, FLOOR_Y + 300), Vector2(3000, FLOOR_Y + 400), Vector2(-600, FLOOR_Y + 400)])
	if _probe == "swing":
		# 頭上一塊小岩塊當握點，下面 300 px 才是地板
		_add([Vector2(-20, -40), Vector2(20, -40), Vector2(20, -12), Vector2(-20, -12)])
		# 起始站的小平台，抓住岩塊後拿掉
		_start_floor = _add([Vector2(-30, FLOOR_Y), Vector2(30, FLOOR_Y), Vector2(30, FLOOR_Y + 20), Vector2(-30, FLOOR_Y + 20)])
	else:
		_add([Vector2(-600, FLOOR_Y), Vector2(200, FLOOR_Y), Vector2(200, FLOOR_Y + 300), Vector2(-600, FLOOR_Y + 300)])
		_lamp = LAMP.instantiate()
		_lamp.position = Vector2(30, 40)
		add_child(_lamp)
	_player = PLAYER.instantiate()
	add_child(_player)
	_bot = ClimbBot.new(_player)


func _add(points: Array) -> Node:
	var t := TERRAIN.instantiate()
	t.polygon = PackedVector2Array(points)
	add_child(t)
	return t


func _physics_process(delta: float) -> void:
	_t += delta
	if _probe == "swing":
		_run_swing()
	else:
		_run_throw()
	if _t > 8.0:
		print("TIMEOUT")
		get_tree().quit()


func _run_throw() -> void:
	if _t < 1.0:
		_bot.reach(1, _lamp.global_position)
		ClimbBot.grab(1, _t > 0.4)
		return
	if _swing_t < 0.0:
		# 往後下方蓄力
		ClimbBot.grab(1, true)
		ClimbBot.stick(1, Vector2(-1, 0.5).normalized())
		if _t > 1.5:
			_swing_t = _t
		return
	if _released_at < 0.0:
		ClimbBot.stick(1, Vector2(1, -1).normalized())
		if _t - _swing_t >= _rel:
			ClimbBot.grab(1, false)
			_released_at = _t
			_release_pos = _lamp.global_position
			_release_vel = _player.get_hand(1).linear_velocity
		return
	ClimbBot.stick(1, Vector2.ZERO)
	_peak_y = minf(_peak_y, _lamp.global_position.y)
	if _lamp.linear_velocity.length() < 5.0 and _t - _released_at > 0.5:
		print("THROW rel=%.2f vel=(%.0f,%.0f) 落點=(%.0f,%.0f) 水平距離=%.0f 最高比放手處高=%.0f" % [
			_rel, _release_vel.x, _release_vel.y, _lamp.global_position.x, _lamp.global_position.y,
			_lamp.global_position.x - _release_pos.x, _release_pos.y - _peak_y])
		get_tree().quit()


func _run_swing() -> void:
	var body := _player.get_body()
	if _t < 1.0:
		# 左手往上抓岩塊
		_bot.reach(0, Vector2(0, -14))
		ClimbBot.grab(0, _t > 0.3)
		return
	if is_instance_valid(_start_floor):
		if not _bot.is_grabbing(0):
			print("SWING 沒抓到岩塊 hand=(%.0f,%.0f)" % [_bot.hand_pos(0).x, _bot.hand_pos(0).y])
			get_tree().quit()
			return
		_start_floor.queue_free()
	if _swing_t < 0.0:
		# 身體被拉到握點左下方
		ClimbBot.grab(0, true)
		ClimbBot.stick(0, Vector2(-1, 0.4).normalized())
		if _t > 1.8:
			_swing_t = _t
		return
	if _released_at < 0.0:
		ClimbBot.grab(0, true)
		ClimbBot.stick(0, Vector2(1, -0.3).normalized())
		if _t - _swing_t >= _rel:
			ClimbBot.grab(0, false)
			_released_at = _t
			_release_pos = body.global_position
			_release_vel = body.linear_velocity
		return
	ClimbBot.stick(0, Vector2.ZERO)
	_peak_y = minf(_peak_y, body.global_position.y)
	if body.global_position.y > FLOOR_Y + 270.0:
		print("SWING rel=%.2f vel=(%.0f,%.0f) 放手處=(%.0f,%.0f) 落地 x=%.0f 水平距離=%.0f 最高比放手處高=%.0f" % [
			_rel, _release_vel.x, _release_vel.y, _release_pos.x, _release_pos.y, body.global_position.x,
			body.global_position.x - _release_pos.x, _release_pos.y - _peak_y])
		get_tree().quit()

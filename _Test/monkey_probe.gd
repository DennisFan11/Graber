extends Node2D
# 量測抓著天花板晶石橫移的能力（不是 pass/fail 測試）。
# GAP = 握點間距（預設 50），印出通過 8 個握點的時間或卡住的位置。
const PLAYER := preload("res://GameLoop/PlayerManager/player/Player.tscn")
const TERRAIN := preload("res://GameLoop/TerrainManager/Terrains/TerrainBase.tscn")
const DARK := preload("res://GameLoop/TerrainManager/Terrains/DarkRock/terrain_dark_rock.tscn")
const LAMP := preload("res://GameLoop/Items/Lamp/Lamp.tscn")
const CRYSTAL := preload("res://GameLoop/Items/LightCrystal/LightCrystal.tscn")
const CEIL_Y := -40.0

var _player: Player
var _bot: ClimbBot
var _grips: Array = []
var _start: Node
var _t := 0.0
var _gap := 50.0


func _ready() -> void:
	if OS.get_environment("GAP") != "":
		_gap = float(OS.get_environment("GAP"))
	_add(DARK, [Vector2(-200, CEIL_Y - 200), Vector2(1200, CEIL_Y - 200), Vector2(1200, CEIL_Y), Vector2(-200, CEIL_Y)])
	_start = _add(TERRAIN, [Vector2(-40, 50), Vector2(40, 50), Vector2(40, 70), Vector2(-40, 70)])
	_add(TERRAIN, [Vector2(-200, 600), Vector2(1200, 600), Vector2(1200, 700), Vector2(-200, 700)])
	for k in range(9):
		var c: LightCrystal = CRYSTAL.instantiate()
		c.position = Vector2(k * _gap, CEIL_Y)
		c.rotation = PI / 2  # 往下長
		c.長度 = 26.0
		add_child(c)
		_grips.append(Vector2(k * _gap, CEIL_Y + 20))
	# 每 200 px 一盞燈，全部照亮
	for k in range(4):
		var lamp: Lamp = LAMP.instantiate()
		add_child(lamp)
		lamp.freeze = true
		lamp.global_position = Vector2(k * 200 + 50, CEIL_Y + 80)
	_player = PLAYER.instantiate()
	add_child(_player)
	_bot = ClimbBot.new(_player)


func _add(scene: PackedScene, points: Array) -> Node:
	var t := scene.instantiate()
	t.polygon = PackedVector2Array(points)
	add_child(t)
	return t


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < 0.6:
		return
	var idx := _bot.monkey(delta, _grips)
	if _bot._active >= 0 and is_instance_valid(_start):
		_start.queue_free()
	var b := _bot.body_pos()
	if OS.get_environment("VERBOSE") != "" and fmod(_t, 0.25) < delta:
		print("  t=%.2f idx=%d body=(%.0f,%.0f) L=%s R=%s" % [_t, idx, b.x, b.y,
			RigidHand.GRAB_TYPE.keys()[_player.get_hand(0).grab_type], RigidHand.GRAB_TYPE.keys()[_player.get_hand(1).grab_type]])
	if b.y > 300.0:
		print("MONKEY gap=%.0f 掉下去了 在握點 %d  t=%.1f" % [_gap, idx, _t])
		get_tree().quit()
	elif idx >= 8:
		print("MONKEY gap=%.0f 通過 8 個握點 %.1f 秒（%.0f px/s）" % [_gap, _t - 0.6, _gap * 8 / (_t - 0.6)])
		get_tree().quit()
	elif _t > 15.0:
		print("MONKEY gap=%.0f 卡在握點 %d body=(%.0f,%.0f)" % [_gap, idx, b.x, b.y])
		get_tree().quit()

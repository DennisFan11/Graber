extends Node2D
# 換著掛燈的 headless 測試：單手吊在岩壁上，另一隻手把燈從下面的掛鉤移到上面的掛鉤。
# 第 1 章豎井就是重複這個動作。HOOK_GAP 環境變數可以改兩個掛鉤的垂直間距（預設 120）。
const PLAYER := preload("res://GameLoop/PlayerManager/player/Player.tscn")
const TERRAIN := preload("res://GameLoop/TerrainManager/Terrains/TerrainBase.tscn")
const LAMP := preload("res://GameLoop/Items/Lamp/Lamp.tscn")
const HOOK := preload("res://GameLoop/Items/ItemHook/ItemHook.tscn")
const WALL_X := 40.0

var _player: Player
var _bot: ClimbBot
var _lamp: Lamp
var _low: ItemHook
var _high: ItemHook
var _t := 0.0
var _phase := 0
var _phase_t := 0.0
var _anchor_hand := -1
var _gap := 120.0


func _ready() -> void:
	if OS.get_environment("HOOK_GAP") != "":
		_gap = float(OS.get_environment("HOOK_GAP"))
	var wall := TERRAIN.instantiate()
	wall.polygon = PackedVector2Array([Vector2(WALL_X, -3000), Vector2(400, -3000),
		Vector2(400, 3000), Vector2(WALL_X, 3000)])
	add_child(wall)
	_lamp = LAMP.instantiate()
	add_child(_lamp)
	_lamp.global_position = Vector2(-400, 0)  # 離玩家遠一點，第一次抓才會抓到牆
	_player = PLAYER.instantiate()
	add_child(_player)
	_bot = ClimbBot.new(_player)


func _add_hook(hang: Vector2) -> ItemHook:
	var hook: ItemHook = HOOK.instantiate()
	add_child(hook)
	hook.global_position = hang - hook.掛點偏移
	return hook


func _next_phase() -> void:
	_phase += 1
	_phase_t = 0.0


func _finish(ok: bool, detail: String) -> void:
	print("%s  換著掛燈（間距 %.0f）  %s" % ["PASS" if ok else "FAIL", _gap, detail])
	print("RESULT %s" % ("OK" if ok else "FAILED"))
	get_tree().quit(0 if ok else 1)


func _physics_process(delta: float) -> void:
	_t += delta
	_phase_t += delta
	match _phase:
		0:
			# 先雙手爬上牆，爬一段後停在單手吊著的狀態
			_bot.climb_wall(delta, WALL_X, 1.0)
			if _t > 2.0 and _bot._active >= 0 and _bot._timer > 0.4:
				_anchor_hand = _bot._active
				var anchor := _bot.hand_pos(_anchor_hand)
				var hang_x := WALL_X - 30.0
				_low = _add_hook(Vector2(hang_x, anchor.y + _gap * 0.5))
				_high = _add_hook(Vector2(hang_x, anchor.y - _gap * 0.5))
				_lamp.hang_on(_low)
				_next_phase()
		1:
			# 身體往下靠，空手去拿下面掛鉤上的燈
			var free := 1 - _anchor_hand
			var anchor := _bot.hand_pos(_anchor_hand)
			ClimbBot.grab(_anchor_hand, true)
			_bot.pull_body(_anchor_hand, anchor + Vector2(-14, 40))
			_bot.reach(free, _lamp.global_position)
			var near := _bot.hand_pos(free).distance_to(_lamp.global_position) < 14.0
			ClimbBot.grab(free, near)
			if _lamp.is_held():
				_next_phase()
			elif _phase_t > 3.0:
				_finish(false, "拿不到下面的燈 hand-lamp=%.0f" % _bot.hand_pos(free).distance_to(_lamp.global_position))
		2:
			# 身體往上拉，把燈掛到上面的掛鉤
			var free := 1 - _anchor_hand
			var anchor := _bot.hand_pos(_anchor_hand)
			ClimbBot.grab(_anchor_hand, true)
			_bot.pull_body(_anchor_hand, anchor + Vector2(-14, -44))
			_bot.reach(free, _high.get_hang_position())
			var near := _lamp.global_position.distance_to(_high.get_hang_position()) < 12.0
			ClimbBot.grab(free, not near)
			if _lamp.is_hung():
				_finish(_lamp._hook == _high and _player.get_hand(_anchor_hand).grab_type
					== RigidHand.GRAB_TYPE.WALL_GRAB, "%.1f 秒完成" % _phase_t)
			elif _phase_t > 3.0:
				_finish(false, "搆不到上面的掛鉤 lamp-hook=%.0f" % _lamp.global_position.distance_to(_high.get_hang_position()))

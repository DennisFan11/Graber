extends Node2D
# 第 1 章灰盒的路線測試：攀爬機器人用真的輸入從頭爬到出口，確認關卡尺寸爬得過去。
# START=shaft 從教學牆前開始（燈已掛在第一個掛鉤上），省掉前半段。
# 每個目標有時限，超時就失敗並印出卡在哪裡。
const CHAPTER := preload("res://Scene/Chapters/Chapter1/Chapter1.tscn")

var _chapter: Node
var _player: Player
var _bot: ClimbBot
var _lamp: Lamp
var _hooks: Array[ItemHook] = []
var _goals: Array = []
var _goal_t := 0.0
var _t := 0.0
var _sub := 0           # 目標內的小步驟
var _chain_index := 0   # 燈目前掛在 face 目標的第幾個掛鉤
var _anchor := -1
var _lamp_hand := 1     # 拿燈的手；翻上台緣後會換成另一隻
var _climb_hand := 0    # 單手爬的手


func _ready() -> void:
	_chapter = CHAPTER.instantiate()
	var start := OS.get_environment("START")
	if start == "shaft":
		_chapter.get_node("PlayerManager").position = Vector2(1566, -190)
	add_child(_chapter)
	_player = _chapter.get_node("PlayerManager/Player")
	_lamp = _chapter.get_node("TerrainManager/C1_01_Landing/Lamp")
	for i in range(1, 12):
		_hooks.append(_chapter.get_node("TerrainManager/C1_03_Shaft/Hook%d" % i))
	_bot = ClimbBot.new(_player)
	_bot.first_hand = _climb_hand  # 拿燈的手剛放開燈，先用另一隻手抓牆
	_bot.avoid = _lamp

	if start != "shaft":
		_goals.append(["pickup", 4.0])
		_goals.append(["crawl", 14.0, 972.0])
		var lips := [Vector2(1000, 0), Vector2(1090, -40), Vector2(1180, -80), Vector2(1270, -120), Vector2(1360, -160)]
		for lip in lips:
			_goals.append(["crawl", 4.0, lip.x - 30.0])
			_goals.append(["step", 4.0, lip])
		_goals.append(["crawl", 6.0, 1566.0])
		_goals.append(["hang", 3.0, 0])
	# 教學牆 + 三段豎井：[岩壁 x, 台緣, 這段的掛鉤]。
	# 每段：雙手爬、一路把燈往上換掛；到頂單手抓住台緣，吊著伸手拿回最上面的燈，
	# 單手翻上台面，再把燈掛到下一段的第一個掛鉤。
	_goals.append(["face", 10.0, 1600.0, Vector2(1600, -260), [0]])
	_goals.append(["hang", 3.0, 1])
	_goals.append(["face", 16.0, 1650.0, Vector2(1650, -590), [1, 2, 3]])
	_goals.append(["hang", 3.0, 4])
	_goals.append(["face", 16.0, 1700.0, Vector2(1700, -920), [4, 5, 6]])
	_goals.append(["hang", 3.0, 7])
	_goals.append(["face", 16.0, 1750.0, Vector2(1750, -1250), [7, 8, 9]])
	_goals.append(["step", 4.0, Vector2(1800, -1290)])
	_goals.append(["crawl", 5.0, 1900.0])


func _physics_process(delta: float) -> void:
	if _t == 0.0 and OS.get_environment("START") == "shaft":
		_lamp.hang_on(_hooks[0])
	_t += delta
	_goal_t += delta
	if _goals.is_empty():
		var b := _player.get_body().global_position
		print("PASS  第 1 章從頭爬到出口  %.1f 秒  body=(%.0f,%.0f)" % [_t, b.x, b.y])
		print("RESULT OK")
		get_tree().quit(0)
		return

	var goal: Array = _goals[0]
	if _goal_t > goal[1]:
		var b := _player.get_body().global_position
		print("FAIL  卡在 %s  sub=%d chain=%d body=(%.0f,%.0f) L=%s R=%s lamp_held=%s" % [
			str(goal), _sub, _chain_index, b.x, b.y,
			RigidHand.GRAB_TYPE.keys()[_player.get_hand(0).grab_type],
			RigidHand.GRAB_TYPE.keys()[_player.get_hand(1).grab_type], _lamp.is_held()])
		print("RESULT FAILED")
		get_tree().quit(1)
		return

	if OS.get_environment("VERBOSE") != "" and fmod(_t, 0.25) < delta:
		var b := _player.get_body().global_position
		var hl := _player.get_hand(0)
		var hr := _player.get_hand(1)
		print("  t=%.2f %s sub=%d body=(%.0f,%.0f) L=%s(%.0f,%.0f) R=%s(%.0f,%.0f)" % [
			_t, goal[0], _sub, b.x, b.y,
			RigidHand.GRAB_TYPE.keys()[hl.grab_type], hl.global_position.x, hl.global_position.y,
			RigidHand.GRAB_TYPE.keys()[hr.grab_type], hr.global_position.x, hr.global_position.y])

	if _run_goal(goal, delta):
		var b := _player.get_body().global_position
		print("ok  %-6s %5.1fs  body=(%.0f,%.0f)" % [goal[0], _t, b.x, b.y])
		_goals.pop_front()
		_goal_t = 0.0
		_sub = 0
		_chain_index = 0
		_anchor = -1
		_bot._timer = 0.0
		_bot._active = -1
		_bot.first_hand = _climb_hand


func _keep_lamp() -> void:
	ClimbBot.grab(_lamp_hand, true)
	_bot.reach(_lamp_hand, _bot.body_pos() + Vector2(-10, -30))


func _run_goal(goal: Array, delta: float) -> bool:
	var body := _bot.body_pos()
	match goal[0]:
		"pickup":
			_bot.reach(_lamp_hand, _lamp.global_position)
			ClimbBot.grab(_lamp_hand, _bot.hand_pos(_lamp_hand).distance_to(_lamp.global_position) < 14.0)
			if _bot.hand_pos(_lamp_hand).distance_to(_lamp.global_position) > 14.0 and _goal_t > 1.5:
				_bot.crawl(_climb_hand, 1.0)
			return _lamp.is_held()
		"crawl":
			if _lamp.is_held():
				_keep_lamp()
			_bot.crawl(_climb_hand, 1.0)
			if body.x >= goal[2]:
				ClimbBot.grab(_climb_hand, false)
				return true
			return false
		"step":
			_keep_lamp()
			return _bot.one_hand_step(delta, _climb_hand, goal[2], 1.0) and _goal_t > 0.3
		"hang":
			var hook: ItemHook = _hooks[goal[2]]
			_bot.reach(_lamp_hand, hook.get_hang_position() - _lamp.握持偏移)
			var near := _lamp.global_position.distance_to(hook.get_hang_position()) < 12.0
			ClimbBot.grab(_lamp_hand, not near)
			return _lamp.is_hung()
		"take":
			_bot.reach(_lamp_hand, _lamp.global_position)
			ClimbBot.grab(_lamp_hand, _bot.hand_pos(_lamp_hand).distance_to(_lamp.global_position) < 14.0)
			return _lamp.is_held()
		"face":
			return _run_face(goal, delta)
	return false


# 爬一段岩壁：雙手爬；身體高過燈 50 px 就停下來換掛燈；最後把燈換到下一段，翻上台緣
func _run_face(goal: Array, delta: float) -> bool:
	var face_x: float = goal[2]
	var lip: Vector2 = goal[3]
	var chain: Array = goal[4]
	var body := _bot.body_pos()
	var last := chain.size() - 1
	var lamp_hook: ItemHook = _hooks[chain[_chain_index]]

	match _sub:
		0:  # 爬
			_bot.climb_wall(delta, face_x, 1.0)
			if _bot._active < 0:
				return false
			var near_top := body.y < lip.y + 60.0
			if _chain_index < last and (body.y < lamp_hook.get_hang_position().y - 50.0 or near_top):
				_anchor = _bot._active
				ClimbBot.grab(1 - _anchor, false)
				_sub = 1
			elif _chain_index == last and near_top:
				_anchor = _bot._active
				ClimbBot.grab(1 - _anchor, false)
				_bot._timer = 0.0
				_sub = 3
		1:  # 身體往下，空手拿燈
			var free := 1 - _anchor
			var anchor := _bot.hand_pos(_anchor)
			ClimbBot.grab(_anchor, true)
			_bot.pull_body(_anchor, anchor + Vector2(-14, 40))
			_bot.reach(free, _lamp.global_position)
			ClimbBot.grab(free, _bot.hand_pos(free).distance_to(_lamp.global_position) < 14.0)
			if _lamp.is_held():
				_sub = 2
		2:  # 身體往上，掛到上一個掛鉤
			var free := 1 - _anchor
			var anchor := _bot.hand_pos(_anchor)
			var target: ItemHook = _hooks[chain[_chain_index + 1]]
			ClimbBot.grab(_anchor, true)
			_bot.pull_body(_anchor, anchor + Vector2(-14, -44))
			_bot.reach(free, target.get_hang_position() - _lamp.握持偏移)
			var near := _lamp.global_position.distance_to(target.get_hang_position()) < 12.0
			ClimbBot.grab(free, not near)
			if _lamp.is_hung():
				_chain_index += 1
				_bot._active = _anchor
				_bot._timer = 0.0
				_sub = 0
		3:  # 空手往上抓住台面，抓到後放開牆上的手
			var free := 1 - _anchor
			if _bot.is_grabbing(free) and _bot.hand_pos(free).y < lip.y + 6.0:
				ClimbBot.grab(_anchor, false)
				_sub = 4
				return false
			ClimbBot.grab(_anchor, true)
			_bot.pull_body(_anchor, _bot.hand_pos(_anchor) + Vector2(-10, -40))
			_bot.one_hand_step(delta, free, lip, 1.0)
		4:  # 單手吊在台緣，身體往下靠，另一隻手拿回最上面掛鉤的燈
			var top := 1 - _anchor
			ClimbBot.grab(top, true)
			_bot.pull_body(top, _bot.hand_pos(top) + Vector2(-22, 44))
			_bot.reach(_anchor, _lamp.global_position)
			ClimbBot.grab(_anchor, _bot.hand_pos(_anchor).distance_to(_lamp.global_position) < 14.0)
			if _lamp.is_held():
				_sub = 5
		5:  # 拿著燈，單手翻上台面
			var top := 1 - _anchor
			ClimbBot.grab(_anchor, true)
			_bot.reach(_anchor, body + Vector2(-10, -30))
			ClimbBot.grab(top, true)
			if body.y > lip.y - 4.0:
				_bot.pull_body(top, Vector2(lip.x - 14.0, lip.y - 30.0))
			else:
				_bot.pull_body(top, lip + Vector2(36, -16))
			if body.y < lip.y and body.x > lip.x + 4.0:
				ClimbBot.grab(top, false)
				_lamp_hand = _anchor
				_climb_hand = top
				return true
	return false

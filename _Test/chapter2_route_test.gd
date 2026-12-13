extends Node2D
# 第 2 章灰盒的路線測試：攀爬機器人用真的輸入從頭走到出口，確認關卡尺寸和機關時機做得到。
# 每個目標有時限，超時就失敗並印出卡在哪裡。VERBOSE=1 每 0.25 秒印狀態。
# START=chasm 從深淵前開始（燈在手上），START=rail 從滑輪坑前開始。
const CHAPTER := preload("res://Scene/Chapters/Chapter2/Chapter2.tscn")
const LAMP_HAND := 1
const CLIMB_HAND := 0
# 以下座標和 gen_chapter2.py 一致
const CHIMNEY_LIPS := [
	[Vector2(532, 0), 1.0],
	[Vector2(512, -36), -1.0],
	[Vector2(534, -74), 1.0],
	[Vector2(510, -106), -1.0],
	[Vector2(526, -148), 1.0],
	[Vector2(508, -186), -1.0],
	[Vector2(532, -226), 1.0],
	[Vector2(512, -262), -1.0],
	[Vector2(534, -300), 1.0],
	[Vector2(510, -332), -1.0],
	[Vector2(526, -374), 1.0],
	[Vector2(508, -412), -1.0],
	[Vector2(532, -452), 1.0],
	[Vector2(512, -488), -1.0],
	[Vector2(534, -526), 1.0],
	[Vector2(510, -558), -1.0],
	[Vector2(526, -600), 1.0],
	[Vector2(508, -638), -1.0],
	[Vector2(526, -678), 1.0],
]
const SWING_GRIP := Vector2(780, -723)
const NEAR_EDGE := 760.0
const FAR_EDGE := 960.0
const FAR_Y := -492.0
const HIGH_Y := -732.0
const PIT_Y := -252.0
const RAIL_NEAR := 1360.0
const RAIL_FAR := 1840.0
const GRIPS := [Vector2(1360, -552), Vector2(1420, -582), Vector2(1475, -609.5), Vector2(1522, -633), Vector2(1582, -663), Vector2(1630, -687), Vector2(1695, -719.5), Vector2(1750, -747), Vector2(1798, -771), Vector2(1834, -789)]

var _chapter: Node
var _player: Player
var _bot: ClimbBot
var _lamp: Lamp
var _trolley: HookTrolley
var _crystals: Array[LightCrystal] = []
var _grips: Array = []
var _goals: Array = []
var _goal_t := 0.0
var _t := 0.0
var _sub := 0
var _sub_t := 0.0
var _tries := 0
var _swing_peak_vx := 0.0


func _ready() -> void:
	_chapter = CHAPTER.instantiate()
	var start := OS.get_environment("START")
	var spawn := {"chasm": Vector2(700, CHIMNEY_LIPS[-1][0].y - 24), "rail": Vector2(RAIL_NEAR - 100, FAR_Y - 20)}
	if spawn.has(start):
		_chapter.get_node("PlayerManager").position = spawn[start]
	add_child(_chapter)
	_player = _chapter.get_node("PlayerManager/Player")
	_lamp = _chapter.get_node("TerrainManager/C2_01_Entrance/Lamp")
	_trolley = _chapter.get_node("TerrainManager/C2_04_Rail/Trolley")
	for k in GRIPS.size():
		_crystals.append(_chapter.get_node("TerrainManager/C2_04_Rail/Grip%d" % (k + 1)))
		_grips.append(GRIPS[k])
	_bot = ClimbBot.new(_player)
	_bot.avoid = _lamp
	if spawn.has(start):
		_lamp.global_position = spawn[start] + Vector2(30, 10)

	if start == "":
		_goals.append(["pickup", 4.0])
		_goals.append(["crawl", 8.0, CHIMNEY_LIPS[0][0].x - 30.0])
		for lip in CHIMNEY_LIPS:
			_goals.append(["step", 4.0, lip[0], lip[1]])
	if start == "" or start == "chasm":
		if start == "chasm":
			_goals.append(["pickup", 4.0])
		_goals.append(["crawl", 4.0, NEAR_EDGE - 44.0, NEAR_EDGE])  # 爬行停下會再滑 20 px 左右
		_goals.append(["throw", 12.0])
		_goals.append(["swing", 6.0])
		_goals.append(["fetch", 8.0])
	if start == "rail":
		_goals.append(["pickup", 4.0])
	_goals.append(["crawl", 10.0, RAIL_NEAR - 40.0, RAIL_NEAR])
	_goals.append(["hang_trolley", 14.0])
	_goals.append(["crawl", 3.0, RAIL_NEAR - 26.0, RAIL_NEAR])  # 掛完燈往坑邊靠，才搆得到第一顆晶石
	_goals.append(["monkey", 16.0])
	_goals.append(["crawl", 3.0, RAIL_FAR + 30.0, RAIL_FAR])  # 落地會滑出去，爬回坑邊等燈
	_goals.append(["take_trolley", 16.0])  # 最多要等滑輪跑一整圈
	_goals.append(["crawl", 4.0, RAIL_FAR + 120.0])


func _physics_process(delta: float) -> void:
	_t += delta
	_goal_t += delta
	_sub_t += delta
	if _goals.is_empty():
		var b := _bot.body_pos()
		print("PASS  第 2 章從頭走到出口  %.1f 秒  body=(%.0f,%.0f)" % [_t, b.x, b.y])
		print("RESULT OK")
		get_tree().quit(0)
		return

	var goal: Array = _goals[0]
	if _goal_t > goal[1]:
		_fail("超時")
		return

	if OS.get_environment("VERBOSE") != "" and fmod(_t, 0.25) < delta:
		var b := _bot.body_pos()
		print("  t=%.2f %s sub=%d body=(%.0f,%.0f) L=%s(%.0f,%.0f) R=%s(%.0f,%.0f) lamp=(%.0f,%.0f)" % [
			_t, goal[0], _sub, b.x, b.y,
			_grab_name(0), _bot.hand_pos(0).x, _bot.hand_pos(0).y,
			_grab_name(1), _bot.hand_pos(1).x, _bot.hand_pos(1).y,
			_lamp.global_position.x, _lamp.global_position.y])

	if _run_goal(goal, delta):
		var b := _bot.body_pos()
		print("ok  %-12s %5.1fs  body=(%.0f,%.0f)" % [goal[0], _t, b.x, b.y])
		_goals.pop_front()
		_goal_t = 0.0
		_sub = 0
		_sub_t = 0.0
		_tries = 0
		_bot._timer = 0.0
		_bot._active = -1


func _grab_name(i: int) -> String:
	return RigidHand.GRAB_TYPE.keys()[_player.get_hand(i).grab_type]


func _fail(reason: String) -> void:
	var b := _bot.body_pos()
	print("FAIL  %s  卡在 %s  sub=%d body=(%.0f,%.0f) L=%s R=%s lamp=(%.0f,%.0f) held=%s" % [
		reason, str(_goals[0]), _sub, b.x, b.y, _grab_name(0), _grab_name(1),
		_lamp.global_position.x, _lamp.global_position.y, _lamp.is_held()])
	print("RESULT FAILED")
	get_tree().quit(1)


func _next_sub() -> void:
	_sub += 1
	_sub_t = 0.0


func _keep_lamp() -> void:
	ClimbBot.grab(LAMP_HAND, true)
	_bot.reach(LAMP_HAND, _bot.body_pos() + Vector2(-10, -30))


func _pick_up_lamp() -> bool:
	var d := _bot.hand_pos(LAMP_HAND).distance_to(_lamp.global_position)
	_bot.reach(LAMP_HAND, _lamp.global_position)
	ClimbBot.grab(LAMP_HAND, d < 14.0)
	return _lamp.is_held()


func _run_goal(goal: Array, delta: float) -> bool:
	var body := _bot.body_pos()
	match goal[0]:
		"pickup":
			if _pick_up_lamp():
				return true
			if _bot.hand_pos(LAMP_HAND).distance_to(_lamp.global_position) > 30.0 and _goal_t > 1.0:
				_bot.crawl(CLIMB_HAND, signf(_lamp.global_position.x - body.x))
			return false
		"crawl":
			if _lamp.is_held():
				_keep_lamp()
			var side := signf(goal[2] - body.x)
			_bot.crawl(CLIMB_HAND, side, goal[3] if goal.size() > 3 else NAN)
			if absf(body.x - goal[2]) < 8.0 or (body.x - goal[2]) * side > 0.0:
				ClimbBot.grab(CLIMB_HAND, false)
				ClimbBot.stick(CLIMB_HAND, Vector2.ZERO)
				return true
			return false
		"step":
			_keep_lamp()
			return _bot.one_hand_step(delta, CLIMB_HAND, goal[2], goal[3]) and _goal_t > 0.3
		"throw":
			return _run_throw()
		"swing":
			return _run_swing()
		"fetch":
			if _pick_up_lamp():
				return true
			# 燈在 20–40 px 外最好拿；太遠就爬過去，壓在身體底下就先爬開
			var dx := _lamp.global_position.x - body.x
			# 對岸岩台不長，兩邊都是坑：爬的時候手不伸過坑邊
			var away := -signf(dx) if dx != 0.0 else 1.0
			if absf(dx) > 40.0:
				_bot.crawl(CLIMB_HAND, signf(dx), RAIL_NEAR if dx > 0.0 else FAR_EDGE)
			elif absf(dx) < 20.0:
				_bot.crawl(CLIMB_HAND, away, RAIL_NEAR if away > 0.0 else FAR_EDGE)
			else:
				ClimbBot.grab(CLIMB_HAND, false)
			return false
		"hang_trolley":
			return _run_hang_trolley()
		"monkey":
			return _run_monkey(delta)
		"take_trolley":
			ClimbBot.grab(CLIMB_HAND, false)
			if _trolley.get_parked_end() != 1:
				_bot.reach(LAMP_HAND, body + Vector2(0, -20))
				ClimbBot.grab(LAMP_HAND, false)
				return false
			return _pick_up_lamp()
	return false


# 站在岩台邊，燈往後下方蓄力，再往前上方甩出去放開
func _run_throw() -> bool:
	match _sub:
		0:
			if not _lamp.is_held():
				if _pick_up_lamp():
					_next_sub()
				elif _sub_t > 3.0:
					_fail("燈掉下去後沒有回到岩台上")
				return false
			_next_sub()
		1:
			ClimbBot.grab(LAMP_HAND, true)
			ClimbBot.stick(LAMP_HAND, Vector2(-1, 0.5).normalized())
			if _sub_t > 0.5:
				_next_sub()
		2:
			ClimbBot.stick(LAMP_HAND, Vector2(1, -1).normalized())
			if _sub_t >= 0.22:
				ClimbBot.grab(LAMP_HAND, false)
				_next_sub()
		3:
			ClimbBot.stick(LAMP_HAND, Vector2.ZERO)
			if _sub_t > 0.4 and _lamp.linear_velocity.length() < 5.0:
				if _lamp.global_position.x > FAR_EDGE + 10.0 and _lamp.global_position.y < FAR_Y + 40.0:
					return true
				_tries += 1
				print("  丟燈第 %d 次沒過去，燈在 (%.0f,%.0f)" % [_tries, _lamp.global_position.x, _lamp.global_position.y])
				if _tries >= 3:
					_fail("丟了 3 次燈都沒過深淵")
				_sub = 0
				_sub_t = 0.0
			elif _sub_t > 4.0:
				_fail("燈一直沒停下來")
	return false


# 抓住鐘乳石，把身體拉到後方，再往前甩，放手飛過深淵
func _run_swing() -> bool:
	var body := _bot.body_pos()
	match _sub:
		0:
			# 丟燈的位置離坑邊遠一點；先往前爬到鐘乳石下面
			if body.x < NEAR_EDGE - 26.0 and _sub_t < 3.0:
				_bot.crawl(CLIMB_HAND, 1.0, NEAR_EDGE)
				return false
			# 丟完燈身體被往前帶、太靠近坑邊，手會搆不到鐘乳石的尖端：先往後爬一點
			if body.x > NEAR_EDGE - 19.0 and not _bot.is_grabbing(CLIMB_HAND) and _sub_t < 3.0:
				_bot.crawl(CLIMB_HAND, -1.0)
				return false
			_bot.reach(CLIMB_HAND, SWING_GRIP)
			var at_grip := _bot.hand_pos(CLIMB_HAND).distance_to(SWING_GRIP) < 10.0
			ClimbBot.grab(CLIMB_HAND, at_grip)
			if _bot.is_grabbing(CLIMB_HAND) and at_grip:
				_next_sub()
		1:
			ClimbBot.grab(CLIMB_HAND, true)
			ClimbBot.stick(CLIMB_HAND, Vector2(-1, 0.4).normalized())
			if _sub_t > 0.8:
				_next_sub()
		2:
			# 往前甩，水平速度開始變慢的那一刻放手（像玩家看著身體甩到最快時放）
			ClimbBot.grab(CLIMB_HAND, true)
			ClimbBot.stick(CLIMB_HAND, Vector2(1, -0.3).normalized())
			var vx := _player.get_body().linear_velocity.x
			if (vx > 150.0 and vx < _swing_peak_vx - 5.0) or _sub_t >= 0.5:
				print("  甩盪跳放手 vx=%.0f 最快=%.0f 經過 %.2f 秒" % [vx, _swing_peak_vx, _sub_t])
				ClimbBot.grab(CLIMB_HAND, false)
				_next_sub()
			_swing_peak_vx = maxf(_swing_peak_vx, vx)
		3:
			ClimbBot.stick(CLIMB_HAND, Vector2(1, 0))
			if body.y > PIT_Y - 100.0:
				_fail("甩盪跳沒跳過去")
			elif body.x > FAR_EDGE + 8.0 and absf(_player.get_body().linear_velocity.y) < 5.0:
				return true
	return false


# 等滑輪停在近端，把燈掛上去
func _run_hang_trolley() -> bool:
	ClimbBot.grab(CLIMB_HAND, false)
	var hook := _trolley.get_hook()
	if _sub == 0:
		_keep_lamp()
		if _trolley.get_parked_end() == 0:
			_next_sub()
		return false
	_bot.reach(LAMP_HAND, hook.get_hang_position() - _lamp.握持偏移)
	var near := _lamp.global_position.distance_to(hook.get_hang_position()) < 12.0
	ClimbBot.grab(LAMP_HAND, not near)
	if _lamp.is_hung():
		ClimbBot.stick(LAMP_HAND, Vector2.ZERO)
		return true
	if _trolley.get_parked_end() != 0:
		_sub = 0  # 錯過了，等下一趟
	return false


# 跟著燈，抓著天花板的晶石橫越；最後一顆之後把身體甩到對岸放手
func _run_monkey(delta: float) -> bool:
	var body := _bot.body_pos()
	if body.y > FAR_Y + 290.0:
		_fail("從天花板掉下去了")
		return false
	if _sub == 0:
		var k := _bot.grip_index
		var next_ok := k + 1 >= _crystals.size() or (_crystals[k + 1].can_grab() and _bot._active >= 0) \
			or _bot._active < 0
		if _bot._active < 0 and not _crystals[0].can_grab():
			return false
		_bot.first_hand = CLIMB_HAND
		_bot.monkey(delta, _grips, next_ok)
		if _bot.grip_index == _grips.size() - 1 and _bot._timer > 0.3:
			_next_sub()
		return false
	# 撐住最後一顆，把身體往對岸拉，過了台緣就放手
	var a := _bot._active
	ClimbBot.grab(1 - a, false)
	_bot.pull_body(a, _bot.hand_pos(a) + Vector2(50, 20))
	if body.x > RAIL_FAR + 14.0:
		ClimbBot.grab(a, false)
		ClimbBot.stick(a, Vector2.ZERO)
	# 落地停穩才算完成
	return body.x > RAIL_FAR + 14.0 and _player.get_body().linear_velocity.length() < 5.0 		and not _bot.is_grabbing(a)

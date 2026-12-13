extends Node2D
# 序章路線測試：站在崖邊 → 岩台崩落、一路掉到谷底（鏡頭拉遠）→ 教學文字 →
# 攀爬機器人用真的輸入爬過地面、爬上矮牆、走到出口。
# 出口的自動換場景關掉，只檢查有沒有走到。
const CHAPTER := preload("res://Scene/Chapters/Prologue/Prologue.tscn")
const WALL_X := 1000.0
const LIP := Vector2(1000, -200)

var _chapter: Node
var _player: Player
var _bot: ClimbBot
var _director: PrologueDirector
var _exit: ChapterExit
var _goals := ["fall", "crawl", "wall", "walk"]
var _limits := {"fall": 12.0, "crawl": 25.0, "wall": 25.0, "walk": 15.0}
var _t := 0.0
var _goal_t := 0.0
var _sub := 0
var _anchor := -1
var _min_zoom := 1.0


func _ready() -> void:
	_chapter = CHAPTER.instantiate()
	_exit = _chapter.get_node("Exit")
	_exit.自動切換 = false
	add_child(_chapter)
	_player = _chapter.get_node("PlayerManager/Player")
	_director = _chapter.get_node("PrologueDirector")
	_bot = ClimbBot.new(_player)


func _body() -> Vector2:
	return _bot.body_pos()


func _physics_process(delta: float) -> void:
	_t += delta
	_goal_t += delta
	_min_zoom = minf(_min_zoom, _player.get_camera().zoom.x)
	if _goals.is_empty():
		print("PASS  序章從崖頂走到出口  %.1f 秒" % _t)
		print("RESULT OK")
		get_tree().quit(0)
		return
	var goal: String = _goals[0]
	if _goal_t > _limits[goal]:
		print("FAIL  卡在 %s  sub=%d body=(%.0f,%.0f) L=%s R=%s" % [goal, _sub, _body().x, _body().y,
			RigidHand.GRAB_TYPE.keys()[_player.get_hand(0).grab_type],
			RigidHand.GRAB_TYPE.keys()[_player.get_hand(1).grab_type]])
		print("RESULT FAILED")
		get_tree().quit(1)
		return
	if _run(goal, delta):
		print("ok  %-6s %5.1fs  body=(%.0f,%.0f)" % [goal, _t, _body().x, _body().y])
		_goals.pop_front()
		_goal_t = 0.0
		_sub = 0
		_bot._active = -1
		_bot._timer = 0.0
		for i in 2:
			ClimbBot.grab(i, false)
			ClimbBot.stick(i, Vector2.ZERO)


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		print("FAIL  %s" % msg)
		print("RESULT FAILED")
		get_tree().quit(1)
	return ok


func _run(goal: String, delta: float) -> bool:
	match goal:
		"fall":
			if not _director.is_landed():
				return false
			var rim: StoryTrigger = _chapter.get_node("StoryRim")
			var landing: StoryTrigger = _chapter.get_node("StoryLanding")
			return (_check(_body().y > -60.0, "沒有掉到谷底 y=%.0f" % _body().y)
				and _check(_min_zoom < 0.6, "墜落時鏡頭沒有拉遠 min_zoom=%.2f" % _min_zoom)
				and _check(rim.is_done() and landing.is_done(), "崖頂或落地文字沒有觸發")
				and _check(_chapter.get_node("HintGrab").is_done(), "教學文字沒有觸發"))
		"crawl":
			_bot.crawl(1, 1.0)
			return _body().x >= WALL_X - 40.0
		"wall":
			return _climb_low_wall(delta)
		"walk":
			_bot.crawl(1, 1.0)
			return _exit.is_reached()
	return false


# 雙手爬上矮牆；接近台緣時，空手翻上台面抓住，放開牆上的手，再單手把身體拉上去
func _climb_low_wall(delta: float) -> bool:
	match _sub:
		0:
			_bot.climb_wall(delta, WALL_X, 1.0)
			if _bot._active >= 0 and _body().y < LIP.y + 50.0:
				_anchor = _bot._active
				ClimbBot.grab(1 - _anchor, false)
				_bot._timer = 0.0
				_sub = 1
		1:
			var free := 1 - _anchor
			if _bot.is_grabbing(free) and _bot.hand_pos(free).y < LIP.y + 6.0:
				ClimbBot.grab(_anchor, false)
				ClimbBot.stick(_anchor, Vector2.ZERO)
				_anchor = free
				_sub = 2
				return false
			ClimbBot.grab(_anchor, true)
			_bot.pull_body(_anchor, _bot.hand_pos(_anchor) + Vector2(-10, -40))
			_bot.one_hand_step(delta, free, LIP, 1.0)
		2:
			return _bot.one_hand_step(delta, _anchor, LIP, 1.0)
	return false

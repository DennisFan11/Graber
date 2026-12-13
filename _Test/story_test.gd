extends Node2D
# 劇情觸發測試（第 1 章）：
# 1. 開場站在起點 → 浮出起點那句文字
# 2. 攀爬機器人用真的輸入撿起燈 → 燈是記憶物件，排在後面浮出燈那句文字
# 3. 兩個觸發都只觸發一次
const CHAPTER := preload("res://Scene/Chapters/Chapter1/Chapter1.tscn")

var _chapter: Node
var _player: Player
var _bot: ClimbBot
var _lamp: Lamp
var _story: StoryText
var _landing: StoryTrigger
var _lamp_trigger: StoryTrigger
var _step := 0
var _t := 0.0
var _landing_count := 0
var _lamp_count := 0


func _ready() -> void:
	_chapter = CHAPTER.instantiate()
	add_child(_chapter)
	_player = _chapter.get_node("PlayerManager/Player")
	_lamp = _chapter.get_node("TerrainManager/C1_01_Landing/Lamp")
	_story = _chapter.get_node("StoryText")
	_landing = _chapter.get_node("TerrainManager/C1_01_Landing/StoryLanding")
	_lamp_trigger = _chapter.get_node("TerrainManager/C1_01_Landing/StoryLamp")
	_landing.triggered.connect(func(): _landing_count += 1)
	_lamp_trigger.triggered.connect(func(): _lamp_count += 1)
	_bot = ClimbBot.new(_player)


func _fail(msg: String) -> void:
	print("FAIL  %s  step=%d t=%.2f text=「%s」" % [msg, _step, _t, _story.get_current_text()])
	print("RESULT FAILED")
	get_tree().quit(1)


func _next(msg: String) -> void:
	print("ok  %s" % msg)
	_step += 1
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	match _step:
		0:
			if _story.get_current_text() == _landing.文字:
				_next("起點文字：%s" % _landing.文字)
			elif _t > 1.0:
				_fail("起點文字沒有出現")
		1:
			_bot.reach(1, _lamp.global_position)
			var near := _bot.hand_pos(1).distance_to(_lamp.global_position) < 14.0
			ClimbBot.grab(1, near)
			if not near and _t > 1.5:
				_bot.crawl(0, 1.0)
			if _lamp.is_held():
				_next("撿起燈")
			elif _t > 6.0:
				_fail("撿不到燈")
		2:
			ClimbBot.grab(1, true)
			if _story.get_current_text() == _lamp_trigger.文字:
				_next("燈的記憶文字：%s" % _lamp_trigger.文字)
			elif _t > 15.0:
				_fail("燈的記憶文字沒有出現")
		3:
			# 放開再撿一次，不應該再觸發
			ClimbBot.grab(1, _t > 0.3)
			if _t > 1.0:
				if _landing_count != 1 or _lamp_count != 1:
					_fail("觸發次數不對 landing=%d lamp=%d" % [_landing_count, _lamp_count])
					return
				print("PASS  劇情觸發")
				print("RESULT OK")
				get_tree().quit(0)

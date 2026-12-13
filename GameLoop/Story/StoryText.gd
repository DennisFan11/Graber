class_name StoryText
extends CanvasLayer
## 畫面下方浮出一句短文字（記憶文字、環境提示），淡入、停留、淡出。
## 同時來好幾句就排隊，一句一句播。

@export var 淡入秒數: float = 0.8
@export var 淡出秒數: float = 1.0
@export var 基本停留秒數: float = 2.0
## 每個字多停留幾秒，長句子讀得完
@export var 每字停留秒數: float = 0.12

var _queue: Array[String] = []
var _showing := false

@onready var _label: Label = $Label


func _ready() -> void:
	DI.register("_story_text", self)
	_label.modulate.a = 0.0
	_label.text = ""


func show_text(text: String) -> void:
	_queue.append(text)
	if not _showing:
		_play_next()


## 目前畫面上的那句；沒有在播時是空字串
func get_current_text() -> String:
	return _label.text if _showing else ""


func _play_next() -> void:
	if _queue.is_empty():
		_showing = false
		_label.text = ""
		return
	_showing = true
	var text: String = _queue.pop_front()
	_label.text = text
	_label.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_label, "modulate:a", 1.0, 淡入秒數)
	tween.tween_interval(基本停留秒數 + 每字停留秒數 * text.length())
	tween.tween_property(_label, "modulate:a", 0.0, 淡出秒數)
	tween.tween_callback(_play_next)

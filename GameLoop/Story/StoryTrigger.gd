class_name StoryTrigger
extends PlayerZone
## 劇情觸發：玩家走進範圍，或抓起指定的記憶物件時，在畫面下方浮出一句文字。
## 設了「記憶物件」就只看抓取，範圍不作用。

signal triggered

@export_multiline var 文字: String = ""
## 抓起這個物件時觸發（企劃書的「記憶物件」）
@export var 記憶物件: HeldItem
@export var 只觸發一次: bool = true

var _story_text: StoryText

var _done := false
var _was_inside := false


func _ready() -> void:
	if 記憶物件 != null:
		記憶物件.grabbed.connect(_on_item_grabbed)


func is_done() -> bool:
	return _done


func _physics_process(_delta: float) -> void:
	if 記憶物件 != null:
		return
	var inside := contains_player()
	if inside and not _was_inside:
		_fire()
	_was_inside = inside


func _on_item_grabbed(_hand: RigidHand) -> void:
	_fire()


func _fire() -> void:
	if _done and 只觸發一次:
		return
	_done = true
	_story_text.show_text(文字)
	triggered.emit()

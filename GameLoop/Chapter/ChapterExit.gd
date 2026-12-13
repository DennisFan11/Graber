class_name ChapterExit
extends PlayerZone
## 章節出口：玩家走進範圍就切到下一章的場景。
## 正式的章節載入、轉場、存檔之後由 ChapterLoader 接手，這裡先直接換場景。

signal reached

@export_file("*.tscn") var 下一章: String = ""
## 測試時關掉，只發 reached，不真的換場景
@export var 自動切換: bool = true

var _reached := false


func is_reached() -> bool:
	return _reached


func _physics_process(_delta: float) -> void:
	if _reached or not contains_player():
		return
	_reached = true
	reached.emit()
	if 自動切換:
		get_tree().change_scene_to_file.call_deferred(下一章)

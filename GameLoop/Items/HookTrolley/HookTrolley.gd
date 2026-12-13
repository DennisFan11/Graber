@tool
class_name HookTrolley
extends Node2D
# 沿著一條纜線來回滑動的掛鉤（廢棄的滑輪）。燈掛上去之後，光會跟著它在整條纜線上來回掃。
# 纜線從原點畫到 終點；在兩端各停 停留時間 秒，方便玩家掛燈、取燈。
# 掛鉤是子節點 Hook（ItemHook），掛上去的燈每幀跟著掛鉤走（見 HeldItem）。

@export var 終點: Vector2 = Vector2(400, 0):
	set(value):
		終點 = value
		queue_redraw()
@export var 速度: float = 90.0
@export var 停留時間: float = 1.2
## 掛鉤原點在滑輪下方多遠
@export var 吊繩長度: float = 6.0

@onready var _hook: ItemHook = $Hook

var _t := 0.0


func _ready() -> void:
	_place(0.0)


func get_hook() -> ItemHook:
	return _hook


## 0 = 在起點、1 = 在終點
func get_progress() -> float:
	return _progress_at(_t)


## 停在端點時回傳 0 或 1；在路上回傳 -1
func get_parked_end() -> int:
	var p := _progress_at(_t)
	if p <= 0.0:
		return 0
	if p >= 1.0:
		return 1
	return -1


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	_place(_progress_at(_t))


func _leg_time() -> float:
	return 終點.length() / 速度


func _progress_at(t: float) -> float:
	# 一個循環：起點停留 → 去程 → 終點停留 → 回程
	var leg := _leg_time()
	var cycle := (停留時間 + leg) * 2.0
	var u := fmod(t, cycle)
	if u < 停留時間:
		return 0.0
	u -= 停留時間
	if u < leg:
		return u / leg
	u -= leg
	if u < 停留時間:
		return 1.0
	u -= 停留時間
	return 1.0 - u / leg


func _place(progress: float) -> void:
	_hook.position = 終點 * progress + Vector2(0, 吊繩長度)
	queue_redraw()


func _draw() -> void:
	var cable := Color(0.42, 0.44, 0.5)
	draw_line(Vector2.ZERO, 終點, cable, 2.0)
	draw_circle(Vector2.ZERO, 4.0, cable)
	draw_circle(終點, 4.0, cable)
	if is_node_ready():
		var wheel := _hook.position - Vector2(0, 吊繩長度)
		draw_circle(wheel, 5.0, cable.lightened(0.2))
		draw_line(wheel, _hook.position, cable, 2.0)

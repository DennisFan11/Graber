class_name HeldItem
extends RigidBody2D
## 可以拿起的物件（燈、石頭、齒輪）的基底。
## 拿著時接在手上一起移動；放開扳機就帶著手的速度掉落（可以丟出去）；
## 在掛鉤附近放開會掛上去。掛著或躺在地上都可以再拿起來。

## 被手抓起來時（記憶物件的劇情觸發用）
signal grabbed(hand: RigidHand)

@export var 握持偏移: Vector2 = Vector2(0, 10)
## 拿著時物件的重量往下拉那隻手。身體只在手抓住固定點時才受手臂影響，
## 所以這裡只影響手，不會把身體往下拉（「重物要不要拉動身體」還沒決定）。
@export var 重量拉手: bool = true

var _hand: RigidHand
var _hook: ItemHook
var _collision_layer: int
var _collision_mask: int


func _ready() -> void:
	_collision_layer = collision_layer
	_collision_mask = collision_mask
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC


func can_grab() -> bool:
	return _hand == null


func get_grab_kind() -> Grabbable.Kind:
	return Grabbable.Kind.ITEM


func is_held() -> bool:
	return _hand != null


func is_hung() -> bool:
	return _hook != null


func on_grabbed(hand: RigidHand) -> void:
	_leave_hook()
	_hand = hand
	_set_carried(true)
	grabbed.emit(hand)


func on_released(hand: RigidHand) -> void:
	_hand = null
	var hook := ItemHook.find_free(get_tree(), global_position)
	if hook != null:
		hang_on(hook)
		return

	_set_carried(false)
	linear_velocity = hand.linear_velocity


func hang_on(hook: ItemHook) -> void:
	_leave_hook()
	_hook = hook
	hook.occupant = self
	_set_carried(true)
	global_position = hook.get_hang_position()
	rotation = 0.0


## 掉到到不了的地方時，放回 position（見 ItemRespawnZone）
func respawn_at(position_: Vector2) -> void:
	_set_carried(false)
	global_position = position_
	rotation = 0.0
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0


func _physics_process(_delta: float) -> void:
	if _hook != null:
		# 掛鉤可能會動（例如掛在擺盪的鏈子上）
		global_position = _hook.get_hang_position()
		return
	if _hand == null:
		return

	global_position = _hand.global_position + 握持偏移
	rotation = 0.0
	if 重量拉手:
		_hand.apply_central_force(get_gravity() * mass)


func _leave_hook() -> void:
	if _hook == null:
		return
	_hook.occupant = null
	_hook = null


# 拿著或掛著時凍結、關掉碰撞，位置由手或掛鉤決定
func _set_carried(carried: bool) -> void:
	freeze = carried
	collision_layer = 0 if carried else _collision_layer
	collision_mask = 0 if carried else _collision_mask
	if carried:
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0

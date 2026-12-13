extends Node2D
# 手持燈的 headless 測試：撿燈、物件優先於牆、拿燈單手吊牆、掛鉤、從掛鉤取回、丟下、手的重力還原
const PLAYER := preload("res://GameLoop/PlayerManager/player/Player.tscn")
const TERRAIN := preload("res://GameLoop/TerrainManager/Terrains/TerrainBase.tscn")
const LAMP := preload("res://GameLoop/Items/Lamp/Lamp.tscn")
const HOOK := preload("res://GameLoop/Items/ItemHook/ItemHook.tscn")

var _player: Player
var _lamp: Lamp
var _floor: Node
var _hook: ItemHook
var _t := 0.0
var _step := 0
var _failures := 0
var _drop_y := 0.0


func _ready() -> void:
	_floor = _add_terrain([Vector2(-400, 50), Vector2(400, 50), Vector2(400, 150), Vector2(-400, 150)])
	_add_terrain([Vector2(-400, -600), Vector2(-54, -600), Vector2(-54, 150), Vector2(-400, 150)])
	_add_terrain([Vector2(54, -600), Vector2(400, -600), Vector2(400, 150), Vector2(54, 150)])
	_lamp = LAMP.instantiate()
	_lamp.position = Vector2(36, 42)
	add_child(_lamp)
	_player = PLAYER.instantiate()
	add_child(_player)


func _add_terrain(points: Array) -> Node:
	var t := TERRAIN.instantiate()
	t.polygon = PackedVector2Array(points)
	add_child(t)
	return t


func _press(action: StringName, on: bool) -> void:
	if on:
		Input.action_press(action, 1.0)
	else:
		Input.action_release(action)


# 把右搖桿推向目標點（相對身體的方向）
func _aim_right_hand_at(target: Vector2) -> void:
	var dir := (target - _player.get_body().global_position).normalized()
	Input.action_press(&"R_HAND_RIGHT", maxf(dir.x, 0.0))
	Input.action_press(&"R_HAND_LEFT", maxf(-dir.x, 0.0))
	Input.action_press(&"R_HAND_DOWN", maxf(dir.y, 0.0))
	Input.action_press(&"R_HAND_UP", maxf(-dir.y, 0.0))


func _check(name: String, ok: bool, detail: String = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		_failures += 1


func _physics_process(delta: float) -> void:
	_t += delta
	var hand_l := _player.get_hand(0)
	var hand_r := _player.get_hand(1)
	var body := _player.get_body()

	# 右手往右下伸向燈（燈緊貼右邊的牆），0.6 秒起按住右手抓取
	if _t >= 4.5 and _t < 5.2:
		_aim_right_hand_at(_lamp.global_position)
	else:
		_press(&"R_HAND_RIGHT", _t < 4.0)
		_press(&"R_HAND_LEFT", false)
		_press(&"R_HAND_UP", false)
		_press(&"R_HAND_DOWN", _t < 1.5)
	_press(&"R_GRAB", (_t >= 0.6 and _t < 4.3) or (_t >= 4.8 and _t < 5.6))
	# 左手往左抓牆
	_press(&"L_HAND_LEFT", _t >= 2.0 and _t < 6.3)
	_press(&"L_GRAB", _t >= 2.3 and _t < 6.3)

	if _step == 0 and _t >= 1.2:
		_step += 1
		_check("撿起燈", _player.get_held_item(1) == _lamp and _lamp.is_held(),
			"grab=%s" % RigidHand.GRAB_TYPE.keys()[hand_r.grab_type])
		_check("燈跟著手", _lamp.global_position.distance_to(hand_r.global_position) < 20.0,
			"dist=%.1f" % _lamp.global_position.distance_to(hand_r.global_position))

	if _step == 1 and _t >= 2.0:
		_step += 1
		_check("拿燈的手推牆也不會抓牆", hand_r.grab_type == RigidHand.GRAB_TYPE.HOLD,
			"grab=%s" % RigidHand.GRAB_TYPE.keys()[hand_r.grab_type])

	if _step == 2 and _t >= 3.0:
		_step += 1
		_floor.queue_free()

	if _step == 3 and _t >= 4.0:
		_step += 1
		_check("拿著燈，單手吊在牆上", hand_l.grab_type == RigidHand.GRAB_TYPE.WALL_GRAB
			and absf(body.linear_velocity.y) < 5.0 and _lamp.is_held(),
			"L=%s vy=%.1f" % [RigidHand.GRAB_TYPE.keys()[hand_l.grab_type], body.linear_velocity.y])

	if _step == 4 and _t >= 4.2:
		_step += 1
		_hook = HOOK.instantiate()
		add_child(_hook)
		_hook.global_position = _lamp.global_position - _hook.掛點偏移

	if _step == 5 and _t >= 4.6:
		_step += 1
		_check("在掛鉤旁放開會掛上去", _lamp.is_hung() and _hook.occupant == _lamp
			and _lamp.global_position.distance_to(_hook.get_hang_position()) < 0.5,
			"hung=%s" % _lamp.is_hung())
		_check("放開後手回到 IDLE", hand_r.grab_type == RigidHand.GRAB_TYPE.IDLE)

	if _step == 6 and _t >= 5.2:
		_step += 1
		_check("從掛鉤取回燈", _lamp.is_held() and _hook.occupant == null and not _lamp.is_hung(),
			"dist=%.1f grab=%s" % [hand_r.global_position.distance_to(_lamp.global_position),
				RigidHand.GRAB_TYPE.keys()[hand_r.grab_type]])
		_hook.queue_free()

	if _step == 7 and _t >= 5.65:
		_step += 1
		_drop_y = _lamp.global_position.y

	if _step == 8 and _t >= 6.2:
		_step += 1
		_check("離開掛鉤放開，燈會掉下去", not _lamp.is_held() and not _lamp.freeze
			and _lamp.global_position.y > _drop_y + 40.0,
			"dy=%.1f" % (_lamp.global_position.y - _drop_y))

	if _step == 9 and _t >= 6.5:
		_step += 1
		_check("放開牆後手的重力還原為 0", hand_l.gravity_scale == 0.0,
			"gravity_scale=%.1f" % hand_l.gravity_scale)
		print("RESULT %s (%d failed)" % ["OK" if _failures == 0 else "FAILED", _failures])
		get_tree().quit(1 if _failures > 0 else 0)

extends Node2D
# 光感晶石的 headless 測試：照到才長、被岩石擋住不長、長滿能抓、燈移開 1.5 秒後縮回並讓手放開。
const PLAYER := preload("res://GameLoop/PlayerManager/player/Player.tscn")
const TERRAIN := preload("res://GameLoop/TerrainManager/Terrains/TerrainBase.tscn")
const DARK := preload("res://GameLoop/TerrainManager/Terrains/DarkRock/terrain_dark_rock.tscn")
const LAMP := preload("res://GameLoop/Items/Lamp/Lamp.tscn")
const CRYSTAL := preload("res://GameLoop/Items/LightCrystal/LightCrystal.tscn")
const FAR := Vector2(3000, -3000)
const GRIP := Vector2(34, -10)

var _player: Player
var _bot: ClimbBot
var _lamp: Lamp
var _crystal: LightCrystal
var _floor: Node
var _blocker: Node
var _t := 0.0
var _failed := 0
var _done: Dictionary = {}


func _ready() -> void:
	_floor = _add(TERRAIN, [Vector2(-300, 50), Vector2(300, 50), Vector2(300, 150), Vector2(-300, 150)])
	# 右邊是抓不住的深色岩，只有晶石能抓
	_add(DARK, [Vector2(50, -300), Vector2(300, -300), Vector2(300, 50), Vector2(50, 50)])
	_blocker = _add(TERRAIN, [Vector2(-60, -80), Vector2(-40, -80), Vector2(-40, 20), Vector2(-60, 20)])
	_crystal = CRYSTAL.instantiate()
	_crystal.position = Vector2(50, -10)
	_crystal.rotation = PI  # 從岩壁往左長出來
	add_child(_crystal)
	_lamp = LAMP.instantiate()
	add_child(_lamp)
	_lamp.freeze = true
	_lamp.global_position = FAR
	_player = PLAYER.instantiate()
	add_child(_player)
	_bot = ClimbBot.new(_player)


func _add(scene: PackedScene, points: Array) -> Node:
	var t := scene.instantiate()
	t.polygon = PackedVector2Array(points)
	add_child(t)
	return t


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		_failed += 1


func _at(t: float, key: String) -> bool:
	if _t >= t and not _done.has(key):
		_done[key] = true
		return true
	return false


func _grab_type() -> String:
	return RigidHand.GRAB_TYPE.keys()[_player.get_hand(0).grab_type]


func _physics_process(delta: float) -> void:
	_t += delta
	_bot.reach(0, GRIP)
	ClimbBot.grab(0, (_t > 0.6 and _t < 1.0) or _t > 2.6)

	if _at(1.0, "dark"):
		_check("沒有燈時晶石不長、手抓不住", _crystal.get_growth() == 0.0 and _grab_type() != "WALL_GRAB",
			"growth=%.2f grab=%s" % [_crystal.get_growth(), _grab_type()])
		_lamp.global_position = Vector2(-100, -10)
	if _at(1.8, "blocked"):
		_check("燈被岩石擋住，晶石不長", _crystal.get_growth() == 0.0, "growth=%.2f" % _crystal.get_growth())
		_blocker.queue_free()
	if _at(2.5, "lit"):
		_check("照到後晶石長滿", _crystal.can_grab(), "growth=%.2f" % _crystal.get_growth())
	if _at(3.2, "grab"):
		_check("抓得住長出來的晶石", _grab_type() == "WALL_GRAB", "grab=%s" % _grab_type())
		_floor.queue_free()
	if _at(4.0, "hang"):
		var vy := _player.get_body().linear_velocity.y
		_check("單手吊在晶石上", _grab_type() == "WALL_GRAB" and absf(vy) < 20.0, "grab=%s vy=%.1f" % [_grab_type(), vy])
		_lamp.global_position = FAR
	if _at(5.2, "delay"):
		_check("燈移開 1.2 秒，晶石還在", _grab_type() == "WALL_GRAB" and _crystal.can_grab(),
			"grab=%s growth=%.2f" % [_grab_type(), _crystal.get_growth()])
	if _at(6.2, "retract"):
		var vy := _player.get_body().linear_velocity.y
		_check("過了縮回延遲，晶石縮回、手被迫放開、身體往下掉",
			not _crystal.can_grab() and _grab_type() != "WALL_GRAB" and vy > 100.0,
			"growth=%.2f grab=%s vy=%.0f" % [_crystal.get_growth(), _grab_type(), vy])
		var g := _player.get_hand(0).gravity_scale
		_check("被迫放開後手的重力還原為 0", g == 0.0, "gravity_scale=%.1f" % g)
		print("RESULT %s" % ("OK (0 failed)" if _failed == 0 else "FAILED (%d failed)" % _failed))
		get_tree().quit(0 if _failed == 0 else 1)

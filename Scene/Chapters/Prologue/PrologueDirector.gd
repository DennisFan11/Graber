class_name PrologueDirector
extends Node
## 序章的開場演出：站在崖邊的岩台幾秒後崩落，玩家一路掉進谷底。
## 掉落時鏡頭拉遠，讓玩家看見家有多高；落地停穩後鏡頭拉回來。

signal crumbled
signal landed

@export var 岩台: TerrainBase
@export var 崩落延遲: float = 3.5
@export var 墜落鏡頭倍率: float = 0.4
## 往下的速度超過這個值才算在墜落
@export var 墜落速度: float = 500.0
@export var 停穩秒數: float = 0.4

var _player_manager: PlayerManager

var _t := 0.0
var _crumbled := false
var _falling := false
var _landed := false
var _still_time := 0.0
var _camera_tween: Tween


func is_crumbled() -> bool:
	return _crumbled


func is_landed() -> bool:
	return _landed


func _physics_process(delta: float) -> void:
	_t += delta
	if not _crumbled and _t >= 崩落延遲:
		_crumble()
	if not _crumbled or _landed:
		return

	var vy := _player_manager.find().get_body().linear_velocity.y
	if not _falling and vy > 墜落速度:
		_falling = true
		_zoom(墜落鏡頭倍率, 1.0)
	elif _falling:
		_still_time = _still_time + delta if absf(vy) < 30.0 else 0.0
		if _still_time >= 停穩秒數:
			_landed = true
			_zoom(1.0, 1.5)
			landed.emit()


func _crumble() -> void:
	_crumbled = true
	岩台.get_body().process_mode = Node.PROCESS_MODE_DISABLED
	var tween := create_tween().set_parallel()
	tween.tween_property(岩台, "position:y", 岩台.position.y + 900.0, 1.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(岩台, "modulate:a", 0.0, 1.6)
	crumbled.emit()


func _zoom(scale: float, seconds: float) -> void:
	var camera := _player_manager.find().get_camera()
	if _camera_tween != null:
		_camera_tween.kill()
	_camera_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_property(camera, "zoom", Vector2.ONE * scale, seconds)

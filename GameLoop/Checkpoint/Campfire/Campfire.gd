class_name Campfire
extends PlayerZone
## 營火：玩家走進範圍就點亮，成為重生點。
## 在火邊停下來（坐下）一下，鏡頭拉遠，讓玩家看到爬了多高；離開時拉回來。

signal lit

@export var 坐下秒數: float = 0.8
## 坐下時身體速度要低於這個值
@export var 坐下速度: float = 40.0
@export var 鏡頭拉遠倍率: float = 0.5
@export var 鏡頭過渡秒數: float = 1.2

var _checkpoint_manager: CheckpointManager

var _lit := false
var _sit_time := 0.0
var _zoomed := false
var _camera_tween: Tween
var _flicker_time := 0.0

@onready var _spawn_point: Marker2D = $SpawnPoint
@onready var _flame: Polygon2D = $Flame
@onready var _light: PointLight2D = $Light
@onready var _light_energy: float = _light.energy


func _ready() -> void:
	_set_lit_visual(false)


func is_lit() -> bool:
	return _lit


func is_zoomed() -> bool:
	return _zoomed


func get_spawn_position() -> Vector2:
	return _spawn_point.global_position


func _physics_process(delta: float) -> void:
	_flicker(delta)

	if not contains_player():
		_sit_time = 0.0
		if _zoomed:
			_zoom(false)
		return

	if not _lit:
		_light_up()
	_checkpoint_manager.set_checkpoint(self)

	var speed := _player_manager.find().get_body().linear_velocity.length()
	_sit_time = _sit_time + delta if speed < 坐下速度 else 0.0
	if _sit_time >= 坐下秒數 and not _zoomed:
		_zoom(true)


func _light_up() -> void:
	_lit = true
	_set_lit_visual(true)
	lit.emit()


func _set_lit_visual(on: bool) -> void:
	_flame.visible = on
	_light.energy = _light_energy if on else _light_energy * 0.15


func _flicker(delta: float) -> void:
	if not _lit:
		return
	_flicker_time += delta
	var f := sin(_flicker_time * 11.0) * 0.06 + sin(_flicker_time * 17.3) * 0.04
	_light.energy = _light_energy * (1.0 + f)
	_flame.scale = Vector2(1.0, 1.0 + f * 2.0)


func _zoom(out: bool) -> void:
	_zoomed = out
	var camera := _player_manager.find().get_camera()
	var target := Vector2.ONE * (鏡頭拉遠倍率 if out else 1.0)
	if _camera_tween != null:
		_camera_tween.kill()
	_camera_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_property(camera, "zoom", target, 鏡頭過渡秒數)

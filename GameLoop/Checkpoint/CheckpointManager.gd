class_name CheckpointManager
extends Node
## 記住玩家最後點亮的營火；玩家掉進深淵時把他放回那裡。
## 還沒點亮任何營火時，放回這一章的起點。

signal checkpoint_changed(campfire: Campfire)
signal player_respawned(position: Vector2)

var _player_manager: PlayerManager

var _spawn_position: Vector2
var _campfire: Campfire


func _ready() -> void:
	DI.register("_checkpoint_manager", self)
	_spawn_position = _player_manager.find().get_body().global_position


func get_spawn_position() -> Vector2:
	return _spawn_position


func get_campfire() -> Campfire:
	return _campfire


func set_checkpoint(campfire: Campfire) -> void:
	if _campfire == campfire:
		return
	_campfire = campfire
	_spawn_position = campfire.get_spawn_position()
	checkpoint_changed.emit(campfire)


func respawn_player() -> void:
	_player_manager.find().teleport(_spawn_position)
	player_respawned.emit(_spawn_position)

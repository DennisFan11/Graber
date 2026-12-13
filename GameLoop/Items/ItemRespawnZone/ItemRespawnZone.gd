class_name ItemRespawnZone
extends PlayerZone
# 深淵：沒拿在手上的物件（燈、石頭）掉進這個範圍，就回到子節點 RespawnPoint 的位置，不扣玩家進度。
# 玩家自己掉進來，就回到最後點亮的營火（見 CheckpointManager）；拿在手上的物件跟著一起回去。

var _checkpoint_manager: CheckpointManager

@onready var _point: Marker2D = $RespawnPoint


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(_delta: float) -> void:
	if contains_player():
		_checkpoint_manager.respawn_player()


func _on_body_entered(body: Node2D) -> void:
	if body is HeldItem and not body.is_held() and not body.is_hung():
		body.respawn_at.call_deferred(_point.global_position)

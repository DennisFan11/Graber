class_name ItemRespawnZone
extends Area2D
# 深淵：沒拿在手上的物件（燈、石頭）掉進這個範圍，就回到子節點 RespawnPoint 的位置，不扣玩家進度。

@onready var _point: Marker2D = $RespawnPoint


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is HeldItem and not body.is_held() and not body.is_hung():
		body.respawn_at.call_deferred(_point.global_position)

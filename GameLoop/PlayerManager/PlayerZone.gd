class_name PlayerZone
extends Area2D
## 用玩家身體位置判斷「玩家在不在範圍裡」的區域基底（營火、劇情觸發、深淵）。
## 玩家的身體和手 collision_layer 都是 0，Area2D 的 body_entered 收不到，
## 所以每個物理幀拿身體位置去比對子節點 Shape 的矩形。

var _player_manager: PlayerManager

@onready var _shape: CollisionShape2D = $Shape


func contains_player() -> bool:
	return contains_point(_player_manager.find().get_body().global_position)


func contains_point(point: Vector2) -> bool:
	var rect := _shape.shape as RectangleShape2D
	var local := _shape.global_transform.affine_inverse() * point
	return Rect2(-rect.size * 0.5, rect.size).has_point(local)

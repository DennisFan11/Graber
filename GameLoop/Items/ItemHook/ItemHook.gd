@tool
class_name ItemHook
extends Node2D
## 固定掛鉤：拿著物件在附近放開，物件就掛上去。一個掛鉤只掛一樣東西。

const GROUP := &"item_hook"

@export var 吸附半徑: float = 36.0
@export var 掛點偏移: Vector2 = Vector2(0, 16):
	set(value):
		掛點偏移 = value
		queue_redraw()
## 釘身從原點往右的長度。燈要離岩壁夠遠，爬牆的手才不會誤抓到燈（物件優先於岩壁）
@export var 釘身長度: float = 32.0:
	set(value):
		釘身長度 = value
		queue_redraw()

var occupant: HeldItem


func _enter_tree() -> void:
	add_to_group(GROUP)


func get_hang_position() -> Vector2:
	return global_position + 掛點偏移


## 找 position 附近最近、還空著的掛鉤；沒有就回傳 null
static func find_free(tree: SceneTree, position: Vector2) -> ItemHook:
	var best: ItemHook = null
	var best_distance := INF
	for node in tree.get_nodes_in_group(GROUP):
		var hook := node as ItemHook
		if hook.occupant != null:
			continue
		var distance := position.distance_to(hook.get_hang_position())
		if distance <= hook.吸附半徑 and distance < best_distance:
			best = hook
			best_distance = distance
	return best


# 釘身往右釘進岩壁（原點放在岩壁左邊 釘身長度 - 2 px）；岩壁在左邊時把 scale.x 設成 -1
func _draw() -> void:
	var iron := Color(0.42, 0.44, 0.5)
	draw_line(Vector2(0, 0), Vector2(釘身長度, 0), iron, 4.0)
	draw_line(Vector2(0, 0), Vector2(0, 掛點偏移.y - 9), iron, 3.0)
	draw_arc(Vector2(-3, 掛點偏移.y - 9), 3.0, 0.0, PI, 8, iron, 3.0)

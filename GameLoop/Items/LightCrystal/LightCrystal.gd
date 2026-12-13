@tool
class_name LightCrystal
extends Node2D
# 光感晶石：被燈照到才長出握點（一片可以抓、可以站的晶石板），燈移開後 縮回延遲 秒縮回。
# 縮回時正抓著它的手會被迫放開（player.gd 每幀檢查抓住的東西 can_grab()）。
# 「照到」= 燈在 感應半徑 內，而且燈和晶石之間沒有地形擋住。
# 晶石板沿著本地 +x 長出去；整顆晶石用 rotation 決定方向。

@export var 長度: float = 34.0:
	set(value):
		長度 = value
		_rebuild()
@export var 厚度: float = 10.0:
	set(value):
		厚度 = value
		_rebuild()
@export var 生長時間: float = 0.35
@export var 縮回延遲: float = 1.5
## 燈離晶石多近才算照到；比燈的照亮半徑小一點，玩家看到晶石被照亮才會長
@export var 感應半徑: float = 220.0

const TERRAIN_MASK := 1
const BASE_COLOR := Color(0.55, 0.5, 0.95)
const LIT_COLOR := Color(1.0, 0.72, 0.45)

@onready var _body: StaticBody2D = $Body
@onready var _shape: CollisionPolygon2D = $Body/Shape

var _growth := 0.0         # 0 = 縮回，1 = 長滿（只有長滿時能抓）
var _unlit_time := INF     # 離上次被照到過了幾秒
var _solid := false


func _ready() -> void:
	_rebuild()
	if Engine.is_editor_hint():
		_growth = 1.0
		return
	_set_solid(false)


func can_grab() -> bool:
	return _growth >= 1.0


func is_lit() -> bool:
	return _unlit_time <= 0.0


func get_growth() -> float:
	return _growth


## 燈離開後還剩幾秒才開始縮回（被照著時就是 縮回延遲）
func time_left() -> float:
	return 縮回延遲 - minf(_unlit_time, 縮回延遲)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _sees_lamp():
		_unlit_time = 0.0
	else:
		_unlit_time += delta

	var before := _growth
	if _unlit_time <= 縮回延遲:
		_growth = minf(_growth + delta / 生長時間, 1.0)
	else:
		_growth = maxf(_growth - delta / (生長時間 * 0.5), 0.0)
	_set_solid(_growth >= 1.0)
	if before != _growth:
		queue_redraw()


func _sees_lamp() -> bool:
	var space := get_world_2d().direct_space_state
	# 根部貼在岩壁上，射線終點取在根部往外一點，不然會被自己貼著的岩壁擋住
	var target := to_global(Vector2(8, 0))
	for lamp: Node2D in get_tree().get_nodes_in_group(Lamp.GROUP):
		var from := lamp.global_position
		if from.distance_to(target) > 感應半徑:
			continue
		var query := PhysicsRayQueryParameters2D.create(from, target, TERRAIN_MASK, [_body.get_rid()])
		if space.intersect_ray(query).is_empty():
			return true
	return false


func _set_solid(solid: bool) -> void:
	if solid == _solid:
		return
	_solid = solid
	_shape.set_deferred(&"disabled", not solid)


func _slab_polygon(length: float) -> PackedVector2Array:
	var h := 厚度 * 0.5
	return PackedVector2Array([Vector2(0, -h), Vector2(length - 6.0, -h), Vector2(length, 0),
		Vector2(length - 6.0, h), Vector2(0, h)])


func _rebuild() -> void:
	if not is_node_ready():
		return
	_shape.polygon = _slab_polygon(長度)
	queue_redraw()


func _draw() -> void:
	# 根部的晶簇一直在，微微發光；握點依生長程度長出來
	var base := BASE_COLOR.lerp(LIT_COLOR, _growth)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -8), Vector2(5, -3), Vector2(5, 3), Vector2(-4, 8)]),
		base.darkened(0.25))
	if _growth > 0.01:
		var poly := _slab_polygon(maxf(長度 * _growth, 6.0))
		draw_colored_polygon(poly, Color(base, 0.35 + 0.65 * _growth))
		poly.append(poly[0])
		draw_polyline(poly, base.lightened(0.4), 1.5)

class_name Lamp
extends HeldItem
## 手持燈：一直亮著，照亮半徑內的地形，陰影跟著燈投射。
## 拿著時只剩一隻手能爬；掛在掛鉤上固定照亮一區；丟出去掉落時也保持亮著。

## 光貼圖的半徑（px），見 Lamp.tscn 的 GradientTexture2D：寬 256、從中心到邊緣
const _TEXTURE_RADIUS := 128.0
## 場上所有的燈；光感晶石用它找光源
const GROUP := &"lamp"

@export var 照亮半徑: float = 260.0:
	set(value):
		照亮半徑 = maxf(value, 1.0)
		if is_node_ready():
			_apply_radius()

@onready var _light: PointLight2D = %Light


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	super._ready()
	_apply_radius()


func get_light() -> PointLight2D:
	return _light


func _apply_radius() -> void:
	_light.texture_scale = 照亮半徑 / _TEXTURE_RADIUS

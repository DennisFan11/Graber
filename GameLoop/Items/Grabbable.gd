class_name Grabbable
extends RefCounted
## 統一抓取規則。手能抓的東西實作這幾個方法（duck typing）：
## - can_grab() -> bool：現在能不能抓
## - get_grab_kind() -> Grabbable.Kind：沒實作就當作固定點，讓既有的地形和草不用改
## - on_grabbed(hand: RigidHand)、on_released(hand: RigidHand)：可選

enum Kind {
	ANCHOR,     ## 固定點：岩壁、草、岩釘。手固定住，可以拉動身體
	ITEM,       ## 物件：燈、石頭、齒輪。接到手上一起移動，放開扳機就掉落
	MECHANISM,  ## 機關：拉桿、絞盤、繩索。手固定在機關上，拉動會帶動機關
}

## 手同時碰到多樣東西時，排前面的優先
const PRIORITY: Array[Kind] = [Kind.MECHANISM, Kind.ITEM, Kind.ANCHOR]


static func kind_of(target: Node) -> Kind:
	if target.has_method(&"get_grab_kind"):
		return target.get_grab_kind()
	return Kind.ANCHOR


## 從手碰到的東西裡挑出要抓的那一個；都不能抓就回傳 null
static func pick(surfaces: Array[Node]) -> Node:
	var best: Node = null
	var best_rank := PRIORITY.size()
	for surface in surfaces:
		if not surface.has_method(&"can_grab") or not surface.can_grab():
			continue
		var rank := PRIORITY.find(kind_of(surface))
		if rank < best_rank:
			best = surface
			best_rank = rank
	return best

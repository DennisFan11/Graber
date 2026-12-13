class_name ClimbBot
extends RefCounted
# 測試用的攀爬機器人：用真的輸入（搖桿、扳機）操作 Player，像玩家一樣瞄準看得到的握點。
# 搖桿的意義（見 player.gd）：
# - 手沒抓東西：手移到「身體 + 搖桿 × 手臂半徑」
# - 手抓住固定點：身體被拉到「手 + 搖桿 × 手臂半徑」

const AXES := [
	[&"L_HAND_LEFT", &"L_HAND_RIGHT", &"L_HAND_UP", &"L_HAND_DOWN"],
	[&"R_HAND_LEFT", &"R_HAND_RIGHT", &"R_HAND_UP", &"R_HAND_DOWN"],
]
const GRABS := [&"L_GRAB", &"R_GRAB"]
const ARM := Player.手臂半徑

var player: Player
var _active := -1      # 目前抓著牆、撐住身體的手；-1 = 還沒抓
var first_hand := -1   # 開始爬牆時先抓的手；-1 = 靠牆那一側的手
var avoid: Node2D       # 爬牆時不要在它旁邊按抓取（例如剛掛好的燈），null = 不避開
var _timer := 0.0


func _init(p: Player) -> void:
	player = p


static func stick(i: int, dir: Vector2) -> void:
	var a: Array = AXES[i]
	Input.action_press(a[0], maxf(-dir.x, 0.0))
	Input.action_press(a[1], maxf(dir.x, 0.0))
	Input.action_press(a[2], maxf(-dir.y, 0.0))
	Input.action_press(a[3], maxf(dir.y, 0.0))


static func grab(i: int, on: bool) -> void:
	if on:
		Input.action_press(GRABS[i], 1.0)
	else:
		Input.action_release(GRABS[i])


func body_pos() -> Vector2:
	return player.get_body().global_position


func hand_pos(i: int) -> Vector2:
	return player.get_hand(i).global_position


func is_grabbing(i: int) -> bool:
	return player.get_hand(i).grab_type == RigidHand.GRAB_TYPE.WALL_GRAB


## 空手伸向 point
func reach(i: int, point: Vector2) -> void:
	stick(i, ((point - body_pos()) / ARM).limit_length(1.0))


## 抓著的手把身體拉向 point
func pull_body(i: int, point: Vector2) -> void:
	stick(i, ((point - hand_pos(i)) / ARM).limit_length(1.0))


## 雙手交替爬一面垂直牆。wall_x 是牆面的 x，side = 1 牆在右邊、-1 在左邊。
## 撐住的手把身體拉到它上方；另一隻手伸向身體上方的牆面，抓到後換手。
func climb_wall(delta: float, wall_x: float, side: float) -> void:
	_timer += delta
	if _active < 0:
		var first := first_hand if first_hand >= 0 else (1 if side > 0.0 else 0)
		reach(first, Vector2(wall_x + side * 6.0, body_pos().y - 20.0))
		grab(first, _timer > 0.25)
		grab(1 - first, false)
		if is_grabbing(first):
			_active = first
			_timer = 0.0
		return

	var free := 1 - _active
	var anchor := hand_pos(_active)
	pull_body(_active, Vector2(wall_x - side * 16.0, anchor.y - ARM * 0.8))
	grab(_active, true)
	reach(free, Vector2(wall_x + side * 6.0, body_pos().y - ARM * 0.9))
	# 空手要先伸到撐住的手上方才按抓取，不然會在原地又抓回去；
	# 剛放開東西（例如剛把燈掛上去）的手也要先離開 0.25 秒，不然會把燈又拿起來
	var high_enough := hand_pos(free).y < anchor.y - 30.0
	var clear := avoid == null or hand_pos(free).distance_to(avoid.global_position) > 22.0
	grab(free, high_enough and clear and _timer > 0.25 and not is_grabbing(free))
	if is_grabbing(free) and high_enough:
		grab(free, true)
	if high_enough and is_grabbing(free):
		grab(_active, false)
		_active = free
		_timer = 0.0


## 在地上單手往 side 方向爬：手伸到前下方抓地，把身體拉過去，放開再伸。
## edge_x：前方的坑邊（沒有就留 NAN），手不會伸到坑邊外面。
func crawl(hand: int, side: float, edge_x := NAN) -> void:
	var b := body_pos()
	if not is_grabbing(hand):
		var target := b + Vector2(side * 44.0, 24.0)
		if not is_nan(edge_x) and (target.x - (edge_x - side * 8.0)) * side > 0.0:
			target.x = edge_x - side * 8.0
		reach(hand, target)
		var clear := avoid == null or hand_pos(hand).distance_to(avoid.global_position) > 22.0
		grab(hand, (hand_pos(hand).x - b.x) * side > 18.0 and clear)
		return
	var to := hand_pos(hand) + Vector2(side * 34.0, -24.0)
	if not is_nan(edge_x) and (to.x - (edge_x - side * 14.0)) * side > 0.0:
		to.x = edge_x - side * 14.0
	pull_body(hand, to)
	if (b.x - hand_pos(hand).x) * side > 14.0 or (not is_nan(edge_x) and absf(b.x - to.x) < 4.0):
		grab(hand, false)


## 單手爬上一階岩台。lip 是台緣的角，side = 1 台在右邊、-1 在左邊。
## 回傳 true 表示身體已經站上台面。
func one_hand_step(delta: float, hand: int, lip: Vector2, side: float) -> bool:
	_timer += delta
	var on_top := body_pos().y < lip.y and (body_pos().x - lip.x) * side > 0.0
	if on_top:
		grab(hand, false)
		stick(hand, Vector2.ZERO)
		return true

	if not is_grabbing(hand):
		var hp := hand_pos(hand)
		var above_top := hp.y < lip.y - 4.0
		if not above_top and (hp.x - lip.x) * side < 0.0:
			# 先把手舉到台緣上方（還在身體這一側），避免撞到台的側面
			reach(hand, lip + Vector2(-side * 6.0, -14.0))
			grab(hand, false)
		else:
			# 再往台面內側放下去抓
			reach(hand, lip + Vector2(side * 12.0, 4.0))
			grab(hand, true)
		return false

	# 抓住後先把身體直直拉到台面以上，再往台面內側拉，避免卡在台緣的角
	if body_pos().y > lip.y - 4.0:
		pull_body(hand, Vector2(lip.x - side * 14.0, lip.y - 30.0))
	else:
		pull_body(hand, lip + Vector2(side * 36.0, -16.0))
	return false


var grip_index := 0  # monkey() 目前撐住身體的握點


## 雙手輪流抓頭上的一排握點橫移（例如天花板往下長的晶石）。
## grips 是握點位置，依前進順序；next_ok 為 false 時空手先不抓下一個（例如下一顆晶石還沒長出來）。
## 回傳目前撐住身體的握點編號。
func monkey(delta: float, grips: Array, next_ok := true) -> int:
	_timer += delta
	if _active < 0:
		var first := first_hand if first_hand >= 0 else 0
		reach(first, grips[0])
		grab(first, hand_pos(first).distance_to(grips[0]) < 12.0)
		if is_grabbing(first):
			_active = first
			grip_index = 0
			_timer = 0.0
		return grip_index

	var free := 1 - _active
	var anchor := hand_pos(_active)
	grab(_active, true)
	if grip_index + 1 >= grips.size():
		pull_body(_active, anchor + Vector2(0, ARM * 0.9))
		return grip_index
	var target: Vector2 = grips[grip_index + 1]
	# 身體擺到兩個握點中間、比較高的那個握點下方，空手才搆得到下一個（握點一路往上時也一樣）
	var mid := (anchor + target) * 0.5
	mid.y = minf(anchor.y, target.y) + 36.0
	pull_body(_active, mid)
	reach(free, target)
	var near := hand_pos(free).distance_to(target) < 12.0
	grab(free, near and next_ok and _timer > 0.2 and not is_grabbing(free))
	if is_grabbing(free):
		grab(free, true)
		grab(_active, false)
		_active = free
		grip_index += 1
		_timer = 0.0
	return grip_index

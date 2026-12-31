class_name MapView
extends Control
## 지도 그림. 지역의 지도는 창보다 길어서 위아래로 굴려 본다(휠, 끌기, 위아래 키, 오른쪽 막대). 아래가 시작이고 맨 위가 보스다.
## 마우스를 올린 방(hovered)과 고른 방(picked)을 화면에 알린다. 외우주는 별 모양으로 한 화면에 그린다

signal hovered(id: int)
signal picked(id: int)

const BACK := Chart.NIGHT
const LINE := Color(0.62, 0.58, 0.62)
const GOAL := Color(1.0, 0.85, 0.35)
const HERO := Color(0.75, 0.95, 1.0)
const PLACE := 24.0
## 층 사이와 방 사이의 거리, 지도의 위아래 여백
const STEP := 118.0
const GAP := 150.0
const TOP := 84.0
const BOTTOM := 74.0
## 처음 열었을 때 지금 있는 방이 놓이는 높이(창의 비율)
const HERE := 0.74
const WHEEL := 96.0
const KEY_SPEED := 900.0
## 오른쪽의 작은 전체 지도
const STRIP := 30.0

var run: RunDirector
var hover: int = -1
## 지도의 맨 위에서 내려온 거리. aim으로 부드럽게 따라간다
var scroll: float = 0.0
var aim: float = 0.0
var _grab: Vector2 = Vector2.INF
var _moved: float = 0.0
var _strip: bool = false


func _ready() -> void:
	clip_contents = true
	mouse_exited.connect(func() -> void: _point(-1))
	center_on(run.state.node)


## 게임패드: 지금 있는 곳에서 시작해 한 칸씩 옮겨 가며 본다
func start_pad() -> void:
	if run.state.region != Regions.LAST:
		_point(maxi(run.state.goal if run.state.goal >= 0 else run.state.node, 0))


func step(way: Vector2) -> void:
	if run.state.region == Regions.LAST:
		return
	if hover < 0:
		start_pad()
		return
	var nodes: Array = run.state.map["nodes"]
	var here: Dictionary = nodes[hover]
	var from := place(here)
	var best := INF
	var to := -1
	for node: Dictionary in nodes:
		var off := place(node) - from
		if node["row"] != here["row"] - int(way.y) or way.x != 0.0 and off.x * way.x <= 1.0:
			continue
		if absf(off.x) < best:
			best = absf(off.x)
			to = node["id"]
	if to >= 0:
		_point(to)
		var row: int = nodes[to]["row"]
		aim = clampf(length() - BOTTOM - (row - 1) * STEP - _tall() * 0.5, 0.0, _limit())


func rows() -> int:
	return run.state.map["nodes"][-1]["row"]


## 지도 전체의 길이
func length() -> float:
	return TOP + BOTTOM + STEP * (rows() - 1) if run.state.region != Regions.LAST else _tall()


func _tall() -> float:
	return maxf(size.y, custom_minimum_size.y)


func _limit() -> float:
	return maxf(length() - _tall(), 0.0)


func center_on(id: int) -> void:
	if run.state.region == Regions.LAST:
		return
	var row: int = run.state.map["nodes"][maxi(id, 0)]["row"]
	aim = clampf(length() - BOTTOM - (row - 1) * STEP - _tall() * HERE, 0.0, _limit())
	scroll = aim


## 위로 갈수록 음수
func move(by: float) -> void:
	aim = clampf(aim + by, 0.0, _limit())


func _process(delta: float) -> void:
	if run.state.region == Regions.LAST:
		return
	var way := Input.get_axis(&"move_up", &"move_down")
	if absf(way) < 0.2:
		way = Input.get_axis(&"ui_up", &"ui_down")
	if absf(way) > 0.2 and not Keys.pad:
		move(way * KEY_SPEED * delta)
	if absf(scroll - aim) > 0.3:
		scroll = lerpf(scroll, aim, 1.0 - exp(-16.0 * delta))
		if _grab == Vector2.INF and hover >= 0 and not Keys.pad:
			_point(at(get_local_mouse_position()))
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if run.state.region == Regions.LAST:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _strip:
			_to_strip(motion.position.y)
		elif _grab != Vector2.INF:
			_moved += motion.relative.length()
			move(-motion.relative.y)
			scroll = aim
			queue_redraw()
		_point(-1 if _strip else at(motion.position))
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if button.pressed:
				move(WHEEL * (-1.0 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0) * maxf(button.factor, 0.2))
			accept_event()
		elif button.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if button.pressed:
				_strip = button.position.x > size.x - STRIP
				_grab = button.position
				_moved = 0.0
				if _strip:
					_to_strip(button.position.y)
			else:
				# 끌어서 움직인 것은 고른 것으로 치지 않는다
				var id := at(button.position) if _grab != Vector2.INF and not _strip and _moved < 6.0 else -1
				_grab = Vector2.INF
				_strip = false
				if id >= 0:
					picked.emit(id)


func _to_strip(y: float) -> void:
	aim = clampf((y - 20.0) / (_tall() - 40.0) * length() - _tall() * 0.5, 0.0, _limit())


func _point(id: int) -> void:
	if id != hover:
		hover = id
		hovered.emit(id)
		queue_redraw()


## 그 자리에 있는 방. 없으면 -1
func at(point: Vector2) -> int:
	for node: Dictionary in run.state.map["nodes"]:
		if place(node).distance_to(point) < PLACE + 7.0:
			return node["id"]
	return -1


## 창 안에서의 자리. 굴린 만큼 옮겨져 있다
func place(node: Dictionary) -> Vector2:
	# 방마다 조금씩 어긋나게 놓아 손으로 그린 듯하게. 지도가 같으면 자리도 같다
	var mix := absi(hash([run.state.seed_value, node["id"]]))
	var nudge := Vector2.ZERO if node["width"] == 1 else Vector2(mix % 100, mix / 100 % 100) / 100.0 - Vector2.ONE * 0.5
	var wide := maxf(size.x, custom_minimum_size.x) - STRIP
	return Vector2(wide * 0.5 + (node["col"] - (node["width"] - 1) * 0.5) * GAP + nudge.x * 40.0, length() - BOTTOM - (node["row"] - 1) * STEP + nudge.y * 34.0 - scroll)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	for i in 110:
		var a := absi(hash(i * 11 + 3))
		# 먼 별일수록 천천히 흐른다
		var far := 0.25 + float(a % 5) * 0.09
		var spot := Vector2(float(a % 1009) / 1009.0 * size.x, fposmod(float(a / 1009 % 997) / 997.0 * size.y - scroll * far, size.y))
		draw_circle(spot, 0.7 + float(a % 3) * 0.3, Color(0.85, 0.88, 1.0, 0.18 + 0.25 * float(a % 7) / 7.0))
	if run.state.region == Regions.LAST:
		_draw_outer()
	else:
		_draw_paths()
		_draw_rooms()
		_draw_edges()
		_draw_strip()
	draw_rect(Rect2(Vector2.ZERO, size), Color(Chart.GOLD, 0.4), false, 1.2)


func _draw_paths() -> void:
	var state := run.state
	var nodes: Array = state.map["nodes"]
	var ahead := RunMap.reach(state.map, state.node)
	var goal := hover if hover >= 0 and ahead.has(hover) else state.goal
	# 층마다 왼쪽에 구역 번호
	for row in range(1, rows() + 1):
		var y := length() - BOTTOM - (row - 1) * STEP - scroll
		if y > -20.0 and y < size.y + 20.0:
			draw_line(Vector2(46, y), Vector2(size.x - STRIP - 12.0, y), Color(1, 1, 1, 0.035), 1.0)
			draw_string(Chart.body(), Vector2(12, y + 6), str(int(Regions.ALL[state.region]["first"]) + row - 1), HORIZONTAL_ALIGNMENT_CENTER, 28, 16, Color(Chart.GOLD, 0.85 if row == nodes[state.node]["row"] else 0.4))
	for node: Dictionary in nodes:
		for next: int in node["next"]:
			var a := place(node)
			var b := place(nodes[next])
			if maxf(a.y, b.y) < -20.0 or minf(a.y, b.y) > size.y + 20.0:
				continue
			var walked := _walked(node["id"], next)
			var on_way: bool = goal >= 0 and ahead.has(node["id"]) and RunMap.reaches(state.map, next, goal)
			var color := Color(LINE, 0.18)
			var wide := 2.0
			if walked or on_way:
				color = HERO if walked else GOAL
				wide = 4.5
			elif node["id"] == state.node:
				color = Color(1, 1, 1, 0.95)
				wide = 3.0
			elif ahead.has(node["id"]):
				color = Color(LINE, 0.6)
			# 그림에 닿기 전에 멈춰서 방이 또렷하게 보이게
			var way := (b - a).normalized() * (PLACE + 9.0)
			if walked or on_way or node["id"] == state.node:
				draw_line(a + way, b - way, color, wide, true)
			else:
				draw_dashed_line(a + way, b - way, color, wide, 9.0, true, true)


func _draw_rooms() -> void:
	var state := run.state
	var ahead := RunMap.reach(state.map, state.node)
	for node: Dictionary in state.map["nodes"]:
		var id: int = node["id"]
		var spot := place(node)
		if spot.y < -60.0 or spot.y > size.y + 60.0:
			continue
		var known: bool = ahead.has(id) or state.trail.has(id)
		var passed: bool = state.trail.has(id) and id != state.node
		var color := tint(node)
		var r := PLACE + (9.0 if node["kind"] == "boss" else 0.0)
		draw_circle(spot, r, color.darkened(0.74) if known else BACK.lightened(0.04), true, -1.0, true)
		draw_arc(spot, r, 0.0, TAU, 40, Color(color, (0.45 if passed else 0.95) if known else 0.22), 2.5, true)
		MapIcons.draw(self, RunMap.icon(node), spot, r * 0.66, Color(color, (0.5 if passed else 1.0) if known else 0.25))
		if id == state.node:
			draw_arc(spot, r + 7.0, 0.0, TAU, 40, HERO, 4.0, true)
			_beside(spot, r + 14.0, "지금 여기", HERO)
		elif id == state.goal or id == hover:
			draw_arc(spot, r + 6.0, 0.0, TAU, 40, GOAL, 3.0, true)
			if id == state.goal:
				_beside(spot, r + 13.0, "목적지", GOAL)


## 방의 옆에 붙이는 글. 오른쪽 끝에 가까우면 왼쪽에
func _beside(spot: Vector2, off: float, text: String, color: Color) -> void:
	var half := Chart.strong().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x * 0.5
	var side := -1.0 if spot.x + off + half * 2.0 > size.x - STRIP - 4.0 else 1.0
	_tag(spot + Vector2((off + half) * side, 5.0), text, color)


func _tag(at_spot: Vector2, text: String, color: Color) -> void:
	var font := Chart.strong()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string_outline(font, at_spot - Vector2(wide * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 7, BACK)
	draw_string(font, at_spot - Vector2(wide * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)


## 위아래에 지도가 더 있으면 끝을 어둡게 하고 무엇이 있는지 알린다
func _draw_edges() -> void:
	var wide := size.x - STRIP
	for up: bool in [true, false]:
		var more := scroll if up else _limit() - scroll
		var show_now := clampf(more / 60.0, 0.0, 1.0)
		if show_now <= 0.0:
			continue
		var edge := 0.0 if up else size.y
		var inner := edge + (70.0 if up else -46.0)
		var dark := Color(BACK, show_now)
		var clear := Color(BACK, 0.0)
		draw_polygon(PackedVector2Array([Vector2(0, edge), Vector2(wide, edge), Vector2(wide, inner), Vector2(0, inner)]), PackedColorArray([dark, dark, clear, clear]))
		if up:
			var left: int = rows() - int(run.state.map["nodes"][run.state.node]["row"])
			if left > 0:
				_tag(Vector2(wide * 0.5, 26), "▲  보스까지 %d구역" % left, Color(1.0, 0.62, 0.62, show_now))


## 오른쪽의 작은 전체 지도. 누르거나 끌면 그 자리로 간다
func _draw_strip() -> void:
	var x := size.x - STRIP
	draw_rect(Rect2(x, 0, STRIP, size.y), Color(0.01, 0.015, 0.05, 0.75))
	var scale_y := (size.y - 40.0) / length()
	draw_rect(Rect2(x + 4.0, 20.0 + scroll * scale_y, STRIP - 8.0, size.y * scale_y), Color(1, 1, 1, 0.1))
	draw_rect(Rect2(x + 4.0, 20.0 + scroll * scale_y, STRIP - 8.0, size.y * scale_y), Color(Chart.GOLD, 0.7), false, 1.2)
	var state := run.state
	for node: Dictionary in state.map["nodes"]:
		var spot := Vector2(x + STRIP * 0.5 + (node["col"] - (node["width"] - 1) * 0.5) * 5.0, 20.0 + (length() - BOTTOM - (node["row"] - 1) * STEP) * scale_y)
		var id: int = node["id"]
		var big: bool = id == state.node or id == state.goal or node["kind"] == "boss"
		draw_circle(spot, 3.4 if big else 1.6, HERO if id == state.node else (GOAL if id == state.goal else Color(tint(node), 1.0 if big else 0.7)))


func _walked(from: int, to: int) -> bool:
	var trail: Array = run.state.trail
	for i in range(1, trail.size()):
		if trail[i - 1] == from and trail[i] == to:
			return true
	return false


## 바로 다음 방은 문과 같은 보상 색, 먼 방은 금색이나 파란색
func tint(node: Dictionary) -> Color:
	if node["mystery"]:
		return Color(0.8, 0.7, 1.0)
	match node["kind"]:
		"mid":
			return Color(1.0, 0.55, 0.45)
		"boss":
			return Color(1.0, 0.35, 0.4)
		"shop":
			return Color(0.95, 0.95, 1.0)
		"fountain":
			return Color(0.4, 0.95, 0.65)
		"garden":
			return Color(0.75, 0.45, 0.95)
		"empty":
			return Color(0.65, 0.68, 0.75)
	var spec := run.door_to(node["id"])
	if not spec.is_empty() and not spec["reward"].is_empty():
		return Rewards.color(spec["reward"])
	return Rewards.BLUE_COLOR if node["blue"] else Rewards.GOLD_COLOR


func _draw_outer() -> void:
	var state := run.state
	var tunnels := state.tunnels
	var middle := size * Vector2(0.5, 0.56)
	var hero := Color(0.75, 0.95, 1.0)
	var gate := Vector2(middle.x, 48.0)
	var here := middle
	if tunnels["found"]:
		draw_line(middle, gate, GOAL, 4.0, true)
	for i in RunRules.TUNNELS:
		# 위쪽은 빛의 근원 자리로 비워 둔다
		var way := Vector2.UP.rotated(deg_to_rad(60.0 + 60.0 * i))
		var done: bool = tunnels["done"].has(i)
		var color := Color(0.5, 0.52, 0.62, 0.5) if done else Rewards.GOLD_COLOR
		draw_line(middle, middle + way * 222.0, Color(LINE, 0.35 if done else 0.95), 2.0, true)
		for step in range(1, RunRules.TUNNEL_ROOMS + 1):
			var spot: Vector2 = middle + way * (74.0 * step)
			draw_circle(spot, 16.0, BACK)
			draw_arc(spot, 15.0, 0.0, TAU, 28, color, 2.0, true)
			MapIcons.draw(self, "mid" if step == RunRules.TUNNEL_ROOMS and tunnels["mids"].has(i) else "fight", spot, 10.5, color)
			if state.room.get("tunnel", -1) == i and state.room.get("step", 0) == step:
				here = spot
	draw_circle(middle, 21.0, BACK)
	draw_arc(middle, 20.0, 0.0, TAU, 32, Color.WHITE, 2.0, true)
	MapIcons.draw(self, "shop", middle, 13.0, Color.WHITE)
	var light := Color(1.0, 0.95, 0.75) if tunnels["found"] else Color(0.5, 0.5, 0.6, 0.6)
	draw_circle(gate, 23.0, BACK)
	draw_arc(gate, 22.0, 0.0, TAU, 32, light, 2.0, true)
	MapIcons.draw(self, "boss", gate, 14.0, light)
	if state.room.get("kind", "") == "boss":
		here = gate
	draw_arc(here, 28.0, 0.0, TAU, 36, hero, 3.5, true)

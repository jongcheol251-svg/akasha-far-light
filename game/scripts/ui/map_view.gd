class_name MapView
extends Control
## 지도 그림. 마우스를 올린 방(hovered)과 고른 방을 화면에 알린다. 외우주는 별 모양으로 그린다

signal hovered(id: int)
signal picked(id: int)

const BACK := Chart.NIGHT
const LINE := Color(0.62, 0.58, 0.62)
const GOAL := Color(1.0, 0.85, 0.35)
const PLACE := 15.0

var run: RunDirector
var hover: int = -1


func _ready() -> void:
	mouse_exited.connect(func() -> void: _point(-1))


func _gui_input(event: InputEvent) -> void:
	if run.state.region == 3:
		return
	if event is InputEventMouseMotion:
		_point(at((event as InputEventMouseMotion).position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := at((event as InputEventMouseButton).position)
		if id >= 0:
			accept_event()
			picked.emit(id)


func _point(id: int) -> void:
	if id != hover:
		hover = id
		hovered.emit(id)
		queue_redraw()


## 그 자리에 있는 방. 없으면 -1
func at(point: Vector2) -> int:
	for node: Dictionary in run.state.map["nodes"]:
		if place(node).distance_to(point) < PLACE + 5.0:
			return node["id"]
	return -1


func place(node: Dictionary) -> Vector2:
	var rows: int = run.state.map["nodes"][-1]["row"]
	var step := (size.y - 60.0) / (rows - 1)
	# 방마다 조금씩 어긋나게 놓아 손으로 그린 듯하게. 지도가 같으면 자리도 같다
	var nudge := 0.0 if node["width"] == 1 else float(hash([run.state.seed_value, node["id"]]) % 100) / 100.0 - 0.5
	return Vector2(size.x * 0.5 + (node["col"] - (node["width"] - 1) * 0.5) * 125.0 + nudge * 34.0, size.y - 28.0 - (node["row"] - 1) * step)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	for i in 90:
		var a := absi(hash(i * 11 + 3))
		draw_circle(Vector2(float(a % 1009) / 1009.0, float(a / 1009 % 997) / 997.0) * size, 0.7 + float(a % 3) * 0.3, Color(0.85, 0.88, 1.0, 0.18 + 0.25 * float(a % 7) / 7.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color(Chart.GOLD, 0.4), false, 1.2)
	if run.state.region == 3:
		_draw_outer()
		return
	var state := run.state
	var nodes: Array = state.map["nodes"]
	var ahead := RunMap.reach(state.map, state.node)
	var goal := hover if hover >= 0 and ahead.has(hover) else state.goal
	var hero := Color(0.75, 0.95, 1.0)
	for node: Dictionary in nodes:
		for next: int in node["next"]:
			var walked := _walked(node["id"], next)
			var color := Color(LINE, 0.95 if ahead.has(node["id"]) else 0.22)
			if walked:
				color = hero
			elif goal >= 0 and ahead.has(node["id"]) and RunMap.reaches(state.map, next, goal):
				color = GOAL
			draw_line(place(node), place(nodes[next]), color, 4.0 if walked or color == GOAL else 2.0, true)
	for node: Dictionary in nodes:
		var id: int = node["id"]
		var spot := place(node)
		var known: bool = ahead.has(id) or state.trail.has(id)
		var color := tint(node)
		var r := PLACE + (4.0 if node["kind"] == "boss" else 0.0)
		draw_circle(spot, r + 2.0, BACK)
		draw_circle(spot, r, color.darkened(0.72) if known else BACK.lightened(0.04))
		draw_arc(spot, r, 0.0, TAU, 28, Color(color, 0.9 if known else 0.25), 2.0, true)
		MapIcons.draw(self, RunMap.icon(node), spot, r * 0.72, Color(color, 1.0 if known else 0.28))
		if id == state.node:
			draw_arc(spot, r + 6.0, 0.0, TAU, 32, hero, 3.5, true)
		elif id == state.goal or id == hover:
			draw_arc(spot, r + 5.0, 0.0, TAU, 32, GOAL, 2.5, true)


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
		draw_line(middle, middle + way * 205.0, Color(LINE, 0.35 if done else 0.95), 2.0, true)
		for step in [1, 2]:
			var spot: Vector2 = middle + way * (105.0 * step)
			draw_circle(spot, 18.0, BACK)
			draw_arc(spot, 17.0, 0.0, TAU, 28, color, 2.0, true)
			MapIcons.draw(self, "mid" if step == 2 and tunnels["mids"].has(i) else "fight", spot, 12.0, color)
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

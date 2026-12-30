class_name RoomHost
extends RefCounted
## 전투 한 칸(Game)을 빌려 쓰는 진행자의 공통. 한 판은 RunDirector, 항구와 탐사선은 Home

var game: Game
## 화면에서 이미 다른 글이 차지한 자리
var busy: Array[Rect2] = []


## 누가 걸어 다니는가
func hero_id() -> String:
	return "lisha"


func tick(_delta: float) -> void:
	pass


## 차례가 바뀌었다(Game.take)
func turn(_seat: Seat) -> void:
	pass


## 전투의 사건(README의 목록)
func notify(_event: String, _ctx: Dictionary) -> void:
	pass


## 결산의 장부에 적는다. kind: dealt, mend, uses
func tally(_kind: String, _key: String, _amount: float) -> void:
	pass


## 한 타격의 피해를 원래 공격과 그것을 키운 유물에 나눠 적는다
func share(_base: String, _dealt: float, _lifts: Dictionary) -> void:
	pass


## 치명타가 터진 자리에 피해를 띄운다
func pop_crit(_target: Enemy, _dealt: float) -> void:
	pass


## 쓰러질 때 다시 일어날 체력. 0이면 쓰러진다
func saved(_cause: Array) -> void:
	pass


func try_revive() -> float:
	return 0.0


func finished(_won: bool) -> void:
	pass


func draw(_hud: Hud, _size: Vector2) -> void:
	pass


## 장치, 문, 보상의 글자
func draw_props(hud: Hud) -> void:
	var tags: Array[Vector2] = []
	for prop in game.props:
		# 닫힌 문의 글자는 열릴 때 보인다
		if prop.label == "" or not prop.enabled or prop.done_by.has(game.me.index):
			continue
		var at := hud._screen_pos(prop.position + Vector3(0, 2.4, 0))
		# 화면 위로 벗어나면 끝에 붙인다. 문이 맨 위, 나머지는 그 아래
		var is_door: bool = prop.data.get("role", "") == "door"
		at.y = maxf(at.y, 88.0 if is_door else 140.0)
		# 넓은 방에서는 문이 화면 밖에 있을 수 있다. 이름을 화면 끝에 붙이고 화살표로 방향을 알린다
		if is_door and not game.camera_rig.is_on_screen(prop.position):
			var size := hud.get_viewport().get_visible_rect().size
			hud.edge_arrow(prop.position, size, Color(1.0, 0.85, 0.35), 10.0)
			at = Vector2(clampf(at.x, 150.0, size.x - 150.0), minf(at.y, size.y - 210.0))
			while tags.any(func(other: Vector2) -> bool: return absf(other.x - at.x) < 200.0 and absf(other.y - at.y) < 84.0):
				at.y += 12.0
		elif is_door and Arena.floor != null and Arena.floor.temple:
			while tags.any(func(other: Vector2) -> bool: return absf(other.x - at.x) < 110.0 and absf(other.y - at.y) < 52.0):
				at.y += 8.0
		for taken in busy:
			if taken.intersects(Rect2(at - Vector2(110, 46), Vector2(220, 96))):
				at.y = taken.end.y + 50.0
		if is_door:
			tags.append(at)
		var on := game.focus_prop == prop
		var color := Color(1.0, 0.9, 0.4) if on else Color.WHITE
		if prop.data.has("icon"):
			MapIcons.draw(hud._canvas, prop.data["icon"], at + Vector2(0, -31), 11.0, color)
		var mark: String = "▶ " if prop.data.get("mark", false) else ""
		hud._text(at, mark + ("F  " if on else "") + prop.label, 20, Color(1.0, 0.85, 0.35) if mark != "" else color)
		# 신전에는 문이 많아 설명은 가까이 갔을 때만 적는다
		if is_door and not on and Arena.floor != null and Arena.floor.temple and prop.position.distance_to(game.hero.position) > 5.5:
			continue
		if prop.sub != "":
			hud._text(at + Vector2(0, 22), prop.sub, 15, color.darkened(0.1))
		if prop.data.has("about"):
			hud._text(at + Vector2(0, 22 if prop.sub == "" else 42), prop.data["about"][0], 14, (prop.data["about"][1] as Color).lightened(0.35))

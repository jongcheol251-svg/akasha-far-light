class_name RoomHost
extends RefCounted
## 전투 한 칸(Game)을 빌려 쓰는 진행자의 공통. 한 판은 RunDirector, 탐사선은 Ship

var game: Game


func tick(_delta: float) -> void:
	pass


## 전투의 사건(README의 목록)
func notify(_event: String, _ctx: Dictionary) -> void:
	pass


## 쓰러질 때 다시 일어날 체력. 0이면 쓰러진다
func try_revive() -> float:
	return 0.0


func finished(_won: bool) -> void:
	pass


func draw(_hud: Hud, _size: Vector2) -> void:
	pass


## 장치, 문, 보상의 글자
func draw_props(hud: Hud) -> void:
	for prop in game.props:
		# 닫힌 문의 글자는 열릴 때 보인다
		if prop.label == "" or not prop.enabled:
			continue
		var at := hud._screen_pos(prop.position + Vector3(0, 2.4, 0))
		# 화면 위로 벗어나면 끝에 붙인다. 문이 맨 위, 나머지는 그 아래
		at.y = maxf(at.y, 88.0 if prop.data.get("role", "") == "door" else 140.0)
		var on := game.focus_prop == prop
		var color := Color(1.0, 0.9, 0.4) if on else Color.WHITE
		if prop.data.has("icon"):
			MapIcons.draw(hud._canvas, prop.data["icon"], at + Vector2(0, -31), 11.0, color)
		var mark: String = "▶ " if prop.data.get("mark", false) else ""
		hud._text(at, mark + ("F  " if on else "") + prop.label, 20, Color(1.0, 0.85, 0.35) if mark != "" else color)
		if prop.sub != "":
			hud._text(at + Vector2(0, 22), prop.sub, 15, color.darkened(0.1))

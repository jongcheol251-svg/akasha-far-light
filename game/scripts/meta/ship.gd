class_name Ship
extends RoomHost
## 탐사선: 걸어 다니는 방. 자리마다 같은 이름의 화면(scripts/ui/meta/이름.gd)을 연다. 없으면 '준비 중'으로 보인다.

## 새 자리는 여기에 한 줄 더한다. who가 있으면 화면에 인물 이름을 넘긴다
const STATIONS := [
	{"id": "depart", "name": "출발 장치", "at": Vector3(0, 0, -7), "color": Color(0.3, 0.85, 0.8)},
	{"id": "recorder", "name": "항해 기록기", "at": Vector3(-8, 0, -5), "color": Color(0.5, 0.6, 1.0)},
	{"id": "keepsakes", "name": "소지품 보관함", "at": Vector3(8, 0, -5), "color": Color(0.7, 0.6, 0.9)},
	{"id": "forms", "name": "장비 형태", "at": Vector3(9, 0, 0), "color": Color(0.9, 0.5, 0.4)},
	{"id": "contracts", "name": "위험 항로 계약", "at": Vector3(-9, 0, 0), "color": Color(0.9, 0.3, 0.35)},
	{"id": "works", "name": "탐사선 공사", "at": Vector3(-8, 0, 5), "color": Color(0.8, 0.7, 0.4)},
	{"id": "goals", "name": "목표 목록", "at": Vector3(8, 0, 5), "color": Color(0.6, 0.8, 0.5)},
	{"id": "album", "name": "탐사 기록", "at": Vector3(-4.6, 0, 6.3), "color": Color(0.55, 0.75, 0.95)},
	{"id": "talk", "who": "trader", "name": "흑령회 상인", "at": Vector3(4, 0, 3), "color": Color(0.35, 0.25, 0.5), "shape": "person"},
	{"id": "talk", "who": "boden", "name": "보든", "at": Vector3(-4.5, 0, -2.5), "color": Color(0.75, 0.6, 0.35), "shape": "person"},
	{"id": "talk", "who": "baekha", "name": "백하", "at": Vector3(4.5, 0, -2.5), "color": Color(0.25, 0.35, 0.65), "shape": "person"},
	{"id": "talk", "who": "sirius", "name": "시리우스", "at": Vector3(-4.5, 0, 3), "color": Color(0.85, 0.85, 0.9), "shape": "person"},
	{"id": "talk", "who": "rubelia", "name": "루벨리아", "at": Vector3(-2.2, 0, -0.5), "color": Color(0.8, 0.3, 0.3), "shape": "person"},
	{"id": "talk", "who": "louis", "name": "루이", "at": Vector3(2.2, 0, -0.5), "color": Color(0.5, 0.7, 0.9), "shape": "person"},
	# meet: 한 판에서 만난 뒤에 나타난다
	{"id": "talk", "who": "bryn", "name": "브린", "at": Vector3(-6.4, 0, 0.4), "color": Color(0.35, 0.15, 0.45), "shape": "person", "meet": true},
	{"id": "talk", "who": "robin", "name": "로빈", "at": Vector3(6.4, 0, 0.4), "color": Color(0.35, 0.5, 0.25), "shape": "person", "meet": true},
	{"id": "talk", "who": "florain", "name": "플로레인", "at": Vector3(0, 0, 6.6), "color": Color(0.9, 0.55, 0.2), "shape": "person", "meet": true},
]

var app: App
## 그리는 동안 그림을 붙들어 둔다. 놓으면 흰 네모로 나온다
var _face: Texture2D = null
var _face_mood := ""


func _init(owner_app: App) -> void:
	app = owner_app


func hero_id() -> String:
	var id: String = app.save.data["hero"]
	return id if id in MetaRules.heroes(app.save) else "lisha"


func enter() -> void:
	game.hero.hp = game.hero.max_hp()
	game.load_room({"half": Vector2(12, 9), "color": Color(0.17, 0.2, 0.24), "start": Vector3(0, 0, 4)})
	for station: Dictionary in STATIONS:
		var who: String = station.get("who", "")
		if station.get("meet", false) and not Companions.met(app.save, who):
			continue
		# 지금 조작하는 사람의 자리에는 리샤가 서 있다
		if who == hero_id():
			station = station.merged({"who": "lisha", "name": "리샤", "color": Color(0.8, 0.1, 0.12)}, true)
			who = "lisha"
		game.add_prop(station["at"], {"label": station["name"] + (" · 모험단" if Companions.joined(app.save, who) else ""), "color": station["color"], "shape": station.get("shape", "box"),
			"data": station, "action": app.open_station.bind(station["id"], station)})


## 돌아온 모험가의 한마디: 화면 위의 얇은 창과 얼굴
func _draw_greeting(hud: Hud, size: Vector2) -> void:
	var who := hero_id()
	var line := Texts.pick_for(app.save, who, true).replace("(임시) ", "")
	var width := hud.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var rect := Rect2(size.x * 0.5 - (width + 124.0) * 0.5, 42, width + 124.0, 66)
	hud.plate(rect, Color(0.05, 0.075, 0.21, 0.94), Chart.GOLD.lerp(Portraits.color(who), 0.35))
	for x: float in [rect.position.x, rect.end.x]:
		for y: float in [rect.position.y, rect.end.y]:
			Chart.star(hud._canvas, Vector2(x, y), 7.0, Chart.GOLD.lerp(Portraits.color(who), 0.35))
	var mood := Texts.mood_for(app.save, who, true)
	if mood != _face_mood:
		_face_mood = mood
		_face = Portraits.face(who, mood)
	if _face != null:
		# 머리만 잘라 창 위로 조금 솟게 그린다
		hud._canvas.draw_texture_rect_region(_face, Rect2(rect.position + Vector2(8, -16), Vector2(81, 81)), Rect2(220, 40, 620, 620))
	hud._canvas.draw_string(Chart.serif(), rect.position + Vector2(104, 25), Texts.NAMES[who], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Portraits.color(who))
	hud._canvas.draw_string(hud.font, rect.position + Vector2(104, 50), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.95, 0.96, 1.0))


func draw(hud: Hud, size: Vector2) -> void:
	var greets: bool = app.save.data["stats"]["runs"] > 0
	for prop in game.props:
		var at := hud._screen_pos(prop.position + Vector3(0, 2.2, 0))
		var depart: bool = prop.data.get("id", "") == "depart"
		if depart:
			# 출발 장치는 화면 밖에 있어도 위쪽 끝에 이름이 보인다
			at.y = maxf(at.y, 136.0 if greets else 66.0)
		elif at.y < (124.0 if greets else 46.0) or at.y > size.y - 160.0:
			continue
		var on := game.focus_prop == prop
		hud._text(at, ("F  " if on else "") + ("▲ " if depart and not on else "") + prop.label, 20 if on or depart else 17, Color(1.0, 0.9, 0.4) if on else (Color(0.6, 1.0, 0.95) if depart else Color.WHITE))
	hud._text(Vector2(size.x * 0.5, 30), "탐사선", 23, Chart.TITLE, Chart.serif())
	if greets:
		_draw_greeting(hud, size)
	var parts: PackedStringArray = []
	for id: String in Save.CURRENCIES:
		parts.append("%s %d" % [Save.CURRENCIES[id], app.save.data["money"][id]])
	hud._text(Vector2(size.x * 0.5, size.y - 140), "   ".join(parts), 16, Chart.TITLE)

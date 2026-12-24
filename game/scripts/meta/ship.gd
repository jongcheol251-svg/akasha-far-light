class_name Ship
extends RoomHost
## 탐사선: 걸어 다니는 방. 자리마다 같은 이름의 화면(scripts/ui/meta/이름.gd)을 연다. 없으면 '준비 중'으로 보인다.

## 새 자리는 여기에 한 줄 더한다. who가 있으면 화면에 인물 이름을 넘긴다
const STATIONS := [
	{"id": "depart", "name": "출발 장치", "at": Vector3(0, 0, -7), "color": Color(0.3, 0.85, 0.8)},
	{"id": "recorder", "name": "항해 기록기", "at": Vector3(-8, 0, -5), "color": Color(0.5, 0.6, 1.0)},
	{"id": "keepsakes", "name": "물건 보관함", "at": Vector3(8, 0, -5), "color": Color(0.7, 0.6, 0.9)},
	{"id": "forms", "name": "장비 형태", "at": Vector3(9, 0, 0), "color": Color(0.9, 0.5, 0.4)},
	{"id": "contracts", "name": "위험 항로 계약", "at": Vector3(-9, 0, 0), "color": Color(0.9, 0.3, 0.35)},
	{"id": "works", "name": "탐사선 공사", "at": Vector3(-8, 0, 5), "color": Color(0.8, 0.7, 0.4)},
	{"id": "goals", "name": "목표 목록", "at": Vector3(8, 0, 5), "color": Color(0.6, 0.8, 0.5)},
	{"id": "talk", "who": "trader", "name": "흑령회 상인", "at": Vector3(4, 0, 3), "color": Color(0.35, 0.25, 0.5), "shape": "person"},
	{"id": "talk", "who": "boden", "name": "보든", "at": Vector3(-4.5, 0, -2.5), "color": Color(0.75, 0.6, 0.35), "shape": "person"},
	{"id": "talk", "who": "baekha", "name": "백하", "at": Vector3(4.5, 0, -2.5), "color": Color(0.25, 0.35, 0.65), "shape": "person"},
	{"id": "talk", "who": "sirius", "name": "시리우스", "at": Vector3(-4.5, 0, 3), "color": Color(0.85, 0.85, 0.9), "shape": "person"},
	{"id": "talk", "who": "rubelia", "name": "루벨리아", "at": Vector3(-2.2, 0, -0.5), "color": Color(0.8, 0.3, 0.3), "shape": "person"},
	{"id": "talk", "who": "louis", "name": "루이", "at": Vector3(2.2, 0, -0.5), "color": Color(0.5, 0.7, 0.9), "shape": "person"},
	# meet: 한 판에서 만난 뒤에 나타난다
	{"id": "talk", "who": "bryn", "name": "브린", "at": Vector3(-6.4, 0, 0.4), "color": Color(0.35, 0.15, 0.45), "shape": "person", "meet": true},
]

var app: App


func _init(owner_app: App) -> void:
	app = owner_app


func enter() -> void:
	game.lisha.hp = game.lisha.max_hp()
	game.load_room({"half": Vector2(12, 9), "color": Color(0.17, 0.2, 0.24), "start": Vector3(0, 0, 4)})
	for station: Dictionary in STATIONS:
		var who: String = station.get("who", "")
		if station.get("meet", false) and not app.save.data["seen"].has(who):
			continue
		game.add_prop(station["at"], {"label": station["name"] + (" (모험단)" if Companions.joined(app.save, who) else ""), "color": station["color"], "shape": station.get("shape", "box"),
			"data": station, "action": app.open_station.bind(station["id"], station)})


func draw(hud: Hud, size: Vector2) -> void:
	draw_props(hud)
	hud._text(Vector2(size.x * 0.5, 30), "탐사선", 22)
	if app.save.data["stats"]["runs"] > 0:
		hud._text(Vector2(size.x * 0.5, 58), "%s: %s" % [Texts.NAMES["lisha"], Texts.pick_for(app.save, "lisha")], 16, Color(0.9, 0.75, 0.75))
	var parts: PackedStringArray = []
	for id: String in Save.CURRENCIES:
		parts.append("%s %d" % [Save.CURRENCIES[id], app.save.data["money"][id]])
	hud._text(Vector2(size.x * 0.5, size.y - 140), "   ".join(parts), 16, Color(1.0, 0.85, 0.45))

class_name Home
extends RoomHost
## 싸우지 않고 걸어 다니는 곳의 공통: 모험가 동맹 본부의 항구(Harbor)와 탐사선 안(Ship).
## 자리마다 같은 이름의 화면(scripts/ui/meta/이름.gd)을 연다. 없으면 '준비 중'으로 보인다. 기획은 studio/design/lobby.md

## 모험단에 합류하기 전에는 항구(harbor)에, 합류한 뒤에는 탐사선(ship)에 있다. *_spot은 이름 아래에 보이는 장소
const PEOPLE := [
	{"who": "lisha", "name": "리샤", "color": Color(0.8, 0.1, 0.12), "ship": Vector3(-1.45, 0, -10.7), "ship_spot": "조타석 옆"},
	{"who": "boden", "name": "보든", "color": Color(0.75, 0.6, 0.35), "harbor": Vector3(10.6, 0, -5.6), "harbor_spot": "홍보 부서 방송 부스", "ship": Vector3(14.6, 0, 2.6), "ship_spot": "휴게실 방송 자리"},
	{"who": "baekha", "name": "백하", "color": Color(0.25, 0.35, 0.65), "harbor": Vector3(22.6, 0, 2.2), "harbor_spot": "선착장 화물 그늘", "ship": Vector3(-12.8, 0, 1.6), "ship_spot": "장비실 수련 자리"},
	{"who": "sirius", "name": "시리우스", "color": Color(0.85, 0.85, 0.9), "harbor": Vector3(-4.4, 0, -6.4), "harbor_spot": "시리우스 론 출장소", "ship": Vector3(3.2, 0, -8.6), "ship_spot": "함교 회계석"},
	{"who": "rubelia", "name": "루벨리아", "color": Color(0.8, 0.3, 0.3), "harbor": Vector3(-10.6, 0, -6.4), "harbor_spot": "정보 분석 부서 자료실", "ship": Vector3(11.6, 0, -2.5), "ship_spot": "휴게실 책장 앞"},
	{"who": "louis", "name": "루이", "color": Color(0.5, 0.7, 0.9), "harbor": Vector3(11.8, 0, 5.4), "harbor_spot": "연구 개발 부서 공방", "ship": Vector3(-7.8, 0, -1.0), "ship_spot": "장비 정비대"},
	{"who": "bryn", "name": "브린", "color": Color(0.35, 0.15, 0.45), "harbor": Vector3(-9.6, 0, 13.0), "harbor_spot": "덩굴 온실", "ship": Vector3(6.2, 0, 3.2), "ship_spot": "휴게실 화분 옆"},
	{"who": "robin", "name": "로빈", "color": Color(0.35, 0.5, 0.25), "harbor": Vector3(-26.4, 0, -2.6), "harbor_spot": "붉은 숲 어귀", "ship": Vector3(-6.6, 0, 3.0), "ship_spot": "장비실 작업대"},
	{"who": "florain", "name": "플로레인", "color": Color(0.9, 0.55, 0.2), "harbor": Vector3(3.2, 0, 13.0), "harbor_spot": "바닷가 노천 식당", "ship": Vector3(8.5, 0, 3.4), "ship_spot": "모험가 카페"},
	{"who": "cheshire", "name": "체셔", "color": Color(0.35, 0.45, 0.95), "harbor": Vector3(-16.8, 0, -4.6), "harbor_spot": "빈 화물 상자 위", "ship": Vector3(8.3, 0, 0.6), "ship_spot": "휴게실 카드 탁자"},
	{"who": "iskazena", "name": "이스카제나", "color": Color(0.95, 0.4, 0.55), "harbor": Vector3(-14.3, 0, 7.0), "harbor_spot": "꺼진 가로등 아래", "ship": Vector3(-10.6, 0, 3.6), "ship_spot": "장비실 등불 옆"},
]

var app: App
## 함께하는 친구들의 모습
var mates: Mates = null
var _here: Array = []
## 화면 아래쪽에 잠깐 뜨는 알림과 남은 시간
var _note: String = ""
var _note_left: float = 0.0


func _init(owner_app: App) -> void:
	app = owner_app


## 함께하는 동안에는 파티 모집소에서 고른 모험가
func hero_id() -> String:
	if app.link.together():
		return app.link.hero()
	var id: String = app.save.data["hero"]
	return id if id in MetaRules.heroes(app.save) else "lisha"


# --- 장소마다 다른 것 ---

func title() -> String:
	return ""


## 화면 가운데 위의 작은 글
func place() -> String:
	return ""


func shape() -> Dictionary:
	return {}


func stations() -> Array:
	return []


## 부딪히는 가구: [가운데 x, 가운데 z, 너비, 깊이]. 바닥에 뚫린 곳으로 넣어 몸이 지나가지 못하게 한다
static func holes_of(blocks: Array) -> Array:
	return blocks.map(func(b: Array) -> Array:
		return [Vector2(b[0] - b[2] * 0.5, b[1] - b[3] * 0.5), Vector2(b[0] + b[2] * 0.5, b[1] - b[3] * 0.5), Vector2(b[0] + b[2] * 0.5, b[1] + b[3] * 0.5), Vector2(b[0] - b[2] * 0.5, b[1] + b[3] * 0.5)])


## "harbor" 또는 "ship": PEOPLE에서 읽을 자리
func side() -> String:
	return ""


## 화면 밖에 있어도 방향을 알려 주는 자리
func goal() -> String:
	return ""


func color() -> Color:
	return Color(0.17, 0.2, 0.24)


# --- 공통 ---

func enter(at: Variant = null) -> void:
	game.hero.hp = game.hero.max_hp()
	var floor := RoomFloor.make(shape())
	game.load_room({"half": floor.half, "cut": 0.0, "floor": floor, "color": color(), "start": at if at != null else floor.start, "sea": side() == "harbor"})
	for station: Dictionary in stations():
		_put(station, station["at"], station["name"])
	mates = Mates.new(game, app.link, side())
	game.add_child(mates)
	_here = people()
	for person: Dictionary in _here:
		_seat(person)


## 지금 이곳에 있는 사람. 나와 친구가 조작하는 사람은 빠지고, 다른 사람을 조작할 때는 리샤가 탐사선에 있다
func people() -> Array:
	return PEOPLE.filter(func(person: Dictionary) -> bool:
		var who: String = person["who"]
		if who == hero_id() or app.link.party.members.any(func(member: Dictionary) -> bool: return member["hero"] == who):
			return false
		return side() == ("ship" if who == "lisha" or Companions.joined(app.save, who) else "harbor"))


func _seat(person: Dictionary) -> void:
	var who: String = person["who"]
	_put({"id": "talk", "who": who, "name": person["name"], "color": person["color"], "shape": "person", "spot": person[side() + "_spot"]}, person[side()],
		person["name"] + (" · 모험단" if Companions.joined(app.save, who) else ""))


func _put(station: Dictionary, at: Vector3, label: String) -> void:
	game.add_prop(at, {"label": label, "color": station["color"], "shape": station.get("shape", "box"), "reach": station.get("reach", 2.2),
		"data": station, "action": app.open_station.bind(station["id"], station)})


## 이야기를 나눈 사람이 방금 합류했으면 항구에서 탐사선으로 자리를 옮긴다
func tick(delta: float) -> void:
	_note_left -= delta
	if game.tick_count % 20 != 0:
		return
	# 파티 모집소에서 모험가를 바꿨거나 방에서 나왔다
	if game.hero.id != hero_id():
		app.change_hero.call_deferred(game.hero.position)
		return
	var now := people()
	for person: Dictionary in _here:
		if not person in now:
			for prop: Prop in game.props.duplicate():
				if prop.data.get("who", "") == person["who"]:
					game.props.erase(prop)
					if game.focus_prop == prop:
						game.focus_prop = null
					prop.queue_free()
			if Companions.joined(app.save, person["who"]) and side() == "harbor":
				_note = Words.josa("%s이(가) 탐사선으로 자리를 옮겼습니다." % person["name"])
				_note_left = 4.0
	for person: Dictionary in now:
		if not person in _here:
			_seat(person)
	_here = now


func draw(hud: Hud, size: Vector2) -> void:
	var top := top_margin()
	for prop in game.props:
		var at := hud._screen_pos(prop.position + Vector3(0, 2.2, 0))
		var on := game.focus_prop == prop
		var main: bool = prop.data.get("id", "") == goal()
		if main and not game.camera_rig.is_on_screen(prop.position):
			hud.edge_arrow(prop.position, size, Color(0.6, 1.0, 0.95), 10.0)
			at = Vector2(clampf(at.x, 150.0, size.x - 150.0), clampf(at.y, top + 20.0, size.y - 210.0))
		elif main:
			at.y = maxf(at.y, top + 20.0)
		elif at.y < top or at.y > size.y - 160.0:
			continue
		hud._text(at, ("F  " if on else "") + ("▲ " if main and not on else "") + prop.label, 20 if on or main else 17, Color(1.0, 0.9, 0.4) if on else (Color(0.6, 1.0, 0.95) if main else Color.WHITE))
		var spot: String = prop.data.get("spot", "")
		if spot != "" and Shapes.flat_distance(prop.position, game.hero.position) < 6.0:
			hud._text(at + Vector2(0, 19), spot, 14, Color(0.8, 0.86, 0.98))
	mates.draw(hud, size, top)
	hud._text(Vector2(size.x * 0.5, 30), title(), 23, Chart.TITLE, Chart.serif())
	if place() != "":
		hud._text(Vector2(size.x * 0.5, 52), place(), 15, Chart.SOFT)
	if _note_left > 0.0:
		hud._text(Vector2(size.x * 0.5, size.y - 172), _note, 18, Color(1.0, 0.9, 0.55))
	var parts: PackedStringArray = []
	for id: String in Save.CURRENCIES:
		parts.append("%s %d" % [Save.CURRENCIES[id], app.save.data["money"][id]])
	hud._text(Vector2(size.x * 0.5, size.y - 140), "   ".join(parts), 16, Chart.TITLE)


## 이름표가 가리지 않을 화면 위쪽의 높이
func top_margin() -> float:
	return 66.0

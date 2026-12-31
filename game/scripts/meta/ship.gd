class_name Ship
extends Home
## 탐사선의 안: 앞에서부터 함교, 장비실(왼쪽)과 휴게실(오른쪽), 기관실. 강화한 것이 방 안에 실제로 쌓인다(look/ship_set.gd)

## 새 자리는 여기에 한 줄 더한다
const STATIONS := [
	{"id": "depart", "name": "출발 장치", "at": Vector3(0, 0, -13.7), "reach": 2.6, "color": Color(0.3, 0.85, 0.8), "spot": "함교"},
	{"id": "rush", "name": "보스 러시 도전", "at": Vector3(-6.2, 0, -8.2), "color": Color(1.0, 0.42, 0.38), "spot": "함교"},
	{"id": "recorder", "name": "항해 기록기", "at": Vector3(-5.6, 0, -10.2), "color": Color(0.5, 0.6, 1.0), "spot": "함교"},
	{"id": "contracts", "name": "위험 항로 계약", "at": Vector3(5.8, 0, -10.6), "color": Color(0.9, 0.3, 0.35), "spot": "함교"},
	{"id": "bonuses", "name": "탐사단 현황판", "at": Vector3(3.7, 0, -13.5), "color": Color(0.45, 0.85, 1.0), "spot": "함교"},
	{"id": "cafe", "name": "모험가 카페", "at": Vector3(11.1, 0, 3.3), "color": Color(0.95, 0.7, 0.45), "spot": "휴게실"},
	{"id": "forms", "name": "장비 형태", "at": Vector3(-9.6, 0, -3.2), "color": Color(0.9, 0.5, 0.4), "spot": "장비실"},
	{"id": "bench", "name": "장비 정비대", "at": Vector3(-7.8, 0, 1.4), "color": Color(0.4, 0.85, 1.0), "spot": "장비실"},
	{"id": "jukebox", "name": "주크박스", "at": Vector3(10.0, 0, -3.3), "color": Color(1.0, 0.45, 0.65), "spot": "휴게실"},
	{"id": "keepsakes", "name": "소지품 보관함", "at": Vector3(7.2, 0, -3.3), "color": Color(0.7, 0.6, 0.9), "spot": "휴게실"},
	{"id": "album", "name": "탐사 기록", "at": Vector3(13.0, 0, -3.3), "color": Color(0.55, 0.75, 0.95), "spot": "휴게실"},
	{"id": "goals", "name": "목표 목록", "at": Vector3(15.6, 0, -0.6), "color": Color(0.6, 0.8, 0.5), "spot": "휴게실"},
	{"id": "works", "name": "탐사선 공사", "at": Vector3(-3.6, 0, 10.4), "color": Color(0.8, 0.7, 0.4), "spot": "기관실"},
	{"id": "leave", "name": "항구로 내리기", "at": Vector3(0, 0, 13.9), "color": Color(0.95, 0.75, 0.4), "spot": "출입구"},
]
const FROM_HARBOR := Vector3(0, 0, 11.4)
## 장치와 가구. 기관실의 벽 쪽 여섯 줄에는 공사한 것이 놓인다(WORK_SPOTS)
const BLOCKS := [[-7.5, -8.3, 0.9, 2.0], [-2.9, -11.55, 1.3, 2.1], [2.9, -11.55, 1.3, 2.1], [0, -14.5, 3.4, 1.2], [3.8, -14.5, 1.3, 0.6], [-5.6, -10.9, 1.8, 1.4], [5.8, -11.2, 2.2, 0.9], [-9.8, -4.4, 8.6, 0.9], [-7.0, 4.3, 3.2, 0.9], [-13.9, -1.0, 0.9, 0.9], [-7.8, 0.2, 2.6, 1.0], [10.0, -4.4, 1.2, 0.9], [7.2, -4.4, 4.2, 0.9], [13.2, -4.4, 5.0, 0.9],
	[16.4, 0.0, 0.8, 5.0], [10.4, 0.4, 2.8, 1.4], [6.2, 4.4, 2.2, 0.8], [9.7, 4.4, 3.6, 0.8], [14.4, 4.4, 3.4, 0.8], [0, 9.6, 2.4, 2.4],
	[-6.0, 7.1, 5.6, 0.9], [6.0, 7.1, 5.6, 0.9], [-10.35, 10.9, 0.9, 4.0], [10.35, 10.9, 0.9, 4.0], [-6.2, 14.3, 5.0, 0.9], [6.2, 14.3, 5.0, 0.9], [0, 14.3, 1.4, 0.9]]

## 그리는 동안 그림을 붙들어 둔다. 놓으면 흰 네모로 나온다
var _face: Texture2D = null
var _face_mood := ""


func title() -> String:
	return "탐사선"


func side() -> String:
	return "ship"


func goal() -> String:
	return "depart"


func stations() -> Array:
	return STATIONS


func shape() -> Dictionary:
	return {"outer": [Vector2(-4, -16), Vector2(4, -16), Vector2(8, -12), Vector2(8, -7), Vector2(3, -7), Vector2(3, -2.5), Vector2(4.5, -2.5), Vector2(4.5, -5), Vector2(17, -5), Vector2(17, 5),
			Vector2(4.5, 5), Vector2(4.5, 1.5), Vector2(3, 1.5), Vector2(3, 6.5), Vector2(9, 6.5), Vector2(11, 8.5), Vector2(11, 13), Vector2(9, 15), Vector2(-9, 15), Vector2(-11, 13), Vector2(-11, 8.5),
			Vector2(-9, 6.5), Vector2(-3, 6.5), Vector2(-3, 1.5), Vector2(-4.5, 1.5), Vector2(-4.5, 5), Vector2(-15, 5), Vector2(-15, -5), Vector2(-4.5, -5), Vector2(-4.5, -2.5), Vector2(-3, -2.5),
			Vector2(-3, -7), Vector2(-8, -7), Vector2(-8, -12)],
		"holes": holes_of(BLOCKS), "doors": [Vector2(0, -7)], "center": Vector2(0, 0), "start": Vector2(0, 2)}


## 공사 하나가 놓이는 자리. Works.ALL의 순서대로 스물한 곳. 다른 방에 서는 것(Works.AWAY)은 빠진다
static func work_spot(index: int) -> Vector3:
	if index < 8:
		return Vector3([-8.2, -6.8, -5.4, -4.0, 4.0, 5.4, 6.8, 8.2][index], 0, 7.1)
	if index < 14:
		return Vector3(-10.35 if index < 11 else 10.35, 0, [9.5, 10.9, 12.3][(index - 8) % 3])
	return Vector3([-8.0, -6.2, -4.4, 4.4, 6.2, 8.0, 0.0][index - 14], 0, 14.3)


func _greets() -> bool:
	return app.save.data["stats"]["runs"] > 0


func top_margin() -> float:
	return 124.0 if _greets() else 46.0


func draw(hud: Hud, size: Vector2) -> void:
	super(hud, size)
	if _greets():
		_draw_greeting(hud, size)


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

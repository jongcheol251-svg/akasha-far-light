class_name KeepsakeIcon
extends Control
## 소지품의 그림: 준 사람의 색을 띤 원판 위에 물건을 얹는다.
## 물건의 그림은 assets/icons/keepsakes/<이름>.png에 두면 저절로 쓴다. 아직 없으면 하는 일을 나타내는 표시가 대신 나온다

const FOLDER := "res://assets/icons/keepsakes/%s.png"
## 준 사람 → 원판. 상인은 유물이 없어 먼 빛의 원판을 빌린다
const TRADER := "far"

var id: String
## 아직 받지 못한 소지품은 그림자로만 보인다
var unseen: bool = false
var _disc: String
var _art: String


static func make(key: String, side: float = 52.0, hidden: bool = false) -> KeepsakeIcon:
	var out := KeepsakeIcon.new()
	out.id = key
	out.unseen = hidden
	out._disc = "res://assets/icons/disc/%s.png" % line_of(key)
	out._art = art_of(key)
	out.custom_minimum_size = Vector2.ONE * side
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


static func line_of(key: String) -> String:
	var giver: String = Keepsakes.ALL[key]["giver"]
	for line: String in Relics.LINES:
		if Relics.LINES[line].get("who", "") == giver:
			return line
	return TRADER


static func drawn(key: String) -> bool:
	return ResourceLoader.exists(FOLDER % key)


static func art_of(key: String) -> String:
	if drawn(key):
		return FOLDER % key
	var data: Dictionary = Keepsakes.ALL[key]
	if data.has("line"):
		return "res://assets/icons/glyph/line_%s.png" % data["line"]
	return "res://assets/icons/glyph/mark_%s.png" % ("coin" if data.has("equip_credits") else Offers.mark(data.merged({"line": ""})))


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, Vector2.ONE * minf(size.x, size.y))
	area.position = (size - area.size) * 0.5
	draw_texture_rect(Chart.art_of(_disc), area, false, Color(0.3, 0.32, 0.45) if unseen else Color.WHITE)
	draw_texture_rect(Chart.art_of(_art), area, false, Color(0.05, 0.06, 0.13) if unseen else Color.WHITE)

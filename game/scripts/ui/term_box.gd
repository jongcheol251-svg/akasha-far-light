class_name TermBox
extends PanelContainer
## SHIFT를 누르고 있는 동안 뜨는 상세보기: 지금 보는 설명에 나온 버프와 디버프가 무슨 효과인지 풀어 준다

const HINT := "SHIFT: 효과 자세히"
const WIDE := 430.0

var _shown: String = ""


static func held() -> bool:
	return Input.is_action_pressed(&"terms")


## 용어마다 한 줄씩 쌓는다
static func fill(box: Container, notes: PackedStringArray, wide: float) -> void:
	for note in notes:
		box.add_child(Chart.rich(Keys.say(note), 14, Chart.SOFT, wide))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 30
	add_theme_stylebox_override("panel", ChartBox.plate(Chart.GOLD, 16))


## text에 나온 용어를 풀어 near의 위에 띄운다. 위가 좁으면 옆으로 비킨다
func look(text: String, near: Rect2, crit: String) -> void:
	var notes := Words.notes(text, crit)
	visible = not notes.is_empty()
	if not visible:
		return
	var key := "\n".join(notes)
	if key != _shown:
		_shown = key
		for child in get_children():
			remove_child(child)
			child.queue_free()
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		add_child(box)
		fill(box, notes, WIDE)
	reset_size()
	var area := get_viewport_rect().size
	var at := Vector2(near.get_center().x - size.x * 0.5, near.position.y - size.y - 8.0)
	if at.y < 8.0:
		at = Vector2(near.position.x - size.x - 12.0, near.position.y)
		if at.x < 8.0:
			at.x = near.end.x + 12.0
	position = at.clamp(Vector2(8, 8), (area - size - Vector2(8, 8)).max(Vector2(8, 8)))

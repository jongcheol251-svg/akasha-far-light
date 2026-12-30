class_name HazardCry
extends Control
## 큰 함정이 시작될 때 화면 위쪽에 잠깐 뜨는 외침("파난군의 폭격!"). 게임을 멈추지 않고 클릭도 막지 않는다

const TOTAL := 1.9

var text: String = ""
var tone: Color = Color.WHITE
var clock: float = 0.0


static func shout(owner_game: Game, words: String, color: Color) -> void:
	if not Look.can_draw() or owner_game.hud == null:
		return
	var old := owner_game.hud.get_node_or_null("HazardCry")
	if old != null:
		owner_game.hud.remove_child(old)
		old.queue_free()
	var out := HazardCry.new()
	out.name = "HazardCry"
	out.text = words
	out.tone = color
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner_game.hud.add_child(out)


func _process(delta: float) -> void:
	clock += delta
	if clock >= TOTAL:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var font := Chart.strong()
	var grow := 1.0 + 0.7 * pow(clampf(1.0 - clock / 0.18, 0.0, 1.0), 2.0)
	var fade := clampf(clock / 0.1, 0.0, 1.0) * clampf((TOTAL - clock) / 0.4, 0.0, 1.0)
	# 글자는 한 크기로만 그리고 늘여서 키운다. 크기를 매번 바꾸면 그때마다 글꼴을 새로 만드느라 멈칫한다
	const LETTER := 46
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER).x
	var jolt := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 5.0 * Feedback.shake_scale * clampf(1.0 - clock / 0.5, 0.0, 1.0)
	draw_set_transform(Vector2(size.x * 0.5, size.y * 0.25) + jolt, 0.0, Vector2.ONE * grow)
	var at := Vector2(-wide * 0.5, 0.0)
	# 뒤에 어두운 띠를 깔아 밝은 바닥에서도 읽힌다
	var band := Rect2(at.x - 70, at.y - LETTER * 0.98, wide + 140, LETTER * 1.36)
	draw_rect(band, Color(0.03, 0.02, 0.06, 0.62 * fade))
	for y: float in [band.position.y, band.end.y]:
		draw_line(Vector2(band.position.x, y), Vector2(band.end.x, y), Color(tone, 0.9 * fade), 2.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER, 10, Color(0.05, 0.02, 0.05, fade))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER, Color(tone.lightened(0.45), fade))

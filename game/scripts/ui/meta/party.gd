extends Screen
## 파티 모집소: 함께 떠날 일행의 네 자리. 함께하기 기능은 아직 준비 중이라 지금은 내 자리만 찬다

const CARD := Vector2(230, 300)

var party := Party.new()


func build() -> void:
	var hero: String = app.game.host.hero_id() if app.game != null and app.game.host != null else "lisha"
	if party.members.is_empty():
		party.join(1, "나", hero)
	add_title("파티 모집소")
	add_label("탐사는 %d명에서 %d명까지 함께 떠날 수 있도록 준비하고 있습니다." % [Party.LEAST, Party.MOST], 18, Chart.SOFT)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for i in Party.MOST:
		row.add_child(_slot(i))
	add_label("함께하기 기능은 아직 열리지 않았습니다. 지금은 탐사선에 올라 혼자 떠날 수 있습니다.", 16, Color(1.0, 0.8, 0.5))
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 16)
	box.add_child(line)
	add_button("모집 글 올리기 (준비 중)", func() -> void: pass, line).disabled = true
	add_button("닫기", close, line)


func _slot(index: int) -> Control:
	var member: Dictionary = party.members[index] if index < party.members.size() else {}
	var tone := Portraits.color(member["hero"]) if not member.is_empty() else Color(0.4, 0.46, 0.66)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = CARD
	var style := ChartBox.plate(tone, 10, not member.is_empty())
	style.top = tone.darkened(0.6 if not member.is_empty() else 0.8)
	frame.add_theme_stylebox_override("panel", style)
	var inner := VBoxContainer.new()
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_child(inner)
	if member.is_empty():
		add_label("빈자리", 20, Color(0.62, 0.68, 0.84), inner)
		add_label("모험가를 기다립니다", 14, Color(0.5, 0.55, 0.7), inner)
		return frame
	var face := TextureRect.new()
	face.texture = Portraits.face(member["hero"])
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(200, 200)
	inner.add_child(face)
	var title := add_label(Heroes.ALL[member["hero"]]["name"], 22, tone.lightened(0.3), inner)
	title.add_theme_font_override("font", Chart.serif())
	add_label("%s · 방장" % member["name"], 15, Chart.SOFT, inner)
	return frame

class_name DepartScreen
extends Screen
## 출발 장치: 함께 떠날 모험가를 고른다. 왼쪽에 큰 얼굴, 오른쪽에 기술과 장비 형태, 아래에 모험가 모두의 얼굴이 한 줄로 선다.
## 얼굴 칸의 너비는 사람 수에 맞춰 줄어들므로 모험가가 더 늘어도 그대로 쓴다. 아직 합류하지 않은 사람은 어둡게, 조건과 함께 보인다

const TILE := Vector2(100, 118)
const EDGE := 44.0
const ART := 560.0
## 설명이 시작하는 높이와, 얼굴 줄의 선에서 형태 줄까지의 거리. 설명은 그 사이에 들어가도록 글자와 사이를 줄인다
const TOP := 56.0
const FOOT := 40.0
const FITS: Array[Array] = [[14, 8], [14, 4], [13, 6], [13, 3], [12, 3], [11, 2]]
## 다루기의 점 수
const LEVELS := {"쉬움": 1, "보통": 2, "어려움": 3}

var chosen: String = ""
var tiles: Dictionary = {}
var _open: Array[String] = []
var _art: TextureRect
var _name_box: VBoxContainer
var _info: VBoxContainer
var _foot: HBoxContainer
## 크기를 맞출 설명 글
var _words: Array[Label] = []
var _start_button: Button
var _swap_button: Button
var _clock: float = 0.0
var _slide: float = 0.0


func build() -> void:
	if chosen == "":
		chosen = app.save.data["hero"]
	_panel.get_parent().visible = false
	# 바탕은 _draw가 칠한다. 가리개가 위에 있으면 고리와 띠가 어두워진다
	_shade.color.a = 0.0
	_open = MetaRules.heroes(app.save)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.material = ShaderMaterial.new()
	(_art.material as ShaderMaterial).shader = load("res://scripts/ui/face_fade.gdshader")
	add_child(_art)
	_name_box = _column(self, Control.PRESET_TOP_LEFT, Rect2(EDGE + 6.0, 330, 520, 176), 0)
	_name_box.alignment = BoxContainer.ALIGNMENT_END
	_info = _column(self, Control.PRESET_TOP_LEFT, Rect2(612, TOP, 0, 0), 8)
	_info.anchor_right = 1.0
	_info.offset_right = -EDGE
	# 형태를 고르는 줄은 설명의 길이와 상관없이 언제나 얼굴 줄 바로 위에 있다
	_foot = HBoxContainer.new()
	_foot.add_theme_constant_override("separation", 8)
	_foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_foot.offset_left = 612
	_foot.offset_right = -EDGE
	_foot.offset_top = -206 - FOOT
	_foot.offset_bottom = -206 - 8
	add_child(_foot)
	resized.connect(_fit)
	var head := _column(self, Control.PRESET_TOP_LEFT, Rect2(EDGE, 18, 400, 34), 0)
	add_label(question(), 26, Chart.TITLE, head).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var vow := app.helper_pinned()
	if vow != "":
		var label := add_label("고정한 조력자  %s" % Texts.NAMES[vow], 16, Portraits.color(vow).lightened(0.45), head)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.add_theme_color_override("font_outline_color", Color(0.015, 0.02, 0.07, 0.9))
		label.add_theme_constant_override("outline_size", 8)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = 20
	row.offset_right = -20
	row.offset_top = -72 - TILE.y
	row.offset_bottom = -72
	add_child(row)
	for id: String in Heroes.ALL:
		tiles[id] = Tile.new(self, id, id in _open)
		row.add_child(tiles[id])
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_top = -58
	line.offset_bottom = -14
	add_child(line)
	_start_button = add_button("", _start, line)
	_swap_button = add_button("탐사선에서 이 모험가로 바꾸기", _swap, line)
	add_button("파티 모집", _party, line)
	add_button("닫기", close, line)
	buttons.append_array(tiles.values())
	_show()


func question() -> String:
	return "누구와 떠날까요?"


func _column(parent: Control, preset: Control.LayoutPreset, area: Rect2, gap: int) -> VBoxContainer:
	var out := VBoxContainer.new()
	out.set_anchors_preset(preset)
	out.position = area.position
	out.custom_minimum_size = area.size
	out.add_theme_constant_override("separation", gap)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(out)
	return out


## 다른 모험가를 가리킨다. 얼굴 칸은 그대로 두고 그림과 설명만 바꾼다
func pick(id: String) -> void:
	if id == chosen:
		return
	chosen = id
	if app.game != null:
		app.game.sfx.play("tick_" + id)
	_show()


func _show() -> void:
	_words.clear()
	for column: BoxContainer in [_name_box, _info, _foot]:
		for child in column.get_children():
			column.remove_child(child)
			child.queue_free()
	for button in buttons.duplicate():
		if button.has_meta("form"):
			buttons.erase(button)
	for id: String in tiles:
		tiles[id].queue_redraw()
	var here := chosen in _open
	_slide = 1.0
	_art.texture = Portraits.face(chosen, Portraits.OWN.get(chosen, "neutral") if here else "neutral")
	_art.self_modulate = Color.WHITE if here else Color(0.3, 0.32, 0.46)
	_names(here)
	_skills(here)
	_fit()
	_start_button.text = Words.josa("%s(으)로 출발하기" % Heroes.ALL[chosen]["name"])
	_start_button.disabled = not here
	_swap_button.disabled = not here or chosen == app.save.data["hero"]


## 보스 러시의 화면인가. 테두리의 기록이 다르다
func rush() -> bool:
	return false


func frame_best(id: String) -> int:
	return MetaRules.rush_best(app.save, id) if rush() else MetaRules.hero_best(app.save, id)


func _names(here: bool) -> void:
	var data: Dictionary = Heroes.ALL[chosen]
	var tone := Portraits.color(chosen)
	var title := add_label(data["title"], 18, tone.lightened(0.45), _name_box)
	var big := add_label(data["name"], 50, Color.WHITE, _name_box)
	var note := add_label(Words.whole(data["line"]), 16, Chart.SOFT, _name_box)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 500.0
	var labels: Array[Label] = [title, big, note]
	var best := frame_best(chosen)
	if here:
		var more := HeatFrame.next_words(best, rush())
		var rank := add_label((HeatFrame.words(best, rush()) if best >= 0 else ("보스 러시 미완주" if rush() else "빛의 근원 미도달")) + ("   (%s)" % more if more != "" else ""), 16, HeatFrame.color(best, rush()).lightened(0.15) if best >= 0 else Chart.DIM, _name_box)
		labels.append(rank)
	for label in labels:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.add_theme_color_override("font_outline_color", Color(0.015, 0.02, 0.07, 0.9))
		label.add_theme_constant_override("outline_size", 10)
	if not here:
		var need: Dictionary = Companions.REQUESTS[chosen]
		note.text = "아직 모험단에 합류하지 않았습니다.\n%s %d / %d" % [need["what"], mini(Companions.counted(app.save, chosen), need["need"]), need["need"]]
		note.add_theme_color_override("font_color", Color(1.0, 0.75, 0.45))


func _skills(here: bool) -> void:
	var data: Dictionary = Heroes.ALL[chosen]
	var tone := Portraits.color(chosen)
	for skill: Array in data["skills"]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		_info.add_child(line)
		var art := TextureRect.new()
		art.texture = load("res://assets/icons/%s_%s.png" % [chosen, skill[0]])
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.custom_minimum_size = Vector2(58, 58)
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(art)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_theme_constant_override("separation", 1)
		line.add_child(texts)
		add_label("%s   %s" % [skill[1], skill[2]], 18, Chart.TITLE, texts).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_text(skill[3], 14, Chart.SOFT, texts)
	if data.has("timing"):
		_text(data["timing"], 14, Color(0.72, 0.9, 1.0), _info)
	var dots := int(LEVELS.get(data["level"], 2))
	add_label("다루기 %s %s" % ["◆".repeat(dots) + "◇".repeat(3 - dots), data["level"]], 15, tone.lightened(0.35), _foot)
	if not here:
		return
	add_label("   장비 형태", 15, Chart.DIM, _foot)
	for form: String in data["forms"]:
		_foot.add_child(_form(form, tone))


func _text(text: String, size_value: int, color: Color, parent: Container) -> void:
	var label := add_label(Words.whole(text), size_value, color, parent)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 200.0
	_words.append(label)


## 설명이 형태 줄에 닿지 않는 가장 큰 글자를 고른다
func _fit() -> void:
	if _words.is_empty():
		return
	var room := maxf(size.y, 720.0) - 206.0 - FOOT - TOP - 6.0
	for pair: Array in FITS:
		_info.add_theme_constant_override("separation", pair[1])
		for label in _words:
			label.add_theme_font_size_override("font_size", pair[0])
		if _tall(pair[0], pair[1]) <= room:
			return


func _tall(letters: int, gap: int) -> float:
	var out := 0.0
	var wide := maxf(size.x, 1280.0) - 612.0 - EDGE
	for label in _words:
		var skill := label.get_parent() != _info
		var font := label.get_theme_font("font")
		var high := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, wide - (72.0 if skill else 0.0), letters, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
		var lines := roundf(high / font.get_height(letters))
		high += (lines - 1.0) * label.get_theme_constant("line_spacing")
		if skill:
			var title := label.get_parent().get_child(0) as Label
			high = maxf(58.0, high + 1.0 + title.get_minimum_size().y)
		out += high + gap
	return out - gap


## 열어 둔 형태는 여기서 바로 갈아 낀다
func _form(id: String, tone: Color) -> Button:
	var owned: bool = MetaRules.form_level(app.save, id) > 0 or id == Heroes.ALL[chosen]["forms"][0]
	var on: bool = MetaRules.form_of(app.save, chosen) == id
	var button := Button.new()
	button.text = Heroes.FORMS[id]["name"]
	button.disabled = not owned
	button.set_meta("form", id)
	button.add_theme_font_size_override("font_size", 14)
	button.tooltip_text = "장비 형태 자리에서 열 수 있습니다." if not owned else Mods.describe(Heroes.FORMS[id], {"level": maxi(MetaRules.form_level(app.save, id), 1)})
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := ChartBox.plate(tone if on or state in ["hover", "focus"] else Color(tone, 0.3), 5, false)
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.top = tone.darkened(0.45 if on else 0.8)
		if state == "focus":
			style.top.a = 0.0
			style.bottom.a = 0.0
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(func() -> void:
		MetaRules.open_first(app.save, chosen)
		MetaRules.equip_form(app.save, id)
		app.save.write()
		_show()
		for other in buttons:
			if other.has_meta("form") and other.get_meta("form") == id:
				other.grab_focus())
	buttons.append(button)
	return button


func _process(delta: float) -> void:
	super._process(delta)
	_clock += delta
	_slide = move_toward(_slide, 0.0, delta * 5.0)
	var ease_out := _slide * _slide
	# 넓은 화면에서는 그림이 설명 쪽으로 조금 들어온다
	_art.position = Vector2(EDGE - 30.0 - ease_out * 60.0, 14.0)
	_art.size = Vector2(ART, ART)
	_art.modulate.a = 1.0 - ease_out
	queue_redraw()
	# 움직이는 테두리가 있는 칸만 다시 그린다
	for id: String in tiles:
		if HeatFrame.step(frame_best(id), rush()) >= 4:
			tiles[id].queue_redraw()


func _draw() -> void:
	var tone := Portraits.color(chosen)
	var center := Vector2(EDGE - 30.0 + ART * 0.5, 14.0 + ART * 0.46)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.02, 0.07, 0.88))
	# 인물의 색이 번지는 바탕과 비스듬한 띠
	for i in 7:
		draw_circle(center, 330.0 - i * 34.0, Color(tone, 0.03))
	var wide := 74.0
	for i in 3:
		var x := 70.0 + i * 190.0 + _slide * 40.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + 150, 0), Vector2(x + 150 + wide, 0), Vector2(x + wide - 110, size.y), Vector2(x - 110, size.y)]), Color(tone, 0.05))
	for i in 72:
		var way := Vector2.from_angle(_clock * 0.08 + TAU * i / 72.0)
		draw_circle(center + way * 258.0, 2.1 if i % 6 == 0 else 1.2, Color(Chart.GOLD, 0.85 if i % 6 == 0 else 0.45))
	draw_arc(center, 246.0, 0.0, TAU, 96, Color(tone, 0.55), 1.5, true)
	for i in 5:
		Chart.star(self, center + Vector2.from_angle(-_clock * 0.12 + TAU * i / 5.0) * 246.0, 6.0 if i % 2 == 0 else 9.0)
	draw_line(Vector2(592, 70), Vector2(592, size.y - 220), Color(tone, 0.35), 1.0)
	draw_line(Vector2(0, size.y - 206), Vector2(size.x, size.y - 206), Color(Chart.GOLD, 0.35), 1.0)
	draw_rect(Rect2(0, size.y - 205, size.x, 205), Color(0.02, 0.03, 0.09, 0.72))


func _party() -> void:
	if chosen in _open:
		MetaRules.pick_hero(app.save, chosen)
		app.save.write()
	app.save.rushing = false
	app.open_station("party")


func _start() -> void:
	MetaRules.pick_hero(app.save, chosen)
	app.save.write()
	app.save.rushing = false
	app.depart()


func _swap() -> void:
	MetaRules.pick_hero(app.save, chosen)
	app.save.write()
	app.go_ship()


## 아래 줄의 얼굴 하나. 가리키면 바로 큰 그림이 바뀐다
class Tile extends Button:
	var id: String
	var open: bool
	var _home: DepartScreen
	var _art: Texture2D

	func _init(home: DepartScreen, hero: String, can: bool) -> void:
		_home = home
		id = hero
		open = can
		_art = Portraits.face(hero)
		custom_minimum_size = Vector2(60, TILE.y)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_stretch_ratio = 1.0
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tooltip_text = Heroes.ALL[hero]["name"]
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		focus_entered.connect(func() -> void: _home.pick(id))
		pressed.connect(func() -> void:
			_home.pick(id)
			if open:
				_home._start_button.grab_focus())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var on: bool = _home.chosen == id
		var tone := Portraits.color(id)
		var rise := -10.0 if on else (-4.0 if is_hovered() else 0.0)
		var slant := 12.0
		var wide := minf(size.x, 112.0)
		var left := (size.x - wide) * 0.5
		var shape := PackedVector2Array([Vector2(left + slant, rise), Vector2(left + wide, rise), Vector2(left + wide - slant, size.y + rise), Vector2(left, size.y + rise)])
		draw_colored_polygon(shape, tone.darkened(0.5 if on else 0.78))
		# 얼굴은 칸의 모양대로 비스듬히 잘린다
		if _art != null:
			var side := size.y / 0.74
			var uv := PackedVector2Array()
			for point in shape:
				uv.append(Vector2(Portraits.middle(id) + (point.x - size.x * 0.5) / side, 0.06 + (point.y - rise) / side))
			var shade := (Color.WHITE if on else Color(0.72, 0.72, 0.82)) if open else Color(0.2, 0.21, 0.32)
			draw_polygon(shape, PackedColorArray([shade]), uv, _art)
		var low := size.y + rise
		draw_polygon(PackedVector2Array([Vector2(left + slant * 0.36, low - 42), Vector2(left + wide - slant * 0.64, low - 42), Vector2(left + wide - slant, low), Vector2(left, low)]),
			PackedColorArray([Color(0.02, 0.03, 0.09, 0.0), Color(0.02, 0.03, 0.09, 0.0), Color(0.02, 0.03, 0.09, 0.95), Color(0.02, 0.03, 0.09, 0.95)]))
		if open:
			HeatFrame.draw(self, shape, _home.frame_best(id), _home._clock, on, _home.rush())
		var edge := shape.duplicate()
		edge.append(shape[0])
		if not open or _home.frame_best(id) < 0:
			draw_polyline(edge, tone.lightened(0.3) if on else Color(tone, 0.45 if open else 0.2), 2.5 if on else 1.0, true)
		var font := Chart.strong()
		var text: String = Heroes.ALL[id]["name"]
		var span := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(font, Vector2((size.x - slant - span.x) * 0.5, low - 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE if open else Chart.DIM)
		if on and HeatFrame.step(_home.frame_best(id), _home.rush()) < 7:
			Chart.star(self, Vector2(size.x * 0.5 + slant * 0.5, rise - 2), 9.0)
		if not open:
			# 자물쇠
			var at := Vector2(size.x * 0.5, size.y * 0.42)
			draw_arc(at + Vector2(0, -6), 7.0, PI, TAU, 16, Chart.SOFT, 2.5, true)
			draw_rect(Rect2(at + Vector2(-10, -6), Vector2(20, 15)), Chart.SOFT)

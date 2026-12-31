class_name JukeboxScreen
extends MetaScreen
## 주크박스: 탐사하며 들은 곡을 다시 듣고, 탐사선에 흐를 곡을 정한다. 듣는 동안만 그 곡이 흐르고, 닫으면 정해 둔 곡으로 돌아간다(Music.trial)

var title: String = ""
var part: int = 0
var deck: Deck


func title_text() -> String:
	return "주크박스"


func build() -> void:
	if title == "":
		var now := Songs.lobby(save)
		title = now[0]
		part = now[1]
	add_title(title_text())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	box.add_child(body)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = Deck.WIDE
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	if deck == null:
		deck = Deck.new()
	else:
		deck.get_parent().remove_child(deck)
	deck.screen = self
	left.add_child(deck)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 6)
	line.custom_minimum_size.y = 40
	left.add_child(line)
	var names := Songs.parts(title)
	for i in names.size():
		var button := add_button(("◆ " if i == part else "") + (names[i] as String).trim_suffix("단계"), _turn.bind(i), line)
		button.add_theme_font_size_override("font_size", 15)
		button.custom_minimum_size = Vector2(0, 0)
	var here := Songs.lobby(save) == [title, part]
	var fix := add_button("탐사선에 흐르는 곡입니다" if here else "탐사선에 이 곡을 틀어 두기", _settle, left)
	fix.disabled = here
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	var found := Songs.ALL.keys().filter(func(id: String) -> bool: return Songs.known(save, id)).size()
	add_label("찾은 곡 %d / %d   탐사하며 처음 들은 곡이 여기에 꽂힙니다." % [found, Songs.ALL.size()], 16, DIM, right)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(680, 424)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	right.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	fill()
	add_button("닫기", close)


func fill() -> void:
	var region := -2
	for id: String in Songs.ALL:
		var data: Dictionary = Songs.ALL[id]
		var known := Songs.known(save, id)
		if data["region"] != region:
			region = data["region"]
			# 곡을 하나도 못 찾은 지역의 이름은 말하지 않는다
			var been := Songs.ALL.keys().any(func(other: String) -> bool: return Songs.ALL[other]["region"] == region and Songs.known(save, other))
			heading("탐사선" if region < 0 else (Regions.ALL[region]["name"] if been else "아직 가 보지 않은 곳"))
		var now := id == title
		row(data["name"] if known else "???", Songs.KINDS[data["kind"]], [["듣는 중" if now else ("듣기" if known else "잠김"), known and not now, _play.bind(id)]], Chart.TITLE if now else (Color.WHITE if known else DIM))


func _play(id: String) -> void:
	title = id
	part = 0
	_sound()
	rebuild()


func _turn(index: int) -> void:
	part = index
	_sound()
	rebuild()


## 지금 고른 곡을 흘린다
func _sound() -> void:
	app.music.trial = [title, part]


func _settle() -> void:
	Songs.set_lobby(save, title, part)
	if app.game != null:
		app.game.sfx.play("reward")
	changed()


func _exit_tree() -> void:
	if app != null and is_instance_valid(app.music):
		app.music.trial = []


## 불이 도는 주크박스: 돌아가는 음반과 소리에 맞춰 오르내리는 막대, 곡 이름
class Deck extends Control:
	const WIDE := 410.0
	const TALL := 404.0
	const BARS := 22
	const TONES := [Color(0.55, 0.8, 1.0), Color(1.0, 0.36, 0.55), Color(0.3, 0.75, 1.0), Color(0.5, 0.85, 0.4), Color(1.0, 0.5, 0.3), Color(0.7, 0.5, 1.0)]
	var screen: JukeboxScreen
	var _clock := 0.0
	var _highs := PackedFloat32Array()
	var _meter: AudioEffectSpectrumAnalyzerInstance = null
	var _bus := -1

	func _init() -> void:
		custom_minimum_size = Vector2(WIDE, TALL)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_highs.resize(BARS)

	func _enter_tree() -> void:
		_bus = AudioServer.get_bus_index(&"Music")
		if _bus >= 0 and Look.can_draw():
			AudioServer.add_bus_effect(_bus, AudioEffectSpectrumAnalyzer.new())
			_meter = AudioServer.get_bus_effect_instance(_bus, AudioServer.get_bus_effect_count(_bus) - 1)

	func _exit_tree() -> void:
		_meter = null
		if _bus < 0:
			return
		for i in range(AudioServer.get_bus_effect_count(_bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(_bus, i) is AudioEffectSpectrumAnalyzer:
				AudioServer.remove_bus_effect(_bus, i)

	func _process(delta: float) -> void:
		_clock += delta
		for i in BARS:
			var high := 0.0
			if _meter != null:
				var low := 50.0 * pow(200.0, float(i) / BARS)
				var loud := _meter.get_magnitude_for_frequency_range(low, low * 1.27).length()
				# 음악의 소리 크기 설정은 이 뒤에서 곱해지므로 작게 틀어도 막대는 그대로다
				high = clampf((linear_to_db(maxf(loud, 0.00001)) + 66.0) / 48.0, 0.0, 1.0)
			_highs[i] = maxf(high, _highs[i] - delta * 1.6)
		queue_redraw()

	func _draw() -> void:
		var tone: Color = TONES[int(Songs.ALL[screen.title]["region"]) + 1]
		var beat := (_highs[1] + _highs[2] + _highs[3]) / 3.0
		var mid := Vector2(WIDE * 0.5, 162)
		# 둥근 지붕의 몸통
		var body := PackedVector2Array([Vector2(24, TALL), Vector2(24, 190)])
		for i in 25:
			body.append(Vector2(mid.x, 190) + Vector2.from_angle(PI + i * PI / 24.0) * Vector2(WIDE * 0.5 - 24.0, 182))
		body.append(Vector2(WIDE - 24, TALL))
		draw_colored_polygon(body, Color(0.16, 0.09, 0.1))
		# 몸통을 두른 빛의 관. 색이 천천히 흐른다
		for ring in 3:
			var points := PackedVector2Array()
			var inset := 12.0 + ring * 13.0
			points.append(Vector2(24 + inset, TALL - 8))
			for i in 33:
				points.append(Vector2(mid.x, 190) + Vector2.from_angle(PI + i * PI / 32.0) * Vector2(WIDE * 0.5 - 24.0 - inset, 182 - inset))
			points.append(Vector2(WIDE - 24 - inset, TALL - 8))
			var glow := tone.lerp(TONES[(ring + int(_clock * 0.5)) % TONES.size()], 0.35 + 0.25 * sin(_clock * 1.3 + ring))
			draw_polyline(points, Color(glow, 0.16 + beat * 0.2), 15.0, true)
			draw_polyline(points, Color(glow.lightened(0.25), 0.55 + beat * 0.45), 4.0, true)
		# 음반
		var r := 98.0 + beat * 3.0
		draw_circle(mid, r + 7.0, Color(0.05, 0.04, 0.07), true, -1.0, true)
		draw_circle(mid, r, Color(0.09, 0.09, 0.13), true, -1.0, true)
		for i in 7:
			draw_arc(mid, 42.0 + i * 8.0, 0, TAU, 64, Color(1, 1, 1, 0.05), 1.0, true)
		var spin := _clock * 1.9
		for side: float in [0.0, PI]:
			draw_arc(mid, r * 0.72, spin + side, spin + side + 0.55, 18, Color(1, 1, 1, 0.1), r * 0.5, true)
		draw_circle(mid, 36.0, tone.darkened(0.15), true, -1.0, true)
		draw_arc(mid, 29.0, 0, TAU, 40, Color(tone.lightened(0.5), 0.8), 2.0, true)
		for i in 5:
			Chart.star(self, mid + Vector2.from_angle(spin + i * TAU / 5.0) * 19.0, 5.0, Color(1, 1, 1, 0.75))
		draw_circle(mid, 4.0, Color(0.05, 0.04, 0.07), true, -1.0, true)
		# 바늘
		var hinge := mid + Vector2(118, -84)
		draw_circle(hinge, 9.0, Color(0.72, 0.76, 0.84), true, -1.0, true)
		draw_polyline(PackedVector2Array([hinge, hinge + Vector2(6, 74), mid + Vector2(62 + sin(_clock * 3.0), 34)]), Color(0.82, 0.85, 0.92), 5.0, true)
		# 막대
		var foot := 318.0
		var wide := 268.0 / BARS
		for i in BARS:
			var tall := 4.0 + _highs[i] * 38.0
			draw_rect(Rect2(mid.x - 134.0 + i * wide, foot - tall, wide - 3.0, tall), tone.lerp(Color(1.0, 0.95, 0.8), _highs[i] * 0.6))
		# 곡 이름
		var plate := Rect2(62, 324, WIDE - 124, 72)
		draw_style_box(ChartBox.plate(Color(tone, 0.8), 8, false), plate)
		var words: String = Songs.ALL[screen.title]["name"]
		var parts := Songs.parts(screen.title)
		draw_string(Chart.serif(), plate.position + Vector2(8, 34), words, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x - 16.0, 22, Chart.TITLE)
		draw_string(Chart.body(), plate.position + Vector2(8, 60), Songs.place(screen.title) + (" · " + parts[screen.part] if screen.part < parts.size() else ""), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x - 16.0, 14, Chart.SOFT)

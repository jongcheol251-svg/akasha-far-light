class_name Hud
extends CanvasLayer
## 화면 표시. 게임 상태는 읽기만 한다. 단추는 main의 함수를 부른다.

var game: Game
var font: SystemFont
var result_panel: PanelContainer
var result_label: Label
var restart_button: Button
var pause_panel: PanelContainer
var pause_focus: Button
var _canvas: Control
var _plate := StyleBoxFlat.new()
var _pictures: Dictionary = {}
## 칸마다 [직전 대기, 빛남]
var _cooling: Dictionary = {}
var _trail: float = 1.0


func setup(owner_game: Game) -> void:
	game = owner_game
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic", "맑은 고딕"])
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 22
	theme.set_stylebox("panel", "PanelContainer", _style(Color(0.08, 0.09, 0.13, 0.96), 20))
	theme.set_stylebox("normal", "Button", _style(Color(0.22, 0.25, 0.34), 8))
	theme.set_stylebox("hover", "Button", _style(Color(0.33, 0.38, 0.52), 8))
	theme.set_stylebox("pressed", "Button", _style(Color(0.15, 0.17, 0.24), 8))
	_canvas = Control.new()
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_canvas.theme = theme
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	result_panel = _panel()
	var box := result_panel.get_child(0) as VBoxContainer
	result_label = Label.new()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(result_label)
	restart_button = _button(box, "다시 시작", game.restart)
	if game.on_quit.is_valid():
		_button(box, "타이틀로", game.quit_game)
	pause_panel = _panel()
	var pause_box := pause_panel.get_child(0) as VBoxContainer
	var title := Label.new()
	title.text = "일시정지"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_box.add_child(title)
	pause_focus = _button(pause_box, "계속", game.set_paused.bind(false))
	pause_focus.focus_mode = Control.FOCUS_ALL
	if game.on_menu.is_valid():
		for item: Array in [["지난 대화", "log"], ["설정", "settings"]]:
			_button(pause_box, item[0], game.on_menu.bind(item[1])).focus_mode = Control.FOCUS_ALL
	_button(pause_box, "타이틀로" if game.on_quit.is_valid() else "종료", game.quit_game).focus_mode = Control.FOCUS_ALL


func _style(color: Color, margin: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_content_margin_all(margin)
	style.set_corner_radius_all(6)
	return style


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(360, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	panel.visible = false
	_canvas.add_child(panel)
	return panel


func _button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	box.add_child(button)
	return button


func show_result(won: bool) -> void:
	var stats := game.stats
	result_label.text = "%s\n\n전투 시간  %.1f초\n도달 웨이브  %d/%d\n받은 피해  %d\n막은 피해  %d\nE 사용  %d회" % [
		"승리" if won else "패배", stats["time"], stats["wave"], Balance.WAVES.size(),
		roundi(stats["taken"]), roundi(stats["blocked"]), stats["e_used"]]
	result_panel.visible = true


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _text(pos: Vector2, text: String, size: int = 20, color: Color = Color.WHITE) -> void:
	text = Keys.say(text)
	# pos는 글자의 가운데 아래
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := pos - Vector2(width * 0.5, 0)
	_canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, 0.9))
	_canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	_canvas.draw_rect(rect, Color(0, 0, 0, 0.65))
	_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), color)


func _screen_pos(world: Vector3) -> Vector2:
	return game.camera_rig.camera.unproject_position(world)


func _draw_hud() -> void:
	var size := _canvas.size
	_draw_world_labels(size)
	_draw_body(size)
	_draw_slots(size)
	game.hero.draw_extra(self, size)
	if game.host != null:
		game.host.draw(self, size)
		return
	if game.waves.wave == 0:
		_draw_guide()
	# 물결
	var waves := game.waves
	if waves.wave > 0:
		var title := "웨이브 %d/%d" % [waves.wave, Balance.WAVES.size()]
		_text(Vector2(size.x * 0.5, 38), title, 26)
		if waves.banner > 0.0:
			_text(Vector2(size.x * 0.5, size.y * 0.28), title, 64, Color(1.0, 0.9, 0.4))


## 둥근 바탕판
func plate(rect: Rect2, color: Color = Color(0.05, 0.06, 0.11, 0.78), edge: Color = Color(0.55, 0.6, 0.75, 0.35), corner: int = 12) -> void:
	_plate.bg_color = color
	_plate.border_color = edge
	_plate.set_border_width_all(2)
	_plate.set_corner_radius_all(corner)
	_canvas.draw_style_box(_plate, rect)


## 한 번 읽은 그림은 붙들어 둔다. 놓으면 그리는 도중에 사라진다
func picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		_pictures[path] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[path]


## 왼쪽 아래: 얼굴, 체력, 보호막, 상태 이상
func _draw_body(size: Vector2) -> void:
	var hero := game.hero
	var tone := Portraits.color(hero.id)
	var face := Rect2(20, size.y - 104, 84, 84)
	plate(Rect2(14, size.y - 92, 366, 78))
	plate(face, tone.darkened(0.72), tone, 14)
	var picture_of := picture(Portraits.FOLDER % [hero.id, "neutral" if hero.hp > hero.max_hp() * 0.3 else "concerned"])
	if picture_of != null:
		_canvas.draw_texture_rect_region(picture_of, face.grow(-4.0), Rect2(220, 40, 620, 620), Color(1.0, 0.55, 0.55) if hero.flash > 0.0 and Actor.flash_enabled else Color.WHITE)
	var bar := Rect2(114, size.y - 58, 256, 26)
	var ratio := clampf(hero.hp / hero.max_hp(), 0.0, 1.0)
	# 방금 잃은 만큼이 잠깐 밝게 남는다
	_trail = maxf(ratio, _trail - get_process_delta_time() * 0.45) if _trail > ratio else ratio
	plate(bar.grow(3.0), Color(0, 0, 0, 0.75), Color(0.8, 0.82, 0.9, 0.5), 7)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _trail, bar.size.y)), Color(1.0, 0.85, 0.7, 0.8))
	var low := ratio < 0.3
	var red := Color(0.86, 0.2, 0.24) if not low else Color(1.0, 0.25, 0.2).lerp(Color(0.6, 0.05, 0.08), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), red)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y * 0.4)), Color(1, 1, 1, 0.16))
	_text(bar.get_center() + Vector2(0, 7), "%d / %d" % [ceili(hero.hp), int(hero.max_hp())], 19)
	if hero.over > 0.0:
		var shell := Rect2(114, size.y - 78, 256, 13)
		plate(shell.grow(2.0), Color(0, 0, 0, 0.7), Color(0.5, 0.85, 1.0, 0.6), 5)
		_canvas.draw_rect(Rect2(shell.position, Vector2(shell.size.x * clampf(hero.over / maxf(hero._m("max_over", Balance.OVER_MAX), 1.0), 0.0, 1.0), shell.size.y)), Color(0.35, 0.78, 1.0))
		_text(shell.get_center() + Vector2(0, 5), "보호막 %d" % ceili(hero.over), 13)
	if not hero.statuses.is_empty():
		_text(Vector2(242, size.y - 100), Status.summary(hero), 17, Color(0.7, 0.85, 1.0))


const SLOT := 66.0
const SLOT_GAP := 10.0


## 가운데 아래: 기술 아이콘과 고유 자원
func _draw_slots(size: Vector2) -> void:
	var hero := game.hero
	var list := hero.slots()
	var wide := (SLOT + SLOT_GAP) * list.size() - SLOT_GAP
	var left := size.x * 0.5 - wide * 0.5
	var top := size.y - 106
	plate(Rect2(left - 14, top - 10, wide + 28, 104))
	for i in list.size():
		draw_slot(Vector2(left + i * (SLOT + SLOT_GAP), top), hero.id, list[i])
	var gauge := hero.gauge()
	if not gauge.is_empty() and not game.host is Ship:
		_draw_gauge(Rect2(size.x * 0.5 - 150, top - 34, 300, 14), gauge)


## 칸 하나. data는 Hero.slots의 형식
func draw_slot(at: Vector2, who: String, data: Dictionary) -> void:
	var key: String = data["key"]
	var left: float = data["left"] if data["left"] >= 0.05 else 0.0
	if key == "Q" and game.hero.q_fail > 0.0:
		at.x += sin(game.hero.q_fail * 80.0) * 7.0
	var rect := Rect2(at, Vector2(SLOT, SLOT))
	# 대기가 끝난 순간 잠깐 빛난다
	var last: Array = _cooling.get(key, [0.0, 0.0])
	var glow: float = maxf(float(last[1]) - get_process_delta_time() * 3.0, 0.0)
	if last[0] > 0.0 and left <= 0.0:
		glow = 1.0
	_cooling[key] = [left, glow]
	var bright: bool = data.get("bright", false)
	var active: bool = data.get("active", false)
	if bright or active:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		plate(rect.grow(5.0), Color(1.0, 0.8, 0.3, 0.25 + 0.2 * pulse), Color(1.0, 0.86, 0.4, 0.9), 15)
	var name_of: String = data["icon"]
	var art := picture("res://assets/icons/%s_%s.svg" % ["common" if name_of in ["dash", "call"] else who, name_of])
	var dim: bool = left > 0.0 or data.get("off", false)
	if art != null:
		_canvas.draw_texture_rect(art, rect, false, Color(0.45, 0.46, 0.52) if dim else Color.WHITE)
	if left > 0.0:
		_pie(rect, clampf(left / maxf(data["full"], 0.01), 0.0, 1.0))
		_text(rect.get_center() + Vector2(0, 9), "%.1f" % left if left < 10.0 else str(ceili(left)), 25, Color(1.0, 0.95, 0.75))
	if glow > 0.0:
		plate(rect, Color(1, 1, 1, 0.55 * glow), Color(1, 1, 1, glow), 11)
	var sub: String = data.get("sub", "")
	if sub != "":
		_text(Vector2(rect.get_center().x, at.y + 16), sub, 15, Color(1.0, 0.92, 0.55))
	# 단추 이름표
	key = Keys.say(key)
	var wide := maxf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 12.0, 24.0)
	var tag := Rect2(rect.get_center().x - wide * 0.5, rect.end.y - 10, wide, 19)
	plate(tag, Color(0.08, 0.09, 0.15, 0.95), Color(1.0, 0.86, 0.4, 0.9) if bright else Color(0.7, 0.74, 0.85, 0.7), 6)
	_canvas.draw_string(font, Vector2(tag.position.x + 6.0 + (wide - 12.0 - font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) * 0.5, tag.end.y - 5), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	# 긴 이름은 옆 칸을 넘지 않게 줄인다
	var letters := 13
	while letters > 10 and font.get_string_size(data["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > SLOT + 10.0:
		letters -= 1
	_text(Vector2(rect.get_center().x, rect.end.y + 23), data["name"], letters, Color(1.0, 0.92, 0.6) if bright else Color(0.82, 0.85, 0.92))


## 남은 대기를 시계처럼 어둡게 덮는다
func _pie(rect: Rect2, ratio: float) -> void:
	if ratio <= 0.01:
		return
	var center := rect.get_center()
	var half := rect.size.x * 0.5 - 1.0
	var points := PackedVector2Array([center])
	var steps := maxi(int(ratio * 40.0), 2)
	for i in steps + 1:
		var a := -TAU * ratio * (1.0 - float(i) / steps)
		var dir := Vector2(sin(a), -cos(a))
		points.append(center + dir * half / maxf(absf(dir.x), absf(dir.y)))
	_canvas.draw_colored_polygon(points, Color(0.02, 0.02, 0.06, 0.62))


## 모험가의 고유 자원. pips면 칸으로 나눈다
func _draw_gauge(rect: Rect2, gauge: Dictionary) -> void:
	var tone: Color = gauge["color"]
	var value: float = gauge["value"]
	var most: float = maxf(gauge["max"], 0.01)
	plate(rect.grow(3.0), Color(0, 0, 0, 0.7), Color(tone, 0.8), 7)
	if gauge.get("pips", false):
		var each := (rect.size.x - 3.0 * (most - 1.0)) / most
		for i in int(most):
			var cell := Rect2(rect.position + Vector2(i * (each + 3.0), 0), Vector2(each, rect.size.y))
			if i < gauge.get("tints", []).size():
				tone = gauge["tints"][i]
			_canvas.draw_rect(cell, Color(tone, 0.18))
			_canvas.draw_rect(Rect2(cell.position, Vector2(each * clampf(value - i, 0.0, 1.0), cell.size.y)), tone)
	else:
		_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(value / most, 0.0, 1.0), rect.size.y)), tone)
		for mark: float in gauge.get("marks", []):
			_canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * mark / most - 1.0, -2), Vector2(2, rect.size.y + 4)), Color(1, 1, 1, 0.8))
		# 박자를 맞출 밝은 칸
		if gauge.has("window"):
			var span: Array = gauge["window"]
			_canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x * span[0] / most, -3), Vector2(rect.size.x * (span[1] - span[0]) / most, rect.size.y + 6)), Color(1, 1, 1, 0.55))
	_text(rect.get_center() + Vector2(0, 5), gauge.get("text", ""), 14)


## 전투 시작 전 왼쪽 위 조작 안내
func _draw_guide() -> void:
	var move := "왼쪽 스틱  이동      오른쪽 스틱  바라보기" if Keys.pad else "%s %s %s %s  이동      마우스  바라보기" % ["move_up", "move_left", "move_down", "move_right"].map(func(a: String) -> String: return Keys.label(a))
	var lines: Array[String] = [move]
	lines.append_array(game.hero.guide())
	lines.append_array(["SPACE  대쉬 (잠시 무적)", "F  상호작용      %s  일시정지" % Keys.label("pause")])
	lines.assign(lines.map(Keys.say))
	var wide := 0.0
	for text in lines:
		wide = maxf(wide, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
	plate(Rect2(16, 16, wide + 28, lines.size() * 28 + 16))
	for i in lines.size():
		_canvas.draw_string(font, Vector2(30, 44 + i * 28), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18)


func _draw_world_labels(size: Vector2) -> void:
	for enemy: Enemy in game.enemies:
		if not enemy.targetable:
			continue
		var at := _screen_pos(enemy.position + Vector3(0, enemy.bar_height(), 0))
		var width := 110.0 if enemy is Pod else 52.0
		_bar(Rect2(at - Vector2(width * 0.5, 4), Vector2(width, 7)), enemy.hp / enemy.max_hp, Color(1.0, 0.45, 0.2))
		if enemy.max_armor > 0.0:
			_bar(Rect2(at - Vector2(width * 0.5, 11), Vector2(width, 6)), enemy.armor / enemy.max_armor, Color(1.0, 0.85, 0.3))
		if not enemy.statuses.is_empty():
			_text(at + Vector2(0, 20), Status.summary(enemy), 14, Color(0.8, 0.7, 1.0))
		var mark := game.hero.mark_of(enemy)
		if mark != "":
			_text(at - Vector2(0, 14 if enemy.max_armor <= 0.0 else 18), mark, 18, Portraits.color(game.hero.id).lightened(0.25))
		if enemy.stun > 0.0:
			_text(at - Vector2(0, 8 if mark == "" else 34), "정지", 16, Color(0.6, 0.9, 1.0))
	if game.phase == Game.Phase.READY and game.host == null:
		_text(_screen_pos(Balance.DEVICE_POS + Vector3(0, 1.8, 0)), "F: 전투 시작", 22)
	if game.hero.away():
		edge_arrow(game.hero.away_point(), size, Color(0.9, 0.5, 1.0))


## 화면 밖에 있으면 화면 끝에 방향을 표시한다
func edge_arrow(at: Vector3, size: Vector2, color: Color, wide: float = 14.0) -> void:
	if game.camera_rig.is_on_screen(at):
		return
	var center := size * 0.5
	var dir := Vector2(at.x - game.camera_rig.focus.x, at.z - game.camera_rig.focus.z).normalized()
	var reach := minf((center.x - 40) / maxf(absf(dir.x), 0.001), (center.y - 40) / maxf(absf(dir.y), 0.001))
	var tip := center + dir * reach
	var side := dir.orthogonal() * wide
	_canvas.draw_colored_polygon(PackedVector2Array([tip + dir * wide * 1.3, tip + side, tip - side]), color)

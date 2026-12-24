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
	result_label.text = "%s\n\n전투 시간  %.1f초\n도달 물결  %d/%d\n받은 피해  %d\n막은 피해  %d\nE 사용  %d회" % [
		"승리" if won else "패배", stats["time"], stats["wave"], Balance.WAVES.size(),
		roundi(stats["taken"]), roundi(stats["blocked"]), stats["e_used"]]
	result_panel.visible = true


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _text(pos: Vector2, text: String, size: int = 20, color: Color = Color.WHITE) -> void:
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
	var lisha := game.lisha
	_draw_world_labels(size)
	# HP와 과생명
	var hp_rect := Rect2(24, size.y - 52, 300, 28)
	_bar(hp_rect, lisha.hp / lisha.max_hp(), Color(0.85, 0.2, 0.2))
	_text(hp_rect.get_center() + Vector2(0, 7), "HP %d / %d" % [ceili(lisha.hp), int(lisha.max_hp())])
	if lisha.over > 0.0:
		var over_rect := Rect2(24, size.y - 76, 300, 18)
		_bar(over_rect, lisha.over / Balance.OVER_MAX, Color(0.35, 0.8, 1.0))
		_text(over_rect.get_center() + Vector2(0, 6), "과생명 %d" % ceili(lisha.over), 15)
	if not lisha.statuses.is_empty():
		_text(Vector2(174, size.y - 86 if lisha.over > 0.0 else size.y - 62), Status.summary(lisha), 17, Color(0.7, 0.85, 1.0))
	_draw_slots(size)
	if game.stage != null and game.stage.theme != "":
		_text(Vector2(size.x - 130, 26), "F2 %s   F3 카메라 %d도" % ["2.5D" if Look.on else "도형", int(game.camera_rig.pitch)], 14, Color(0.75, 0.78, 0.9))
	if game.host != null:
		game.host.draw(self, size)
		return
	if game.waves.wave == 0:
		_draw_guide()
	# 물결
	var waves := game.waves
	if waves.wave > 0:
		var title := "물결 %d/%d" % [waves.wave, Balance.WAVES.size()]
		_text(Vector2(size.x * 0.5, 38), title, 26)
		if waves.banner > 0.0:
			_text(Vector2(size.x * 0.5, size.y * 0.28), title, 64, Color(1.0, 0.9, 0.4))


func _draw_slots(size: Vector2) -> void:
	var lisha := game.lisha
	var out := not game.shield.in_hand()
	var width := 116.0
	var left := size.x * 0.5 - (width * 5 + 32) * 0.5
	var top := size.y - 96
	var keys: Array[String] = ["좌클릭", "우클릭", "Q", "E", "SPACE"]
	var names: Array[String] = ["공격", "불러들이기" if out else "막기", "방패로 돌진" if out else "방패 던지기", "무지개 결속", "대쉬"]
	var cooldowns: Array[float] = [0.0, 0.0 if out else lisha.guard_cooldown, 0.0 if out else lisha.q_cooldown,
		lisha.e_cooldown, lisha.dash.cooldown]
	for i in 5:
		var x := left + i * (width + 8)
		if i == 2 and lisha.q_fail > 0.0:
			x += sin(lisha.q_fail * 80.0) * 7.0
		var rect := Rect2(x, top, width, 76)
		var bright := out and (i == 1 or i == 2)
		var active := bright or (i == 1 and lisha.is_blocking()) or (i == 3 and lisha.e_time > 0.0)
		_canvas.draw_rect(rect, Color(0.36, 0.24, 0.5, 0.95) if bright else Color(0.12, 0.13, 0.18, 0.9))
		var cooling := cooldowns[i] > 0.0
		var sub := ""
		if i == 3 and lisha.e_time > 0.0:
			sub = "지속 %.1f" % lisha.e_time
		elif cooling:
			_canvas.draw_rect(rect, Color(0, 0, 0, 0.65))
			sub = "%.1f" % cooldowns[i]
		_canvas.draw_rect(rect, Color(1.0, 0.85, 0.3) if active else Color(0.6, 0.65, 0.75), false, 3.0 if active else 2.0)
		var mid := rect.get_center().x
		var color := Color(0.55, 0.55, 0.6) if cooling else Color.WHITE
		_text(Vector2(mid, top + 26), keys[i], 22, color)
		_text(Vector2(mid, top + 48), names[i], 17, color)
		if sub != "":
			_text(Vector2(mid, top + 70), sub, 18, Color(1.0, 0.9, 0.5))
	_text(Vector2(size.x * 0.5, top - 8), "방패: " + game.shield.state_name(), 18)


## 전투 시작 전 왼쪽 위 조작 안내
func _draw_guide() -> void:
	var lines: Array[String] = ["W A S D  이동      마우스  바라보기", "좌클릭  공격 (누르고 있으면 연속)",
		"우클릭  막기 / 방패 불러들이기", "Q  방패 던지기 / 방패로 돌진", "E  무지개 결속",
		"SPACE  대쉬 (잠시 무적)", "F  상호작용      Esc  일시정지"]
	_canvas.draw_rect(Rect2(16, 16, 360, lines.size() * 28 + 16), Color(0, 0, 0, 0.6))
	for i in lines.size():
		_canvas.draw_string(font, Vector2(28, 44 + i * 28), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 19)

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
		if enemy.stun > 0.0:
			_text(at - Vector2(0, 8), "정지", 16, Color(0.6, 0.9, 1.0))
	if game.phase == Game.Phase.READY and game.host == null:
		_text(_screen_pos(Balance.DEVICE_POS + Vector3(0, 1.8, 0)), "F: 전투 시작", 22)
	if not game.shield.in_hand():
		edge_arrow(game.shield.position, size, Color(0.9, 0.5, 1.0))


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

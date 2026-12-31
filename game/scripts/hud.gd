class_name Hud
extends CanvasLayer
## 화면 표시. 게임 상태는 읽기만 한다. 단추는 main의 함수를 부른다.

var game: Game
var font: Font
var result_panel: PanelContainer
var result_label: Label
var restart_button: Button
var pause_panel: PanelContainer
var pause_focus: Button
var _canvas: Control
var _pictures: Dictionary = {}
## 칸마다 [직전 대기, 빛남]
var _cooling: Dictionary = {}
var _trail: float = 1.0
## 공격에 맞지 않았는데 줄어든 체력(저주, 기술의 대가, 독). 머리 위로 떠오른다: [수, 남은 시간]
var _losses: Array[Array] = []
var _last_hp: float = -1.0
var _lost: float = 0.0
var _lost_rest: float = 0.0
## 대화창이나 넓은 화면이 떠 있는 동안에는 아무것도 그리지 않는다
var quiet: bool = false
var _quits: Array[Button] = []
## 이번에 그린 기술 칸의 자리 {slot, rect}와 그 위에 뜨는 설명
var _spots: Array[Dictionary] = []
var _tip: SkillTip


func setup(owner_game: Game) -> void:
	game = owner_game
	font = Chart.body()
	_canvas = Control.new()
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_canvas.theme = Chart.theme()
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
		_quits.append(_button(box, "타이틀로", game.quit_game))
	pause_panel = _panel()
	var pause_box := pause_panel.get_child(0) as VBoxContainer
	var title := Label.new()
	title.text = "일시정지"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Chart.serif())
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Chart.TITLE)
	pause_box.add_child(title)
	pause_focus = _button(pause_box, "계속", game.set_paused.bind(false))
	pause_focus.focus_mode = Control.FOCUS_ALL
	if game.on_menu.is_valid():
		for item: Array in [["지난 대화", "log"], ["설정", "settings"]]:
			_button(pause_box, item[0], game.on_menu.bind(item[1])).focus_mode = Control.FOCUS_ALL
	if game.host is RunDirector and game.on_menu.is_valid():
		_button(pause_box, "탐사선으로 귀환", game.on_menu.bind("home")).focus_mode = Control.FOCUS_ALL
	var quit := _button(pause_box, "타이틀로" if game.on_quit.is_valid() else "종료", game.quit_game)
	quit.focus_mode = Control.FOCUS_ALL
	_quits.append(quit)
	_tip = SkillTip.new()
	_canvas.add_child(_tip)


## 나가면 타이틀이 아닌 곳으로 갈 때
func name_quit(text: String) -> void:
	for button in _quits:
		button.text = text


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


func _process(delta: float) -> void:
	_canvas.queue_redraw()
	_watch_hp(delta)
	if quiet or Keys.pad or result_panel.visible:
		_tip.hide_now()
		return
	var busy := game.phase == Game.Phase.FIGHT and not game.enemies.is_empty() and not pause_panel.visible
	_tip.follow(self, _spots, _canvas.get_local_mouse_position(), busy, delta)


const LOSS_TIME := 0.9

func _watch_hp(delta: float) -> void:
	var hero := game.me.hero
	for item in _losses:
		item[1] -= delta
	_losses = _losses.filter(func(i: Array) -> bool: return i[1] > 0.0)
	var fell := _last_hp - hero.hp
	_last_hp = hero.hp
	_lost_rest = maxf(_lost_rest - delta, 0.0)
	# 맞아서 줄어든 것은 화면과 소리로 이미 안다
	if fell > 0.0 and hero.state != Hero.State.HURT and not hero.dead and game.phase == Game.Phase.FIGHT:
		_lost += fell
	if _lost >= 1.0 and _lost_rest <= 0.0:
		_losses.append([roundi(_lost), LOSS_TIME])
		_lost = 0.0
		_lost_rest = 0.2


func _draw_losses() -> void:
	for item in _losses:
		var gone := 1.0 - float(item[1]) / LOSS_TIME
		_text(_screen_pos(game.me.hero.position + Vector3(0, 2.2 + gone * 0.9, 0)), "체력 -%d" % item[0], 20, Color(0.9, 0.55, 1.0, minf(2.0 - gone * 2.0, 1.0)))


## 모험가의 머리 위로 떠오르는 짧은 말(반격!, 저스트 가드!)
func _draw_said() -> void:
	var hero := game.eye().hero
	var row := 0
	for item: Dictionary in hero.said.duplicate():
		item["left"] -= get_process_delta_time()
		if item["left"] <= 0.0:
			hero.said.erase(item)
			continue
		# 오래 뜨는 글은 마지막 1초에만 떠오르며 옅어진다
		var gone := clampf(1.0 - float(item["left"]), 0.0, 1.0)
		_text(_screen_pos(hero.position + Vector3(0, 2.3 + gone * 0.5, 0)) - Vector2(0, row * 26), item["text"], item["size"], Color(item["color"], minf(2.0 - gone * 2.0, 1.0)), Chart.strong())
		row += 1


## pos는 글자의 가운데 아래. side가 -1이면 pos에서 오른쪽으로, 1이면 왼쪽으로 쓴다
func _text(pos: Vector2, text: String, size: int = 20, color: Color = Color.WHITE, with: Font = null, side: int = 0) -> float:
	text = Keys.say(text)
	if with == null:
		with = Chart.strong() if size <= 15 else font
	var width := with.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := pos - Vector2(width * (0.5 + side * 0.5), 0)
	_canvas.draw_string_outline(with, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6 if size > 15 else 5, Color(0.01, 0.015, 0.06, 0.9 * color.a))
	_canvas.draw_string(with, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return width


## 닳은 방패 게이지는 인물 곁에도 보인다. 가득하면 사라진다
func _draw_shield() -> void:
	var hero := game.eye().hero
	if hero.dead or hero.counters() or hero.guard_gauge >= Balance.GUARD_FULL - 0.5 or game.host is Home:
		return
	var at := _screen_pos(hero.position + Vector3(0, -0.1, 0)) + Vector2(-34, 16)
	var broken := hero.guard_broken
	_bar(Rect2(at, Vector2(68, 6)), hero.guard_gauge / Balance.GUARD_FULL, Color(1.0, 0.45, 0.35, 0.6 + 0.4 * absf(sin(Time.get_ticks_msec() * 0.012))) if broken else Color(0.5, 0.88, 1.0))
	if broken:
		_canvas.draw_rect(Rect2(at + Vector2(68.0 * Balance.GUARD_BACK / Balance.GUARD_FULL - 1.0, -2), Vector2(2, 10)), Color.WHITE)


func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	_canvas.draw_rect(rect.grow(1.0), Color(0.01, 0.015, 0.06, 0.8))
	_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), color)


func _screen_pos(world: Vector3) -> Vector2:
	return game.camera_rig.camera.unproject_position(world)


func _draw_hud() -> void:
	_spots.clear()
	if quiet:
		return
	# 쓰러진 동안 다른 사람의 화면을 보면 아래의 체력과 기술도 그 사람의 것이다
	var was := game.seat
	game.take(game.eye())
	_draw_screen(_canvas.size)
	game.take(was)


func _draw_screen(size: Vector2) -> void:
	_draw_world_labels(size)
	game.numbers.draw(self)
	_draw_losses()
	_draw_near()
	_draw_said()
	_draw_shield()
	if game.seats.size() > 1:
		_draw_party(size)
	_draw_body(size)
	_draw_slots(size)
	game.hero.draw_extra(self, size)
	if game.me.hero.dead and game.host is RunDirector:
		FallCard.reasons(self, _canvas, game.me.harm)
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


## 밤하늘색 바탕판과 금빛 테두리
func plate(rect: Rect2, color: Color = Color(0.04, 0.06, 0.17, 0.82), edge: Color = Color(Chart.GOLD, 0.4)) -> void:
	_canvas.draw_rect(rect, color)
	_canvas.draw_rect(rect, edge, false, 1.2)


## 한 번 읽은 그림은 붙들어 둔다. 놓으면 그리는 도중에 사라진다
func picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		_pictures[path] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[path]


## 이 모험가의 얼굴과 기술 그림을 미리 읽는다
func warm() -> void:
	for who in game.seats:
		var id := who.hero.id
		for mood: String in ["neutral", "concerned"]:
			picture(Portraits.FOLDER % [id, mood])
		for file in ResourceLoader.list_directory("res://assets/icons/"):
			if file.get_extension() == "png" and (file.begins_with(id + "_") or file.begins_with("common_") or file in ["ring.png", "wipe.png"]):
				picture("res://assets/icons/" + file)
	for font: Font in [Chart.body(), Chart.strong(), Chart.serif()]:
		font.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)


## 다치면 붉게, 박자를 맞추면 밝은 금빛으로 잠깐 물든다
static func _face_tint(hero: Hero) -> Color:
	if hero.flash <= 0.0 or not Actor.flash_enabled:
		return Color.WHITE
	return Color(1.0, 0.55, 0.55) if hero.flash_color.g < 0.5 else Color(1.35, 1.25, 0.9)


## 왼쪽 아래: 둥근 얼굴과 그 둘레의 보호막, 체력, 상태 이상. 고리는 모험가의 색
func _draw_body(size: Vector2) -> void:
	var hero := game.hero
	var tone := Portraits.color(hero.id)
	var center := Vector2(80, size.y - 66)
	var right := center.x + 66.0
	_canvas.draw_polygon([Vector2(center.x, size.y - 100), Vector2(right + 330, size.y - 100), Vector2(right + 330, size.y - 28), Vector2(center.x, size.y - 28)],
		[Color(Chart.NIGHT, 0.86), Color(Chart.NIGHT, 0.0), Color(Chart.NIGHT, 0.0), Color(Chart.NIGHT, 0.86)])
	_canvas.draw_circle(center, 50.0, tone.darkened(0.75))
	var picture_of := picture(Portraits.FOLDER % [hero.id, "neutral" if hero.hp > hero.max_hp() * 0.3 else "concerned"])
	if picture_of != null:
		Chart.round_picture(_canvas, picture_of, center, 47.0, Portraits.crop(hero.id), _face_tint(hero))
	_canvas.draw_arc(center, 49.0, 0.0, TAU, 64, tone, 2.5, true)
	if hero.over > 0.0:
		var share := clampf(hero.over / maxf(hero._m("max_over", Balance.OVER_MAX), 1.0), 0.0, 1.0)
		_canvas.draw_arc(center, 55.0, -PI * 0.5, -PI * 0.5 + TAU * share, 64, Color(0.4, 0.8, 1.0), 4.0, true)
	Chart.star(_canvas, center + Vector2(0, -54), 8.0)
	var bar := Rect2(right, size.y - 66, 262, 15)
	var ratio := clampf(hero.hp / hero.max_hp(), 0.0, 1.0)
	# 방금 잃은 만큼이 잠깐 밝게 남는다
	_trail = maxf(ratio, _trail - get_process_delta_time() * 0.45) if _trail > ratio else ratio
	_canvas.draw_rect(bar.grow(3.0), Color(0.01, 0.015, 0.06, 0.9))
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _trail, bar.size.y)), Color(1.0, 0.85, 0.7, 0.8))
	var low := ratio < 0.3
	var red := Color(0.88, 0.22, 0.32) if not low else Color(1.0, 0.25, 0.2).lerp(Color(0.6, 0.05, 0.08), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), red)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y * 0.4)), Color(1, 1, 1, 0.2))
	_canvas.draw_rect(bar.grow(3.0), Color(Chart.GOLD, 0.85), false, 1.2)
	Chart.star(_canvas, Vector2(bar.end.x + 3, bar.get_center().y), 7.0)
	var at := Vector2(right - 2, bar.position.y - 9)
	at.x += _text(at, str(ceili(hero.hp)), 24, Color.WHITE, Chart.strong(), -1) + 6.0
	at.x += _text(at, "/ %d" % int(hero.max_hp()), 15, Chart.SOFT, null, -1) + 14.0
	if hero.over > 0.0:
		_text(at, "보호막 %d" % ceili(hero.over), 15, Color(0.6, 0.86, 1.0), null, -1)
	if not hero.statuses.is_empty():
		_text(Vector2(right - 2, size.y - 30), Status.summary(hero), 16, Color(0.7, 0.85, 1.0), null, -1)


const SLOT := 66.0
const SLOT_GAP := 14.0
## 32칸 도트의 두 배
const ART := Vector2(64, 64)


## 가운데 아래: 별처럼 이어진 기술 아이콘과 고유 자원
func _draw_slots(size: Vector2) -> void:
	var hero := game.hero
	var list := hero.slots()
	var wide := (SLOT + SLOT_GAP) * list.size() - SLOT_GAP
	var left := size.x * 0.5 - wide * 0.5
	var top := size.y - 112
	_canvas.draw_line(Vector2(left, top + SLOT * 0.5), Vector2(left + wide, top + SLOT * 0.5), Color(Chart.GOLD, 0.6), 1.2)
	for i in list.size():
		draw_slot(Vector2(left + i * (SLOT + SLOT_GAP), top), hero.id, list[i])
	var gauge := hero.gauge()
	if not gauge.is_empty() and not game.host is Home:
		var bar := Rect2(size.x * 0.5 - 150, top - 34, 300, 7)
		_draw_gauge(bar, gauge)
		_spots.append({"slot": "gauge", "rect": bar.grow_individual(4, 24, 4, 8)})
		# 싸우지 않을 때는 이 막대가 무엇인지 함께 적는다
		if (game.phase != Game.Phase.FIGHT or game.enemies.is_empty()) and game.hero == game.me.hero:
			var about: Array = SkillInfo.GAUGES[hero.id]
			var half := font.get_string_size(about[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5
			plate(Rect2(size.x * 0.5 - half - 10, bar.position.y - 50, half * 2.0 + 20, 22), Color(0.01, 0.015, 0.06, 0.62), Color(gauge["color"], 0.3))
			_text(Vector2(size.x * 0.5, bar.position.y - 34), about[1], 14, Chart.SOFT)


## 둥근 칸 하나. data는 Hero.slots의 형식. 이름은 싸우지 않을 때만 보인다
func draw_slot(at: Vector2, who: String, data: Dictionary) -> void:
	var key: String = data["key"]
	var left: float = data["left"] if data["left"] >= 0.05 else 0.0
	if key == "Q" and game.hero.q_fail > 0.0:
		at.x += sin(game.hero.q_fail * 80.0) * 7.0
	var r := SLOT * 0.5
	var center := at + Vector2(r, r)
	_spots.append({"slot": SkillInfo.KEYS[["좌클릭", "우클릭", "Q", "E", "SPACE", "R"].find(key)], "rect": Rect2(at, Vector2(SLOT, SLOT + 20.0))})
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
		for i in 3:
			_canvas.draw_circle(center, r + 3.0 + i * 3.5, Color(1.0, 0.86, 0.5, 0.13 + 0.1 * pulse))
	var name_of: String = data["icon"]
	var art := picture("res://assets/icons/%s_%s.png" % ["common" if name_of in ["dash", "call"] else who, name_of])
	var dim: bool = left > 0.0 or data.get("off", false)
	if art != null:
		_canvas.draw_texture_rect(art, Rect2(center - ART * 0.5, ART), false, Color(0.4, 0.42, 0.55, 0.45) if data.get("empty", false) else (Color(0.55, 0.56, 0.66) if dim else Color.WHITE))
	if data.get("empty", false):
		# 빈 칸: 점선 고리
		for i in 12:
			_canvas.draw_arc(center, r - 3.0, TAU * i / 12.0, TAU * (i + 0.55) / 12.0, 6, Color(Chart.GOLD, 0.8), 1.6, true)
	if left > 0.0:
		_wipe(center, clampf(left / maxf(data["full"], 0.01), 0.0, 1.0))
		_text(center + Vector2(0, 9), "%.1f" % left if left < 10.0 else str(ceili(left)), 24, Color.WHITE, Chart.strong())
	if glow > 0.0:
		_canvas.draw_circle(center, r, Color(1, 1, 1, 0.55 * glow))
	var charge: float = data.get("charge", -1.0)
	if charge >= 0.0:
		var tone := Color(1.0, 0.45, 0.35) if left > 0.0 else Color(0.5, 0.88, 1.0)
		_canvas.draw_arc(center, r + 4.0, 0.0, TAU, 40, Color(0.01, 0.015, 0.06, 0.75), 6.0, true)
		if charge > 0.01:
			_canvas.draw_arc(center, r + 4.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 40, tone, 4.0, true)
	if bright or active:
		_canvas.draw_texture_rect(picture("res://assets/icons/ring.png"), Rect2(center - ART * 0.5, ART), false)
	var sub: String = data.get("sub", "")
	if sub != "":
		_text(Vector2(center.x, at.y - 5), sub, 14, Chart.TITLE)
	_text(Vector2(center.x, at.y + SLOT + 18), Keys.say(key), 14, Color(1.0, 0.92, 0.6) if bright else Chart.TITLE)
	# 싸우는 중에는 설명을 보고 있는 칸만 이름을 적는다
	if game.phase == Game.Phase.FIGHT and not game.enemies.is_empty() and _tip.looking() != _spots[-1]["slot"]:
		return
	# 긴 이름은 옆 칸을 넘지 않게 줄인다
	var letters := 13
	while letters > 10 and font.get_string_size(data["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > SLOT + SLOT_GAP:
		letters -= 1
	_text(Vector2(center.x, at.y + SLOT + 36), data["name"], letters, Chart.SOFT)


## 남은 대기를 시계처럼 어둡게 덮는다. 그늘도 같은 크기의 도트다
func _wipe(center: Vector2, ratio: float) -> void:
	var art := picture("res://assets/icons/wipe.png")
	var side := art.get_height()
	var step := clampi(ceili(ratio * art.get_width() / side) - 1, 0, int(art.get_width() / side) - 1)
	_canvas.draw_texture_rect_region(art, Rect2(center - ART * 0.5, ART), Rect2(step * side, 0, side, side))


## 모험가의 고유 자원. pips면 칸으로 나눈다
func _draw_gauge(rect: Rect2, gauge: Dictionary) -> void:
	var tone: Color = gauge["color"]
	var value: float = gauge["value"]
	var most: float = maxf(gauge["max"], 0.01)
	plate(rect.grow(3.0), Color(0.01, 0.015, 0.06, 0.8), Color(tone, 0.8))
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
	_text(Vector2(rect.get_center().x, rect.position.y - 9), gauge.get("text", ""), 15)


## 내 모험가의 발밑과 둘레: 남은 화살, 재장전 막대, 지금 고를 수 있는 것
## 톱니 고리: 위에서 시계 방향으로 바늘이 돌고, 금빛 이가 난 칸이 맞물리는 자리
func _draw_gear(at: Vector2, item: Dictionary) -> void:
	const FAR := 62.0
	var from := -PI * 0.5
	var now: float = clampf(item["bar"], 0.0, 1.0)
	var span: Array = item["window"]
	var here: bool = now >= span[0] and now <= span[1]
	var dull: bool = item["missed"]
	_canvas.draw_arc(at, FAR, 0.0, TAU, 64, Color(0.01, 0.015, 0.06, 0.75), 15.0, true)
	_canvas.draw_arc(at, FAR, from, from + TAU * now, 64, Color(0.45, 0.8, 1.0, 0.85) if not dull else Color(0.5, 0.52, 0.6, 0.7), 5.0, true)
	var gold := Color(1.0, 0.95, 0.6) if here and not dull else Color(1.0, 0.76, 0.28, 0.85)
	_canvas.draw_arc(at, FAR, from + TAU * span[0], from + TAU * span[1], 32, gold, 11.0 if here else 8.0, true)
	for i in 24:
		var way := from + TAU * (i + 0.5) / 24.0
		var side := Vector2(cos(way), sin(way))
		var inside: bool = (i + 0.5) / 24.0 >= span[0] and (i + 0.5) / 24.0 <= span[1]
		_canvas.draw_line(at + side * (FAR + 6.0), at + side * (FAR + (17.0 if inside and here else 12.0)), gold if inside else Color(0.5, 0.56, 0.72, 0.7), 6.0, true)
	var hand := Vector2(cos(from + TAU * now), sin(from + TAU * now))
	_canvas.draw_line(at + hand * (FAR - 15.0), at + hand * (FAR + 15.0), Color.WHITE, 4.0, true)
	if not dull:
		_text(at + Vector2(0, FAR + 38.0), item["text"], 15 if not here else 17, gold.lightened(0.2))


func _draw_near() -> void:
	var hero := game.eye().hero
	if hero.dead or game.host is Home:
		return
	var at := _screen_pos(hero.position) + Vector2(0, 30)
	for item in hero.near():
		if item.has("pips"):
			var each := clampf(84.0 / item["pips"], 5.0, 13.0)
			var left: float = at.x - (each + 3.0) * float(item["pips"]) * 0.5
			_canvas.draw_rect(Rect2(left - 4, at.y - 4, (each + 3.0) * item["pips"] + 5, 15), Color(0.01, 0.015, 0.06, 0.6))
			for i in int(item["pips"]):
				var cell := Rect2(left + i * (each + 3.0), at.y, each, 7)
				var lit: bool = i < item["value"]
				_canvas.draw_rect(cell, item["tints"][i] if lit and i < item["tints"].size() else Color(1, 1, 1, 0.14))
		elif item.has("ring"):
			_draw_gear(_screen_pos(hero.position + Vector3(0, 0.8, 0)), item)
		else:
			var bar := Rect2(at.x - 52, at.y, 104, 8)
			_canvas.draw_rect(bar.grow(3.0), Color(0.01, 0.015, 0.06, 0.8))
			if item.has("window"):
				var span: Array = item["window"]
				var here: bool = item["bar"] >= span[0] and item["bar"] <= span[1]
				_canvas.draw_rect(Rect2(bar.position + Vector2(bar.size.x * span[0], -3), Vector2(bar.size.x * (span[1] - span[0]), bar.size.y + 6)), Color(1.0, 0.92, 0.5, 1.0 if here else 0.5))
			_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(item["bar"], 0.0, 1.0), bar.size.y)), item["color"])
			_canvas.draw_rect(Rect2(bar.position + Vector2(bar.size.x * clampf(item["bar"], 0.0, 1.0) - 1.5, -4), Vector2(3, bar.size.y + 8)), Color.WHITE)
			if item.get("text", "") != "":
				_text(at + Vector2(0, 26), item["text"], 14, (item["color"] as Color).lightened(0.35))
		at.y += 20.0
	var picks := hero.choices()
	if picks.is_empty():
		return
	var middle := _screen_pos(hero.position + Vector3(0, 0.9, 0))
	for i in picks.size():
		var pick := picks[i]
		var tone: Color = pick["color"]
		var spot: Vector2 = middle + [Vector2(-132, -6), Vector2(132, -6), Vector2(0, -122)][i]
		_canvas.draw_line(middle.lerp(spot, 0.3), middle.lerp(spot, 0.7), Color(tone, 0.6), 2.0, true)
		_canvas.draw_circle(spot, 37.0, Color(0.02, 0.025, 0.08, 0.9))
		_canvas.draw_circle(spot, 33.0, Color(tone, 0.42 if pick["on"] else 0.2))
		_canvas.draw_arc(spot, 37.0, 0.0, TAU, 40, tone.lightened(0.3), 4.0 if pick["on"] else 2.0, true)
		_text(spot + Vector2(0, -2), Keys.label(pick["action"]), 15, Color(1.0, 0.95, 0.75))
		_text(spot + Vector2(0, 19), pick["name"], 20, tone.lightened(0.45))
		_text(spot + Vector2(0, 56), pick["note"], 15, Color.WHITE)
		if pick["on"]:
			_text(spot + Vector2(0, -46), "%s  이 열매를 다시" % Keys.label("skill_e"), 13, Chart.SOFT)


## 전투 시작 전 왼쪽 위 조작 안내
func _draw_guide() -> void:
	var move := "왼쪽 스틱  이동      오른쪽 스틱  바라보기" if Keys.pad else "%s %s %s %s  이동      마우스  바라보기" % ["move_up", "move_left", "move_down", "move_right"].map(func(a: String) -> String: return Keys.label(a))
	var lines: Array[String] = [move]
	lines.append_array(game.hero.guide())
	lines.append_array(["SPACE  대쉬 (잠시 무적)", "TAB  조력자 보기 (누르는 동안)", "F  상호작용      %s  일시정지" % Keys.label("pause")])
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
		if enemy.affix != null:
			var tone: Color = Affixes.ALL[enemy.affix.id]["color"]
			var long := _text(at - Vector2(0, 18), Affixes.ALL[enemy.affix.id]["name"], 18, tone.lightened(0.25), Chart.strong())
			for side: float in [-1.0, 1.0]:
				Chart.star(_canvas, at + Vector2(side * (long * 0.5 + 12.0), -24), 7.0, tone)
		if enemy is Foe and enemy.attack == Enemy.Attack.WINDUP and (enemy as Foe).current != null and (enemy as Foe).current.purple() and Lesson.purple_help:
			_text(at - Vector2(0, 26), "막을 수 없음! SPACE로 피하기", 16, Color(0.85, 0.6, 1.0))
		if not enemy.statuses.is_empty():
			_text(at + Vector2(0, 20), Status.summary(enemy), 14, Color(0.8, 0.7, 1.0))
		var marks := game.hero.mark_list(enemy)
		var mark := " ".join(marks.map(func(m: Array) -> String: return m[0]))
		var spot := at - Vector2(font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 0.5, 14 if enemy.max_armor <= 0.0 else 18)
		for item: Array in marks:
			spot.x += _text(spot, item[0], 18, item[1], null, -1) + 6.0
		if enemy.stun > 0.0:
			_text(at - Vector2(0, 8 if mark == "" else 34), "정지", 16, Color(0.6, 0.9, 1.0))
		if enemy is Leviathan and (enemy as Leviathan).exposed():
			_head_mark(_screen_pos((enemy as Leviathan).head_spot()), (enemy as Leviathan).label())
	if game.phase == Game.Phase.READY and game.host == null:
		_text(_screen_pos(Balance.DEVICE_POS + Vector3(0, 1.8, 0)), "F: 전투 시작", 22)
	for item in game.waves.pending:
		edge_arrow(item["pos"], size, Color(SpawnMark.TONE, 0.85), 10.0)
	if game.hero.away():
		edge_arrow(game.hero.away_point(), size, Color(0.9, 0.5, 1.0))


## 해룡의 머리를 감싸는 네 귀퉁이 표시: 목과 몸통이 아니라 머리를 때려야 한다
func _head_mark(at: Vector2, words: String) -> void:
	var tone := Leviathan.HOT
	var reach := 58.0 + 3.0 * sin(Time.get_ticks_msec() * 0.006)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var corner := at + Vector2(x * reach, y * reach * 0.8)
			var bend := PackedVector2Array([corner - Vector2(x * 18.0, 0), corner, corner - Vector2(0, y * 18.0)])
			_canvas.draw_polyline(bend, Color(0, 0, 0, 0.6), 7.0, true)
			_canvas.draw_polyline(bend, tone, 3.0, true)
	_text(at + Vector2(0, reach * 0.8 + 20.0), words, 15, tone)


## 동료의 이름과 체력, 쓰러진 사람의 일으키기
func _draw_party(size: Vector2) -> void:
	for who in game.seats:
		var hero := who.hero
		var tone := Portraits.color(hero.id)
		if who != game.eye():
			var at := _screen_pos(hero.position + Vector3(0, 2.1, 0))
			_text(at - Vector2(0, 9), who.name if who.name != "" else String(Texts.NAMES[hero.id]), 14, tone.lightened(0.35))
			_bar(Rect2(at - Vector2(28, 4), Vector2(56, 6)), hero.hp / hero.max_hp(), Color(0.4, 0.85, 0.5))
			edge_arrow(hero.position, size, tone, 11.0)
		if not hero.dead:
			continue
		var spot := _screen_pos(hero.position + Vector3(0, 0.5, 0))
		_canvas.draw_arc(spot, 34.0, 0.0, TAU, 48, Color(0.01, 0.015, 0.06, 0.8), 7.0, true)
		_canvas.draw_arc(spot, 34.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(who.raised / RunRules.RAISE_TIME, 0.0, 1.0), 48, Color(0.6, 1.0, 0.75), 5.0, true)
		if who == game.me:
			FallCard.watching(self, _canvas, game)
		elif not game.me.is_down() and Shapes.flat_distance(hero.position, game.me.hero.position) <= RunRules.RAISE_REACH:
			_text(spot + Vector2(0, 62), "F  누르고 있으면 내 체력을 %d 나눠 일으킵니다" % roundi(RunDirector.raise_gift(game.me, who)), 17, Color(1.0, 0.9, 0.4))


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

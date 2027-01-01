extends DepartScreen
## 보스 러시 도전: 출발 장치와 같은 화면에서 모험가를 고르되, 오른쪽에는 러시의 규칙과 만날 보스들이 보인다. 함께 떠나는 길은 파티 화면이 맡는다


func rush() -> bool:
	return true


func question() -> String:
	return "보스 러시 도전"


func _skills(here: bool) -> void:
	var tone := Portraits.color(chosen)
	var book: Dictionary = app.save.data["rush"]
	_text("보스만 차례로 만나는 도전입니다. 시작할 때, 그리고 행성 하나의 보스를 모두 쓰러뜨릴 때마다 유물 5개와 개조 부품 1개를 고릅니다.", 15, Chart.TEXT, _info)
	_text("행성마다 챌린지 보스가 하나씩 기다립니다. 이기면 유물 2개를 더 고르고, 져도 보스 러시는 이어집니다. 건너뛰어도 됩니다.", 15, Chart.SOFT, _info)
	_info.add_child(Ladder.new(book))
	var best := int(book["best"].get(chosen, 0))
	var time: float = book["clears"].get(chosen, 0.0)
	var line := "이 모험가의 기록   아직 없음"
	if time > 0.0:
		line = "이 모험가의 기록   완주, 가장 빠른 전투 시간 %s" % Rush.clock(time)
	elif best > 0:
		line = "이 모험가의 기록   보스 %d / %d" % [best, Rush._people()]
	if here:
		add_label(line, 16, tone.lightened(0.4), _info).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var heat := MetaRules.heat(app.save, true)
	var pledge := add_button("위험 항로 계약" + ("  (위험도 %d)" % heat if heat > 0 else ""), app.open_station.bind("rush_contracts", {"back": "rush"}), _foot)
	pledge.set_meta("form", true)
	pledge.add_theme_font_size_override("font_size", 15)
	if not book["recent"].is_empty():
		var old := add_button("지난 도전 다시 보기", _look_back, _foot)
		old.set_meta("form", true)
		old.add_theme_font_size_override("font_size", 15)


func _look_back() -> void:
	var screen := RushRecordScreen.new()
	screen.on_close = app.open_station.bind("rush")
	screens.open(screen)


func _show() -> void:
	super()
	_start_button.text = Words.josa("%s(으)로 도전하기" % Heroes.ALL[chosen]["name"])


func _start() -> void:
	MetaRules.pick_hero(app.save, chosen)
	app.save.write()
	app.save.rushing = true
	app.depart()


func _party() -> void:
	if chosen in _open:
		MetaRules.pick_hero(app.save, chosen)
		app.save.write()
	app.save.rushing = true
	app.open_station("party")


## 행성마다 한 줄: 보스의 얼굴들과 챌린지 보스. 아직 만나지 못한 챌린지 보스는 그림자로만 보인다
class Ladder extends Control:
	const ROW := 58.0
	var _book: Dictionary
	var _art := {}

	func _init(book: Dictionary) -> void:
		_book = book
		custom_minimum_size = Vector2(560, ROW * Regions.ALL.size())
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in Regions.ALL.size():
			var tone: Color = RegionIntro.TONES[i]
			var y := i * ROW
			draw_rect(Rect2(0, y + 2, size.x, ROW - 5), Color(tone, 0.07))
			draw_rect(Rect2(0, y + 2, 3, ROW - 5), tone)
			draw_string(Chart.strong(), Vector2(14, y + 24), Regions.ALL[i]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tone.lightened(0.35))
			var names: PackedStringArray = []
			for list: Array in Regions.ALL[i]["bosses"]:
				var title: String = Bosses.find(list[0]).get("pair", Bosses.find(list[0])["name"])
				names.append(title.trim_prefix("지즈 강습 기체 · ") + (" 기체" if title.begins_with("지즈") else ""))
			draw_string(Chart.body(), Vector2(14, y + 45), ", ".join(names), HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.58, 14, Chart.SOFT)
			var kind: String = Challengers.OF[i]
			var wins := int(_book["won"].get(kind, 0))
			var at := Vector2(size.x * 0.62, y)
			Chart.star(self, at + Vector2(4, 28), 8.0, Chart.GOLD if wins > 0 else Color(Chart.GOLD, 0.3))
			draw_string(Chart.strong(), at + Vector2(22, 24), Bosses.find(kind)["name"] if wins > 0 else "챌린지 보스  ???", HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.36, 15, Chart.TITLE if wins > 0 else Chart.DIM)
			draw_string(Chart.body(), at + Vector2(22, 45), "%d번 이김" % wins if wins > 0 else "처음 이기면 반전 물질 %d" % Rush.PAY_FIRST["antimatter"], HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.36, 13, Chart.SOFT)

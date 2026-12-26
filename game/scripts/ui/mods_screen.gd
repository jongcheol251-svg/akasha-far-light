class_name ModsScreen
extends Screen
## 지금 가진 유물과 보정 목록(I)

const GROUPS := {"pact": "브린의 계약", "relic": "유물", "upgrade": "개조 부품", "item": "생명 유지 장치", "vending": "자동 판매기에서 산 물건", "keepsake": "소지품", "form": "장비 형태",
	"recorder": "항해 기록기", "contract": "위험 항로 계약"}


var _scroll: ScrollContainer


func build() -> void:
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 18)
	box.add_child(head)
	add_label("가진 유물과 효과", 28, Chart.TITLE, head)
	add_button("능력치 (C)", _open_stats, head)
	add_button("지도 (M)", _open_map, head)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.custom_minimum_size = Vector2(760, 440)
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var mods := app.game.mods
	if app.run != null:
		_add_slots(list, mods)
	for source: String in GROUPS:
		var entries := mods.of_source(source)
		if entries.is_empty():
			continue
		add_label(GROUPS[source], 20, Chart.GOLD, list).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if source == "relic":
			_add_lines(list, entries)
		for entry in entries:
			var text := "%s  " % entry["data"]["name"]
			if source == "relic":
				text = "[%s] %s 레벨 %d  " % [Offers.RARITY_NAMES[entry["rarity"]], entry["data"]["name"], entry["level"]]
			text += Mods.describe(entry["data"], entry) if source != "pact" else Pacts.describe(entry["id"]).replace("\n", "   ")
			if entry["left"] > 0:
				text += "  (전투 %d번 남음)" % entry["left"]
			var holder: Container = list
			if source == "relic":
				holder = HBoxContainer.new()
				holder.add_theme_constant_override("separation", 12)
				list.add_child(holder)
				holder.add_child(Chart.Medal.new(entry["data"]["line"], Offers.icon(app.save.data["hero"] if app.run == null else app.run.state.hero, entry["data"])))
			var label := add_label(Words.whole(text), 17, Color.WHITE, holder)
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if list.get_child_count() == 0:
		add_label("아직 모은 유물이 없습니다.", 18, Color(0.7, 0.72, 0.78), list)
	add_button("닫기 (I)", close)


## 유물이 붙는 다섯 칸. 빈 칸도 보여 준다
func _add_slots(list: Container, mods: Mods) -> void:
	add_label("기술에 붙는 유물  (칸마다 하나)", 20, Chart.GOLD, list).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var held := {}
	for entry in mods.of_source("relic"):
		if entry["data"].get("slot", "") != "":
			held[entry["data"]["slot"]] = entry["data"]
	for slot: String in Relics.SLOTS:
		var has: bool = held.has(slot)
		var text := "%s  (%s)    %s" % [Words.turned(Relics.SLOTS[slot]), Relics.SLOT_KEYS[slot], held[slot]["name"] if has else "빈 칸"]
		add_label(text, 17, (Relics.LINES[held[slot]["line"]]["color"] as Color).lightened(0.35) if has else Chart.DIM, list).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


## 가진 계열마다 무엇을 하는 계열인지 한 줄
func _add_lines(list: Container, entries: Array[Dictionary]) -> void:
	var seen := []
	for entry in entries:
		for key: String in [entry["data"]["line"], entry["data"].get("line2", "")]:
			if key == "" or key in seen:
				continue
			seen.append(key)
			var line: Dictionary = Relics.LINES[key]
			add_label("%s:  %s" % [line["name"], line["about"]], 15, (line["color"] as Color).lightened(0.25), list).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _open_stats() -> void:
	screens.open(StatScreen.new())


func _open_map() -> void:
	screens.open(MapScreen.new())


## 위아래 키와 Tab은 단추의 포커스 이동이 먼저 가져가므로 그 전에 받는다
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"relic_list"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed(&"stats"):
		get_viewport().set_input_as_handled()
		_open_stats()
	elif event.is_action_pressed(&"map"):
		get_viewport().set_input_as_handled()
		_open_map()
	elif event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"move_down", true):
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical += 60
	elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"move_up", true):
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical -= 60

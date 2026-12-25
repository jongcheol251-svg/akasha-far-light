extends MetaScreen
## 탐사 기록: 쓰러뜨린 적과 찾은 유물


func title_text() -> String:
	return "탐사 기록"


func note_text() -> String:
	var stats: Dictionary = save.data["stats"]
	var found := Relics.ALL.keys().filter(func(id: String) -> bool: return save.data["album"]["relics"].has(id)).size()
	return "탐사 %d번 · 빛의 근원 도달 %d번 · 찾은 유물 %d / %d" % [stats["runs"], stats["wins"], found, Relics.ALL.size()]


func fill() -> void:
	for table: Array in [["만난 적", Album.FOES], ["보스", Album.BOSSES]]:
		heading(table[0])
		var hidden := 0
		for id: String in table[1]:
			var count := Album.met(save, id)
			if count > 0:
				row("%s  ·  %d번 쓰러뜨림" % [Foes.find(id)["name"], count], table[1][id], [])
			else:
				hidden += 1
		if hidden > 0:
			row("아직 쓰러뜨리지 못한 상대 %d종" % hidden, "", [], DIM)
	for line: String in Relics.LINES:
		var ids: Array = Relics.ALL.keys().filter(func(id: String) -> bool: return Relics.ALL[id]["line"] == line)
		var mine: Array = ids.filter(func(id: String) -> bool: return save.data["album"]["relics"].has(id))
		heading("%s 유물  %d / %d" % [Relics.LINES[line]["name"], mine.size(), ids.size()])
		for id: String in mine:
			row(Relics.ALL[id]["name"], Mods.describe(Relics.ALL[id], {"rarity": 0, "level": 1}), [], Relics.LINES[line]["color"])
		if mine.size() < ids.size():
			row("아직 찾지 못한 유물 %d개" % (ids.size() - mine.size()), "", [], DIM)


## 단추가 닫기 하나뿐이므로 방향키는 목록을 굴린다
func _input(event: InputEvent) -> void:
	super._input(event)
	for item: Array in [[&"ui_down", 70], [&"ui_up", -70], [&"move_down", 70], [&"move_up", -70], [&"ui_page_down", 380], [&"ui_page_up", -380]]:
		if event.is_action_pressed(item[0], true):
			get_viewport().set_input_as_handled()
			scroll.scroll_vertical += int(item[1])
			return

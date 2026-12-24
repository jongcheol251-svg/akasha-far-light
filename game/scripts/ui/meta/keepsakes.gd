extends MetaScreen
## 탐사선의 보관함과 휴식 구역의 '물건 교체'가 함께 쓴다


func title_text() -> String:
	return "물건 보관함"


func note_text() -> String:
	return "하나만 지닌다. 지닌 채 전투 %d번이면 2등급, %d번이면 3등급" % Keepsakes.RANK_BATTLES


func fill() -> void:
	var held: String = save.data["keepsake"]
	row("아무것도 지니지 않기", "", [["고르기" if held != "" else "고름", held != "", _take.bind("")]])
	for id: String in Keepsakes.ALL:
		var data: Dictionary = Keepsakes.ALL[id]
		var giver: String = Texts.NAMES[data["giver"]]
		if not save.data["keepsakes"].has(id):
			# 잠긴 단추를 두어 키보드로도 끝까지 내려 볼 수 있게 한다
			row("???", "%s에게 원두를 선물하면 얻는다" % giver, [["잠김", false, func() -> void: pass]], DIM)
			continue
		var item: Dictionary = save.data["keepsakes"][id]
		var level := int(item.get("level", 1))
		row("%s  %d등급 (전투 %d)  · %s" % [data["name"], level, int(item.get("battles", 0)), giver], Mods.describe(data, {"level": level}),
			[["지님" if held == id else "지니기", held != id, _take.bind(id)]], Color(1.0, 0.9, 0.55) if held == id else Color.WHITE)


func _take(id: String) -> void:
	MetaRules.equip_keepsake(save, id)
	if app.run != null:
		app.run.change_mods(func() -> void: Loadout.put_keepsake(save, app.run.state))
	changed()

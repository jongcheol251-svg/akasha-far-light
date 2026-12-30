extends MetaScreen
## 탐사선의 보관함과 휴식 구역의 '물건 교체'가 함께 쓴다


func title_text() -> String:
	return "소지품 보관함"


func note_text() -> String:
	return "소지품은 하나만 지닐 수 있습니다. 지닌 채로 전투를 %d번 치르면 2등급, %d번 치르면 3등급이 됩니다.%s" % (Keepsakes.RANK_BATTLES + [" 바꾸면 놓은 소지품은 이번 탐사에서 다시 지닐 수 없습니다." if app.run != null else ""])


func fill() -> void:
	var held: String = save.data["keepsake"]
	row("아무것도 지니지 않기", "", [["고르기" if held != "" else "선택함", held != "", _take.bind("")]])
	for id: String in Keepsakes.ALL:
		var data: Dictionary = Keepsakes.ALL[id]
		var giver: String = Texts.NAMES[data["giver"]]
		if not save.data["keepsakes"].has(id):
			# 잠긴 단추를 두어 키보드로도 끝까지 내려 볼 수 있게 한다
			row("???", "%s에게 원두를 선물하면 받을 수 있습니다." % giver, [["잠김", false, func() -> void: pass]], DIM, KeepsakeIcon.make(id, 52.0, true))
			continue
		var item: Dictionary = save.data["keepsakes"][id]
		var level := int(item.get("level", 1))
		row("%s  %d등급 (%s)  · %s" % [data["name"], level, MetaRules.rank_text(item), giver], Mods.describe(data, {"level": level}),
			[["지니는 중" if held == id else "이번 탐사에서 놓음" if _gone(id) else "지니기", held != id and not _gone(id), _take.bind(id)]], Chart.TITLE if held == id else Color.WHITE, KeepsakeIcon.make(id))


func _gone(id: String) -> bool:
	return app.run != null and Loadout.left_behind(app.run.state, id)


func _take(id: String) -> void:
	if _gone(id):
		return
	if app.run != null and app.run.net != null:
		app.run.net.order(["keepsake", id])
		close()
		return
	MetaRules.equip_keepsake(save, id)
	if app.run != null:
		app.run.change_mods(func() -> void: Loadout.put_keepsake(save, app.run.state))
	changed()

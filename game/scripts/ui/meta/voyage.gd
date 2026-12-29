extends MetaScreen
## 지금까지 본 이야기를 모험가마다 다시 본다

static var who: String = ""


func title_text() -> String:
	return "항로 이야기"


func note_text() -> String:
	return "이야기는 모험가마다 다릅니다. 그 모험가로 지역에 처음 닿을 때, 그리고 빛의 근원을 이기고 돌아올 때 한 편씩 이어집니다."


func fill() -> void:
	if not Heroes.ALL.has(who):
		who = save.data["hero"]
	if Voyage.seen(save):
		row("머리말  %s" % Voyage.NAME, "모두의 이야기", [["다시 보기", true, _play.bind(app, "", "")]])
	var faces := HFlowContainer.new()
	faces.add_theme_constant_override("h_separation", 8)
	faces.add_theme_constant_override("v_separation", 8)
	list.add_child(faces)
	for id: String in Heroes.ALL:
		var button := add_button("%s  %d/%d" % [Texts.NAMES[id], _count(id), Tales.KEYS.size()], func() -> void:
			who = id
			rebuild(), faces)
		button.add_theme_font_size_override("font_size", 15)
		if id == who:
			button.add_theme_color_override("font_color", Portraits.color(id).lightened(0.35))
	heading("%s의 이야기" % Heroes.ALL[who]["name"])
	var book: Dictionary = save.data["tales"].get(who, {})
	for i in Tales.KEYS.size():
		var key := Tales.KEYS[i]
		if book.has(key):
			row("%d편  %s" % [i + 1, Tales.title(who, key)], "", [["다시 보기", true, _play.bind(app, who, key)]])
		else:
			row("%d편  ???" % (i + 1), Tales.hint(key), [], DIM)


func _count(id: String) -> int:
	var book: Dictionary = save.data["tales"].get(id, {})
	return Tales.KEYS.filter(func(key: String) -> bool: return book.has(key)).size()


## 이 화면이 닫힌 뒤에도 불리므로 static
static func _play(to: App, hero: String, key: String) -> void:
	var scene := Voyage.scene() if hero == "" else TaleScreen.meet(hero, key)
	scene.on_close = to.open_station.bind("voyage", {})
	to.screens.open(scene)

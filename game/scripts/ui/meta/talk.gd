extends Screen
## 탐사선의 인물: 지난 판에 맞는 임시 대사와 선물. get_meta("info")의 who

var received: String = ""


func build() -> void:
	var who: String = get_meta("info", {}).get("who", "trader")
	var save := app.save
	add_label(Texts.NAMES[who], 28, Color(1.0, 0.9, 0.55))
	var line := Texts.pick_for(save, who)
	if received != "":
		line = Texts.THANKS[who]
	var label := add_label(line, 20)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 620
	if received != "":
		add_label("받은 물건: %s" % received, 18, Color(1.0, 0.85, 0.45))
	var bond := "" if who in Companions.WHO else "친밀도 %d   " % int(save.data["bonds"].get(who, 0))
	add_label("%s원두 %d   특급 원두 %d" % [bond, save.data["money"]["beans"], save.data["money"]["fine_beans"]],
		17, MetaScreen.DIM)
	if who in Companions.WHO:
		_companion(who)
	var money := MetaRules.gift_kind(save, who)
	var text := "더 선물할 것이 없다" if money == "" else "%s 1개 선물하기" % Save.CURRENCIES[money]
	var button := add_button(text, _gift.bind(who))
	button.disabled = money == "" or save.data["money"][money] < 1
	add_button("닫기", close)


## 호감도 단계와 그 단계에서 할 수 있는 일
func _companion(who: String) -> void:
	var save := app.save
	var level := Companions.level(save, who)
	var bar := "●".repeat(level) + "○".repeat(Companions.MAX_LEVEL - level)
	add_label("호감도 %s" % bar, 20, Color(1.0, 0.65, 0.7))
	add_label("지금: %s" % Companions.PERKS[who][level], 17, Color(0.85, 0.88, 0.95))
	if level < Companions.MAX_LEVEL:
		add_label("다음: %s" % Companions.PERKS[who][level + 1], 17, MetaScreen.DIM)
		add_label(Companions.DEEDS[who], 15, MetaScreen.DIM)
	var request: Dictionary = Companions.REQUESTS[who]
	if Companions.joined(save, who):
		add_label("모험단에 합류함 (함께 싸우는 모습은 아직 준비 중)", 17, Color(1.0, 0.85, 0.45))
	else:
		add_label("의뢰서 조건: %s %d / %d" % [request["what"], mini(Companions.counted(save, who), request["need"]), request["need"]], 17, Color(1.0, 0.85, 0.45))
		add_button("모험단 의뢰서 넣기", _story.bind(app, who, 0)).disabled = not Companions.can_request(save, who)
	if level < 4:
		return
	if who == "sirius":
		var held: String = save.data["reserve"]
		var button := add_button("예약한 물건: %s" % Shop.VENDING[held]["name"] if held != "" else "다음 판에 쓸 물건 예약하기 (부품 %d)" % Companions.RESERVE_COST, _choose_reserve.bind(app))
		button.disabled = held != "" or save.data["money"]["part"] < Companions.RESERVE_COST
	else:
		var pact: String = save.data["early_pact"]
		add_button("미리 맺은 계약: %s (바꾸기)" % Pacts.find(pact)["name"] if pact != "" else "다음 판의 계약 미리 맺기", _choose_pact.bind(app))


## 아래 함수들은 이 화면이 닫힌 뒤에도 불리므로 static이다. 고른 뒤 그 인물에게 돌아온다
static func _back(to: App, who: String) -> void:
	to.open_station("talk", {"who": who})


static func _choose_reserve(to: App) -> void:
	var ids: Array = Companions.RESERVES
	to.screens.ask({"title": "물건 예약", "body": "다음 판을 시작할 때 지니고 간다", "cancel": "돌아가기", "on_cancel": _back.bind(to, "sirius"),
		"options": ids.map(func(id: String) -> Dictionary: return {"title": Shop.VENDING[id]["name"], "note": "부품 %d" % Companions.RESERVE_COST, "text": Shop.VENDING[id]["desc"]}),
		"on_pick": func(i: int) -> void:
			Companions.reserve(to.save, ids[i])
			to.save.write()
			_back(to, "sirius")})


static func _choose_pact(to: App) -> void:
	var ids := Companions.early_pacts(to.save)
	to.save.write()
	var options: Array = ids.map(Pacts.card)
	options.append({"title": "맺지 않는다", "note": "취소", "text": "가시 정원에서 다시 고를 수 있다"})
	to.screens.ask({"title": "미리 맺는 계약", "body": "다음 판을 계약한 채 시작한다. 그 판에는 가시 정원이 나오지 않는다", "cancel": "돌아가기", "on_cancel": _back.bind(to, "bryn"), "options": options,
		"on_pick": func(i: int) -> void:
			Companions.set_early(to.save, ids[i] if i < ids.size() else "")
			to.save.write()
			_back(to, "bryn")})


static func _story(to: App, who: String, page: int) -> void:
	var pages: Array = Texts.JOIN[who]
	var last := page == pages.size() - 1
	to.screens.ask({"title": Texts.NAMES[who], "body": pages[page], "options": [{"title": "함께 간다" if last else "계속"}], "on_pick": func(_i: int) -> void:
		if not last:
			_story(to, who, page + 1)
			return
		Companions.join(to.save, who)
		to.save.write()
		_back(to, who)})


func _gift(who: String) -> void:
	var save := app.save
	var item := MetaRules.next_keepsake(save, who)
	if not MetaRules.gift(save, who):
		return
	save.write()
	received = Keepsakes.ALL[item]["name"] if item != "" else ""
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	buttons.clear()
	build()
	focus_first()

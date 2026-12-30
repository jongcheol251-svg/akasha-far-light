extends Screen
## 탐사선의 인물: 지난 판에 맞는 임시 대사와 선물. get_meta("info")의 who

var received: String = ""
## 방금 받은 소지품
var gift: String = ""
## 방금 조력자로 고정했다
var promised: bool = false


func build() -> void:
	var who: String = get_meta("info", {}).get("who", "trader")
	var save := app.save
	var line := Texts.pick_for(save, who)
	var mood := Texts.mood_for(save, who)
	if received != "":
		line = Texts.THANKS[who]
		mood = Texts.THANKS_MOODS.get(who, "neutral")
	if promised:
		line = Texts.PINNED[who]
		mood = Texts.PINNED_MOODS.get(who, "happy")
	speak(who, mood, Texts.NAMES[who], line)
	if received != "":
		var got := HBoxContainer.new()
		got.add_theme_constant_override("separation", 12)
		box.add_child(got)
		got.add_child(KeepsakeIcon.make(gift, 64.0))
		add_label("받은 선물: %s" % received, 18, Color(1.0, 0.85, 0.45), got).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_label("원두 %d   특급 원두 %d" % [save.data["money"]["beans"], save.data["money"]["fine_beans"]],
		17, MetaScreen.DIM)
	if Companions.AIDS.has(who):
		_bond(who)
	_pin_button(who)
	if who in Companions.WHO:
		_companion(who)
	elif Companions.REQUESTS.has(who):
		_request(who)
	var money := MetaRules.gift_kind(save, who)
	var text := "선물은 모두 전했습니다" if money == "" else "%s 1개 선물하기" % Save.CURRENCIES[money]
	var button := add_button(text, _gift.bind(who))
	button.disabled = money == "" or save.data["money"][money] < 1
	if Companions.AIDS.has(who):
		add_button("특급 원두 1개 선물하기 (호감도 점수 +%d)" % MetaRules.FINE_GIFT, _gift.bind(who, true)).disabled = not MetaRules.can_gift_fine(save, who) or save.data["money"]["fine_beans"] < 1
	add_button("닫기", close)
	for child in box.get_children():
		if child is Label:
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


## 아홉 명 모두에게 있는 호감도: 무엇을 하면 오르고, 다음에 무엇이 열리는가
func _bond(who: String) -> void:
	var level := Companions.level(app.save, who)
	add_label("호감도 %s" % ("●".repeat(level) + "○".repeat(Companions.MAX_LEVEL - level)), 20, Color(1.0, 0.65, 0.7))
	if level >= 2:
		add_label("영구 지원 '%s': %s" % [Companions.AIDS[who]["name"], Companions.aid_text(who, level)], 16, Chart.SOFT)
	if level < Companions.MAX_LEVEL:
		add_label("다음(점수 %d / %d): %s" % [Companions.points(app.save, who), Companions.STEPS[level], Companions.opened(who, level + 1)], 16, MetaScreen.DIM)
		add_label("선물하거나, 탐사에서 %s의 유물을 고르면 호감도가 오릅니다." % Texts.NAMES[who], 15, MetaScreen.DIM)


## 탐사선에 있는 사람 한 명을 다음 탐사의 조력자로 고정한다. 바꾸거나 풀 때까지 이어진다
func _pin_button(who: String) -> void:
	var save := app.save
	if not Companions.AIDS.has(who) or who != "lisha" and not Companions.joined(save, who):
		return
	var now := Companions.pinned(save)
	var text := "다음 탐사의 조력자로 고정하기"
	if not Companions.can_pin(save, who):
		text += " (호감도 %d부터)" % Companions.PIN_LEVEL
	elif now == who:
		text = "조력자 고정 풀기"
	elif now != "":
		text += " (지금은 %s)" % Texts.NAMES[now]
	if now == who:
		add_label("다음 탐사의 조력자로 고정했습니다. 풀거나 다른 사람으로 바꿀 때까지 반드시 나오고, 유물도 더 자주 보입니다.", 16, Color(1.0, 0.85, 0.45))
	if app.link != null and app.link.together() and not app.link.hosting:
		var host := app.helper_pinned()
		add_label("함께할 때는 방장이 고정한 조력자와 갑니다. " + ("지금은 %s입니다." % Texts.NAMES[host] if host != "" else "지금은 방장이 고정한 사람이 없습니다."), 15, MetaScreen.DIM)
	add_button(text, _pin.bind(who)).disabled = not Companions.can_pin(save, who)


func _pin(who: String) -> void:
	if not Companions.pin(app.save, who):
		return
	app.save.write()
	received = ""
	promised = Companions.pinned(app.save) == who
	clear()
	build()
	focus_first()


## 호감도에 따라 상점과 계약에서 할 수 있는 일
func _companion(who: String) -> void:
	var save := app.save
	var level := Companions.perk(save, who)
	add_label("지금: %s" % Companions.PERKS[who][level], 17, Chart.SOFT)
	if level < Companions.PERKS[who].size() - 1:
		add_label("다음: %s" % Companions.PERKS[who][level + 1], 17, MetaScreen.DIM)
		add_label(Companions.DEEDS[who], 15, MetaScreen.DIM)
	_request(who)
	if level < 4:
		return
	if who == "sirius":
		var held: String = save.data["reserve"]
		var button := add_button("예약한 물건: %s" % Shop.VENDING[held]["name"] if held != "" else "다음 탐사에 쓸 물건 예약하기 (부품 %d)" % Companions.RESERVE_COST, _choose_reserve.bind(app))
		button.disabled = held != "" or save.data["money"]["part"] < Companions.RESERVE_COST
	else:
		var pact: String = save.data["early_pact"]
		add_button("미리 맺은 계약: %s (바꾸기)" % Pacts.find(pact)["name"] if pact != "" else "다음 탐사의 계약 미리 맺기", _choose_pact.bind(app))


## 의뢰서를 넣을 조건과 단추
func _request(who: String) -> void:
	var save := app.save
	var request: Dictionary = Companions.REQUESTS[who]
	if Companions.joined(save, who):
		add_label("모험단에 합류했습니다.", 17, Color(1.0, 0.85, 0.45))
	else:
		add_label("의뢰서를 넣으려면: %s %d / %d" % [request["what"], mini(Companions.counted(save, who), request["need"]), request["need"]], 17, Color(1.0, 0.85, 0.45))
		add_button("모험단 의뢰서 넣기", _story.bind(app, who)).disabled = not Companions.can_request(save, who)


## 아래 함수들은 이 화면이 닫힌 뒤에도 불리므로 static이다. 고른 뒤 그 인물에게 돌아온다
static func _back(to: App, who: String) -> void:
	to.open_station("talk", {"who": who})


static func _choose_reserve(to: App) -> void:
	var ids: Array = Companions.RESERVES
	to.screens.ask({"title": "물건 예약", "body": "예약한 물건은 다음 탐사를 시작할 때 받습니다.", "cancel": "돌아가기", "on_cancel": _back.bind(to, "sirius"),
		"options": ids.map(func(id: String) -> Dictionary: return {"title": Shop.VENDING[id]["name"], "note": "부품 %d" % Companions.RESERVE_COST, "text": Mods.fill(Shop.VENDING[id]["desc"])}),
		"on_pick": func(i: int) -> void:
			Companions.reserve(to.save, ids[i])
			to.save.write()
			_back(to, "sirius")})


static func _choose_pact(to: App) -> void:
	var ids := Companions.early_pacts(to.save)
	to.save.write()
	var options: Array = ids.map(Pacts.card)
	options.append({"title": "맺지 않기", "note": "취소", "text": "가시 정원에서 다시 고를 수 있습니다."})
	to.screens.ask({"title": "미리 맺는 계약", "body": "계약을 맺은 채로 다음 탐사를 시작합니다. 그 탐사에서는 가시 정원이 나타나지 않습니다.", "cancel": "돌아가기", "on_cancel": _back.bind(to, "bryn"), "options": options,
		"on_pick": func(i: int) -> void:
			Companions.set_early(to.save, ids[i] if i < ids.size() else "")
			to.save.write()
			_back(to, "bryn")})


static func _story(to: App, who: String) -> void:
	Texts.pages(who, Texts.JOIN[who], Texts.JOIN_MOODS.get(who, []), func() -> void:
		Companions.join(to.save, who)
		to.save.write()
		_back(to, who), to.screens.ask, "함께 가기")


func _gift(who: String, fine: bool = false) -> void:
	var save := app.save
	var item := MetaRules.next_keepsake(save, who) if not fine else ""
	if not MetaRules.gift(save, who, fine):
		return
	save.write()
	promised = false
	received = Keepsakes.ALL[item]["name"] if item != "" else ""
	gift = item
	clear()
	build()
	focus_first()

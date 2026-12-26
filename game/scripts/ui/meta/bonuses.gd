extends MetaScreen
## 탐사단 현황판: 동료와 시설, 기록기, 훈장, 소지품에서 얻는 것을 한곳에 모아 본다. 고치는 곳은 저마다의 시설이다


func title_text() -> String:
	return "탐사단 현황판"


func note_text() -> String:
	return "지금 출발하면 듣는 것을 모두 모았습니다. 모험가: %s     위험도 %d" % [Heroes.ALL[who()]["name"], MetaRules.heat(save)]


func who() -> String:
	return app.link.hero() if app.link != null and app.link.together() else String(save.data["hero"])


func fill() -> void:
	heading("동료의 영구 지원")
	var quiet: PackedStringArray = []
	for id: String in Companions.AIDS:
		var level := Companions.level(save, id)
		if level < 2:
			quiet.append("%s %d" % [Texts.NAMES[id], level])
			continue
		_line("%s   호감도 %d%s" % [Texts.NAMES[id], level, " (최대)" if level >= Companions.MAX_LEVEL else ""], Companions.aid_text(id, level), Portraits.color(id).lightened(0.25))
	if not quiet.is_empty():
		_line("호감도 2부터 지원을 받습니다", "아직: " + ", ".join(quiet), DIM)
	for id: String in Companions.WHO:
		_line("%s의 혜택" % Texts.NAMES[id], Companions.PERKS[id][Companions.perk(save, id)], Portraits.color(id).lightened(0.25))
	heading("장비와 소지품")
	var form := MetaRules.form_of(save, who())
	_line("장비 형태 '%s'   %d단계" % [Heroes.FORMS[form]["name"], MetaRules.form_level(save, form)], Mods.describe(Heroes.FORMS[form], {"level": maxi(MetaRules.form_level(save, form), 1)}))
	var held: String = save.data["keepsake"]
	if Keepsakes.ALL.has(held):
		var level := int(save.data["keepsakes"].get(held, {}).get("level", 1))
		_line("소지품 '%s'   %d등급" % [Keepsakes.ALL[held]["name"], level], Mods.describe(Keepsakes.ALL[held], {"level": level}))
	else:
		_line("소지품", "지닌 것이 없습니다.", DIM)
	for kind: String in ["brew", "kit"]:
		var id: String = save.data["cafe"].get(kind, "")
		if Cafe.table(kind).has(id):
			_line(Cafe.table(kind)[id]["name"] + "   이번 탐사에만", Mods.fill(Cafe.table(kind)[id]["desc"]))
	heading("항해 기록기")
	var found := false
	for id: String in RecorderData.ALL:
		var level := int(save.data["recorder"].get(id, 0))
		if level > 0 and Loadout.is_on(save, id):
			found = true
			_line("%s   %d단계" % [RecorderData.ALL[id]["name"], level], Mods.describe(RecorderData.ALL[id], {"level": level}))
	if not found:
		_line("켠 기록이 없습니다", "기록 조각으로 항해 기록기를 채울 수 있습니다.", DIM)
	heading("탐사선 공사")
	for id: String in Works.ALL:
		if Works.owned(save, id):
			_line(Works.ALL[id]["name"], Works.ALL[id]["desc"])
	heading("훈장의 강화")
	var perks := Honors.ALL.keys().filter(func(id: String) -> bool: return Honors.ALL[id]["kind"] == "perk" and Honors.has(save, id))
	for id: String in perks:
		_line(Honors.ALL[id]["name"], Honors.ALL[id]["desc"], Chart.TITLE)
	if perks.is_empty():
		_line("아직 없습니다", "위험 항로 계약을 맺고 빛의 근원에 도달하면 받습니다.", DIM)


## 단추가 없는 한 줄
func _line(title: String, detail: String, color: Color = Color.WHITE) -> void:
	row(title, detail, [], color)


## 고를 것이 없으니 방향키와 휠로 굴린다
func _process(delta: float) -> void:
	super(delta)
	var way := Input.get_axis(&"ui_up", &"ui_down")
	if way != 0.0:
		scroll.scroll_vertical += int(way * delta * 900.0)

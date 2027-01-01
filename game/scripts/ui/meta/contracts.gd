extends MetaScreen
## 위험 항로 계약: 위에는 훈장까지의 길, 왼쪽에는 계약, 오른쪽에는 이 위험도로 받는 것. 함께할 때는 방장만 고칠 수 있고 일행에게는 방장이 고른 그대로 보인다.
## 보통 탐사와 보스 러시는 계약도 훈장도 기록도 따로다. 혼자일 때는 아래의 단추로 오가고, 함께할 때는 방의 모드를 따른다

const LEFT := 660.0
const RIGHT := 400.0

var _shown: int = -1
var _rush: bool = false
var _side_list: ScrollContainer


func lists() -> Array[ScrollContainer]:
	return [scroll, _side_list]


## 함께할 때 손님인가
func guest() -> bool:
	return app.link != null and app.link.together() and not app.link.hosting


func together() -> bool:
	return app.link != null and app.link.together()


func rush() -> bool:
	return Contracts.is_rush(app.link.party.contracts) if together() else _rush


func picked() -> Dictionary:
	return app.link.party.contracts if guest() else save.data["rush_contracts" if rush() else "contracts"]


func title_text() -> String:
	return "보스 러시의 위험 항로 계약" if rush() else "위험 항로 계약"


func note_text() -> String:
	if guest():
		return "함께할 때는 방장의 계약을 따릅니다. 방장이 고치면 여기에도 곧바로 보입니다."
	if not MetaRules.contracts_open(save, rush()):
		return "보스 러시를 한 번 완주하면 열립니다." if rush() else "빛의 근원에 한 번 도달하면 열립니다."
	return ("위험도를 올린 채 보스 러시를 완주하면 보스 러시의 훈장을 받습니다. 보통 탐사의 계약이나 훈장과는 따로 셉니다." if rush() else "위험도를 올린 채 빛의 근원에 도달하면 훈장을 받습니다. 훈장은 한 번 받으면 언제까지나 남습니다.") + (" 고친 계약은 일행 모두에게 적용됩니다." if app.link != null and app.link.together() else "")


func build() -> void:
	if app.link != null and not app.link.changed.is_connected(_follow):
		app.link.changed.connect(_follow)
	if _shown == -1:
		var info: Dictionary = get_meta("info", {})
		_rush = info.get("rush", false)
		if info.has("back"):
			on_close = app.open_station.bind(info["back"])
	_shown = _mark()
	add_title(title_text())
	fold(add_label(note_text(), 16, Chart.SOFT), WIDTH)
	box.add_child(Road.new(save, Contracts.heat_of(picked()), rush()))
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 24)
	box.add_child(sides)
	scroll = _column(sides, LEFT)
	list = scroll.get_child(0)
	_contracts()
	_side_list = _column(sides, RIGHT)
	list = _side_list.get_child(0)
	_prizes()
	list = scroll.get_child(0)
	var last := HBoxContainer.new()
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override("separation", 14)
	box.add_child(last)
	if not together():
		add_button("보통 탐사의 계약 보기" if rush() else "보스 러시의 계약 보기", _turn, last)
	add_button("닫기", close, last)


func _turn() -> void:
	_rush = not _rush
	rebuild()


func _mark() -> int:
	return hash([rush(), picked()])


func _column(parent: Container, wide: float) -> ScrollContainer:
	var out := ScrollContainer.new()
	out.custom_minimum_size = Vector2(wide, 350)
	out.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	out.follow_focus = true
	parent.add_child(out)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 8)
	out.add_child(inner)
	return out


func _contracts() -> void:
	var open := MetaRules.contracts_open(save, rush()) and not guest()
	for id: String in Contracts.table(rush()):
		var data: Dictionary = Contracts.every()[id]
		var steps: Array = data["heat"]
		var level := int(picked().get(id, 0))
		var top := steps.size() if guest() else MetaRules.contract_max(save, id)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		list.add_child(line)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_theme_constant_override("separation", 1)
		line.add_child(texts)
		var tone := Color(1.0, 0.62, 0.55) if level > 0 else Color.WHITE
		var head := add_label("%s   %s" % [data["name"], "◆".repeat(level) + "◇".repeat(steps.size() - level)], 18, tone, texts)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var detail := Mods.describe(data, {"level": maxi(level, 1)})
		if top < steps.size():
			detail += "  마지막 단계는 탐사선 공사를 마쳐야 열립니다."
		var body := add_label(detail, 15, Chart.SOFT if level > 0 else DIM, texts)
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if guest():
			continue
		for item: Array in [["−", open and level > 0, level - 1, ""], ["+", open and level < top, level + 1, "+%d" % steps[level] if level < steps.size() else ""]]:
			var button := add_button(("%s 위험도 %s" % [item[0], item[3]]) if item[3] != "" else item[0], _change.bind(id, item[2]), line)
			button.disabled = not item[1]
			button.add_theme_font_size_override("font_size", 16)
			button.custom_minimum_size = Vector2(52 if item[0] == "−" else 122, 0)
			button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## 오른쪽: 이 위험도에서 받는 것, 가진 훈장, 꾸미기 고르기
func _prizes() -> void:
	var heat := Contracts.heat_of(picked())
	var hero := app.link.hero() if together() else String(save.data["hero"])
	heading("위험도 %d에서 받는 것" % heat)
	if rush():
		_rush_pay(heat, hero)
	else:
		_boss_pay(heat, hero)
	_medals()


## 보스 러시: 보스마다의 재화가 늘고, 이 모험가의 기록을 높인 만큼 반전 물질을 받는다
func _rush_pay(heat: int, hero: String) -> void:
	_small("보스마다 받는 기록 조각과 개조 부품   +%d%%" % roundi(heat * Rush.PAY_HEAT * 100.0), Chart.TEXT if heat > 0 else DIM)
	var risen := Rush.raise_pay(save, hero, heat)
	_small("이 위험도로 완주   반전 물질 %d" % risen, Chart.TEXT if risen > 0 else DIM)
	var best := MetaRules.rush_best(save, hero)
	_small("반전 물질은 모험가마다 자기 기록을 1 높일 때마다 1개씩, 위험도 %d까지 받습니다. 지금 모험가: %s (%s)" % [Rush.PAY_TOP, Heroes.ALL[hero]["name"], "아직 완주하지 못함" if best < 0 else "기록 %d" % best], DIM)


## 보통 탐사: 이 위험도에서 지역 보스가 주는 첫 보상
func _boss_pay(heat: int, hero: String) -> void:
	for region in Regions.ALL.size():
		var data: Dictionary = Regions.ALL[region]
		if not data.has("boss_first"):
			continue
		var done: bool = save.data["boss_first"].has("%s:%d:%d" % [hero, region, heat])
		var text := "%s의 보스   %s 1" % [data["name"], Save.CURRENCIES[data["boss_first"]]]
		if heat > 20:
			text = "%s의 보스   기록 조각 %d" % [data["name"], data["boss_shard"]]
		_small(text + ("   받음" if done and heat <= 20 else ""), DIM if done or heat > 20 else Chart.TEXT)
	_small("귀한 재화는 모험가와 위험도마다 한 번씩, 위험도 20까지 받습니다. 지금 모험가: %s" % Heroes.ALL[hero]["name"], DIM)


func _medals() -> void:
	heading("보스 러시의 훈장" if rush() else "훈장")
	for id: String in Honors.table(rush()):
		var data: Dictionary = Honors.find(id)
		var have := Honors.has(save, id)
		_small("%s 위험도 %d  %s  (%s)" % ["★" if have else "☆", data["need"], data["name"], Honors.KINDS[data["kind"]]], Chart.TITLE if have else Chart.SOFT)
		_small("      " + data["desc"], DIM)
	for kind: String in ["trail", "ring"]:
		var own := Honors.own(save, kind)
		if own.is_empty():
			continue
		heading("항적 고르기" if kind == "trail" else "발밑의 문양 고르기")
		var now: String = save.data["looks"].get(kind, "")
		for id: String in [""] + own:
			var button := add_button(("● " if id == now else "    ") + (Honors.find(id)["name"] if id != "" else "쓰지 않기"), _wear.bind(kind, id), list)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.add_theme_font_size_override("font_size", 16)


func _small(text: String, color: Color) -> void:
	var label := add_label(text, 15, color, list)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = RIGHT - 20.0


func _wear(kind: String, id: String) -> void:
	Honors.wear(save, kind, id)
	changed()


func _change(id: String, level: int) -> void:
	MetaRules.set_contract(save, id, level)
	changed()


## 방장이 고쳤거나 방의 상태가 바뀌었다
func _follow() -> void:
	if is_inside_tree() and _mark() != _shown:
		rebuild()


## 훈장까지의 길: 0에서 마지막 훈장까지의 항로 위에 훈장을 별로 놓고, 지금 위험도와 지금까지의 기록을 표시한다
class Road extends Control:
	var top: float
	var save: Save
	var heat: int
	var rush: bool

	func _init(owner_save: Save, now: int, on_rush: bool) -> void:
		save = owner_save
		heat = now
		rush = on_rush
		top = float(Honors.find(Honors.table(rush).keys()[-1])["need"])
		custom_minimum_size = Vector2(MetaScreen.WIDTH, 92)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _x(value: float) -> float:
		return 40.0 + (size.x - 80.0) * clampf(value / top, 0.0, 1.0)

	func _draw() -> void:
		var y := 50.0
		var best := Honors.best(save, rush)
		draw_line(Vector2(_x(0), y), Vector2(_x(top), y), Color(Chart.SOFT, 0.35), 3.0, true)
		draw_line(Vector2(_x(0), y), Vector2(_x(best), y), Chart.GOLD, 4.0, true)
		if heat > 0:
			draw_line(Vector2(_x(0), y + 7.0), Vector2(_x(heat), y + 7.0), Color(1.0, 0.42, 0.36), 3.0, true)
		var font := Chart.body()
		var coming := Honors.next(save, rush)
		for id: String in Honors.table(rush):
			var need: int = Honors.find(id)["need"]
			var have := Honors.has(save, id)
			var at := Vector2(_x(need), y)
			var perk: bool = Honors.find(id)["kind"] == "perk"
			var tone := Chart.GOLD if have else (Color(1.0, 0.62, 0.55) if need <= heat else Color(0.45, 0.5, 0.7))
			draw_circle(at, 13.0, Color(0.03, 0.045, 0.14))
			if perk:
				Chart.star(self, at, 15.0, tone)
			else:
				draw_arc(at, 9.0, 0.0, TAU, 32, tone, 3.0, true)
			draw_string(font, at + Vector2(-20, 34), str(need), HORIZONTAL_ALIGNMENT_CENTER, 40, 15, tone)
			if id == coming:
				var text := "다음 훈장: %s" % Honors.find(id)["name"]
				var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
				draw_string(font, Vector2(clampf(at.x - wide * 0.5, 0.0, size.x - wide), y - 24.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Chart.TITLE)
		var mark := "지금 위험도 %d / %d     최고 기록 %d" % [heat, Contracts.max_heat(rush), best]
		draw_string(Chart.serif(), Vector2(0, y - 24.0) if coming == "" or int(Honors.find(coming)["need"]) > top * 0.4 else Vector2(size.x - 330.0, y - 24.0), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.7, 0.62) if heat > 0 else Chart.SOFT)

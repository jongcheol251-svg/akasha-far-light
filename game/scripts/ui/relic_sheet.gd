class_name RelicSheet
extends VBoxContainer
## 고른 유물, 공명, 각성을 풀어 적는 자리. 도감과 유물 현황이 함께 쓴다

const WIDTH := 404.0
const INK := Color(0.93, 0.94, 0.99)

## 지금 적혀 있는 효과 설명. SHIFT 상세보기가 여기서 용어를 찾는다
var told: String = ""


func _init() -> void:
	custom_minimum_size.x = WIDTH
	add_theme_constant_override("separation", 6)


func clear() -> void:
	told = ""
	for child in get_children():
		remove_child(child)
		child.queue_free()


func say(text: String, size_value: int = 16, color: Color = INK, parent: Container = null) -> Label:
	var label := Label.new()
	label.text = Words.whole(Keys.say(Words.josa(text)))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", size_value)
	label.add_theme_color_override("font_color", color)
	if size_value >= 20:
		label.add_theme_font_override("font", Chart.serif())
	(parent if parent != null else self).add_child(label)
	return label


## 효과 설명. 버프와 디버프의 이름에 색이 들어간다
func tell(text: String, size_value: int = 16, color: Color = INK, parent: Container = null) -> void:
	(parent if parent != null else self).add_child(Chart.rich(Keys.say(Words.josa(text)), size_value, color))
	if Words.notes(told).is_empty() and not Words.notes(text).is_empty():
		say(TermBox.HINT, 13, Chart.DIM, parent)
	told += text + "\n"


## 작은 제목: 별 하나와 금빛 글
func head(text: String) -> void:
	say("✦ " + text, 14, Chart.GOLD).add_theme_font_override("font", Chart.strong())


## 유물의 갈래 한 줄: 누구의 것, 어디에 붙는가
static func about(data: Dictionary) -> String:
	var out: String = Relics.LINES[data["line"]]["name"]
	if data.has("line2"):
		out = "%s + %s의 유물 · 융합" % [Relics.short(data["line"]), Relics.short(data["line2"])]
	elif data.get("tier", 1) >= 3:
		out += " · 전설"
	if data.get("slot", "") != "":
		return out + " · %s (%s)" % [Words.turned(Relics.SLOTS[data["slot"]]), Relics.SLOT_KEYS[data["slot"]]]
	return out + " · " + Offers.MARKS[Offers.mark(data)]


## 등급마다 효과가 달라지는 유물인가
static func graded(data: Dictionary) -> bool:
	if data.get("tier", 1) >= 3 or not data.get("pickable", true):
		return false
	return Mods.describe(data, {"rarity": 0, "level": 1}) != Mods.describe(data, {"rarity": 2, "level": 1})


## 얻는 방법. save가 있으면 지금의 호감도까지 적는다
static func how(id: String, save: Save) -> PackedStringArray:
	var out: PackedStringArray = []
	var data: Dictionary = Relics.ALL[id]
	var line: String = data["line"]
	if line == "far":
		if data.get("needs_blessing", false):
			out.append("먼 빛의 축복을 이미 하나 가지고 있을 때, 저주의 짝으로 나옵니다.")
		elif data.get("pickable", true):
			out.append("공간의 균열 너머에서 고릅니다. 정해진 만큼 전투를 견디면 축복으로 바뀝니다.")
		else:
			out.append("먼 빛의 저주를 끝까지 견디면 축복으로 남습니다.")
		return out
	if data.has("line2"):
		out.append("아래 조건을 갖추면 %s 또는 %s의 유물을 고를 때 섞여 나옵니다." % [Relics.short(line), Relics.short(data["line2"])])
	elif data.get("tier", 1) >= 3:
		out.append("아래 조건을 갖추면 %s의 유물을 고를 때 섞여 나옵니다." % Relics.short(line))
	else:
		out.append("%s의 유물이 걸린 구역을 지나면 고를 수 있습니다." % Relics.short(line))
	for group: Array in data.get("needs", []):
		out.append("· " + group_text(group))
	if Relics.LOCKS.has(id):
		var who: String = Relics.LINES[line]["who"]
		var need: int = Relics.LOCKS[id]
		var now := Companions.level(save, who) if save != null else need
		out.append("· %s의 호감도 %d부터" % [Texts.NAMES[who], need] + (" (지금 %d)" % now if now < need else ""))
	if data.has("heroes"):
		out.append("· %s의 탐사에서만" % ", ".join((data["heroes"] as Array).map(func(who: String) -> String: return Texts.NAMES[who])))
	return out


## 묶음 하나를 말로. 한 사람의 기술 유물 다섯이 모두 들어 있으면 이름을 늘어놓지 않는다
static func group_text(group: Array) -> String:
	if group == Relics.CALLS:
		return "지원 요청(R)에 붙는 유물 하나"
	var line: String = Relics.ALL[group[0]]["line"]
	if group.size() >= 5 and group.all(func(id: String) -> bool: return Relics.ALL[id]["line"] == line and Relics.ALL[id].get("slot", "") != ""):
		return "%s의 기술에 붙는 유물 하나" % Relics.short(line)
	var names := group.map(func(id: String) -> String: return "'%s'" % Relics.ALL[id]["name"])
	return names[0] if names.size() == 1 else ", ".join(names) + " 가운데 하나"


## 한 사람의 조력 단계를 아래에서 위로 오르는 차례대로. running이면 held로 지금 켜진 단계를 밝힌다
func ladder(line: String, held: Array, running: bool) -> void:
	var tone: Color = Relics.LINES[line]["color"]
	var on := Links.active(held)
	var count := Links.count_of(held, line)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	add_child(top)
	var emblem := Links.art("awaken", line)
	if emblem != "":
		var picture := TextureRect.new()
		picture.texture = Chart.art_of(emblem)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.custom_minimum_size = Vector2(48, 48)
		top.add_child(picture)
	var naming := say("%s의 조력%s" % [Relics.short(line), "  유물 %d개" % count if running else ""], 18, tone.lightened(0.45), top)
	naming.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	naming.add_theme_font_override("font", Chart.strong())
	for step: Array in Links.ladder(line):
		var data := Links.find(step[1], step[2])
		var lit := [step[1], step[2]] in on
		var ink := Chart.GOLD if step[1] == "zenith" else tone
		var card := PanelContainer.new()
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(ink.darkened(0.72), 0.55 if lit else 0.22)
		plate.border_color = Color(ink, 0.95 if lit else 0.25)
		plate.border_width_left = 5 if lit else 2
		plate.set_content_margin_all(7)
		plate.content_margin_top = 4
		plate.content_margin_bottom = 5
		card.add_theme_stylebox_override("panel", plate)
		add_child(card)
		var inside := VBoxContainer.new()
		inside.add_theme_constant_override("separation", 1)
		card.add_child(inside)
		var words := "유물 %d개" % step[0]
		if step[1] != "step":
			words += "  %s '%s'" % [Links.kind_of(step[1]), data["name"]]
		say(words + ("  켜짐" if lit else ""), 14, ink.lightened(0.45) if lit or step[1] != "step" else Chart.SOFT, inside).add_theme_font_override("font", Chart.strong())
		tell(Mods.describe(data, {"data": data, "level": 1}), 14, INK if lit or not running else Chart.DIM, inside)
	var foot := "앞 단계의 효과는 다음 단계가 열려도 남습니다. 융합 유물은 두 사람 모두에게 셉니다. 한 탐사에 두 사람까지 각성하고, 각성한 사람만 그다음 단계로 갑니다."
	if running and not line in Links.awake(held) and Links.awake(held).size() >= Links.MOST_AWAKE:
		foot = "이번 탐사에는 두 사람이 이미 각성해서, 각성부터는 열리지 않습니다."
	say(foot, 12, Chart.DIM)


## 공명 하나. held는 지금 가진 유물(도감에서는 비운다), known이 아니면 이름과 효과를 감춘다
func link(source: String, id: String, hero: String, held: Array, known: bool, lit: bool, mods: Mods = null) -> void:
	if source != "resonance":
		ladder(id.get_slice("_", 0), held, mods != null)
		return
	var data := Links.find(source, id)
	var tone := Links.color(data)
	var card := PanelContainer.new()
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(tone.darkened(0.72), 0.55 if lit else 0.3)
	plate.border_color = Color(tone, 0.9 if lit else 0.3)
	plate.border_width_left = 3
	plate.set_content_margin_all(9)
	plate.content_margin_top = 6
	plate.content_margin_bottom = 7
	card.add_theme_stylebox_override("panel", plate)
	add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 3)
	card.add_child(inside)
	var title := "공명 '%s'" % data["name"] if known else "아직 켜 보지 못한 공명"
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	inside.add_child(top)
	var emblem := Links.art(source, id)
	if emblem != "":
		var picture := TextureRect.new()
		picture.texture = Chart.art_of(emblem)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.custom_minimum_size = Vector2(48, 48)
		picture.modulate = Color.WHITE if known else Color(0.3, 0.32, 0.45, 0.8)
		top.add_child(picture)
	var naming := say(title + ("  켜짐" if lit else ""), 16, tone.lightened(0.45) if known else Chart.DIM, top)
	naming.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	naming.add_theme_font_override("font", Chart.strong())
	if known:
		tell(Mods.describe(data, {"data": data, "level": 1}), 14, INK, inside)
	else:
		say("한 번 켜면 이름과 효과가 적힙니다.", 13, Chart.DIM, inside)
	for i in 2:
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 5)
		row.add_theme_constant_override("v_separation", 1)
		inside.add_child(row)
		for one: String in data["needs"][i]:
			var has := one in held
			var mark := Chart.Medal.new(Relics.ALL[one]["line"], Offers.icon(hero, Relics.ALL[one]), 24.0)
			mark.modulate = Color.WHITE if has or held.is_empty() else Color(0.6, 0.6, 0.7)
			row.add_child(mark)
			var word := Label.new()
			word.text = Relics.ALL[one]["name"]
			word.add_theme_font_size_override("font_size", 13)
			word.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7) if has else Chart.SOFT)
			row.add_child(word)
	if held.is_empty():
		say("위아래 줄에서 하나씩 모으면 켜집니다.", 12, Chart.DIM, inside)

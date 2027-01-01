class_name StatScreen
extends Screen
## 능력치(C): 유물, 개조, 장비 형태, 계약이 올리고 내린 수치를 한자리에 모아 보여 준다.
## 모험가마다의 균형 배율은 빼고, 얻은 것이 바꾼 만큼만 적는다

## 수치 이름 → [화면의 이름, 단위, 좋은 쪽(1 높을수록, -1 낮을수록, 0 상관없음)]
## 단위: x는 배율, p는 더하는 값이 백분율, n은 더하는 값이 개수나 크기
const NAMES := {
	"max_hp": ["최대 체력", "n", 1], "max_over": ["보호막의 한도", "n", 1], "move_speed": ["이동 속도", "x", 1], "guard_move_speed": ["막는 동안의 이동 속도", "x", 1],
	"damage": ["모든 피해", "x", 1], "attack_damage": ["기본 공격의 피해", "x", 1], "magic_damage": ["막을 때 나가는 공격의 피해", "x", 1], "q_damage": ["{Q기술}의 피해", "x", 1], "e_damage": ["{E}의 피해", "x", 1], "dash_damage": ["대쉬에 딸린 피해", "x", 1],
	"crit": ["치명타 확률", "p", 1], "attack_crit": ["기본 공격의 치명타 확률", "p", 1], "q_crit": ["{Q기술}의 치명타 확률", "p", 1], "crit_damage": ["치명타일 때의 피해", "p", 1],
	"attack_speed": ["공격 속도", "x", 1], "attack_range": ["기본 공격이 닿는 거리", "x", 1], "attack_angle": ["기본 공격의 폭", "x", 1], "armor_damage": ["방어구에 주는 피해", "x", 1],
	"damage_taken": ["받는 피해", "x", -1], "dodge": ["저절로 피할 확률", "p", 1], "heal": ["회복하는 양", "x", 1], "hurt_invuln": ["맞은 뒤의 무적 시간", "x", 1], "revive_ratio": ["일어설 때 되찾는 체력", "p", 1], "room_heal": ["구역마다 회복", "n", 1], "fountain_heal": ["치료 장치의 회복", "p", 1], "repair": ["수리 부품의 회복", "x", 1],
	"dash_count": ["이어서 대쉬하는 수", "n", 1], "dash_cooldown": ["대쉬의 대기시간", "n", -1], "dash_distance": ["대쉬 거리", "x", 1],
	"throw_cooldown": ["{Q기술}의 대기시간", "x", -1], "throw_range": ["{Q기술}이(가) 닿는 거리", "x", 1], "throw_speed": ["던지는 속도", "x", 1], "hover_time": ["{Q}이(가) 머무는 시간", "n", 1], "leap_width": ["{Q기술}의 폭", "x", 1],
	"q_haste": ["{Q기술}의 스킬 가속", "n", 1], "e_haste": ["{E}의 스킬 가속", "n", 1], "dash_haste": ["대쉬의 스킬 가속", "n", 1], "guard_haste": ["막기의 스킬 가속", "n", 1],
	"e_cooldown": ["{E}의 대기시간", "x", -1], "e_radius": ["{E}의 넓이", "x", 1], "e_duration": ["{E}의 지속 시간", "n", 1],
	"guard_convert": ["막은 피해가 보호막이 되는 비율", "p", 1], "guard_cooldown": ["막기 게이지가 차는 시간, 반격의 대기시간", "x", -1], "guard_full": ["막기 게이지의 한도", "x", 1], "guard_wear": ["막기 게이지가 줄어드는 양", "x", -1], "counter_window": ["저스트 가드나 반격이 되는 시간", "x", 1], "dash_invuln": ["대쉬로 공격을 흘리는 시간", "x", 1],
	"counter_damage": ["반격의 피해", "x", 1], "reflect_damage": ["되돌려 주는 피해", "x", 1], "reflect_burst": ["튕겨 낸 탄환이 터지는 피해", "p", 1], "slam_damage": ["벽에 부딪힐 때의 피해", "x", 1],
	"magic_radius": ["막을 때 나가는 공격의 넓이", "x", 1], "magic_time": ["막을 때 나가는 공격의 시간", "n", 1], "magic_seek": ["막을 때 나가는 공격이 적을 쫓음", "f", 1],
	"call_start": ["전투를 시작할 때의 지원 게이지", "n", 1], "call_gain": ["지원 게이지가 차는 속도", "x", 1], "chain_jumps": ["번개가 더 옮겨붙는 수", "n", 1], "bolt_radius": ["벼락의 넓이", "x", 1], "jolt_keep": ["감전이 남음", "f", 1],
	"wet_time": ["적이 젖어 있는 시간", "n", 1], "effect_damage": ["유물이 스스로 내는 피해", "x", 1], "debt_power": ["채무의 피해", "x", 1], "debt_time": ["채무가 터지기까지 더 걸리는 시간", "n", 0], "debt_repeat": ["채무가 거듭될 때 불어나는 피해", "n", 1], "weak_dealt": ["약화된 적이 덜 주는 피해", "p", 1], "weak_time": ["약화가 이어지는 시간", "n", 1],
	"hangover_max": ["매운맛이 쌓이는 한도", "n", 1], "hangover_speed": ["매운맛을 본 적의 속도", "p", -1], "hangover_interval": ["매운맛이 아프게 하는 간격", "x", -1], "hangover_power": ["매운맛의 피해", "x", 1], "chill_power": ["정령꼬임의 피해", "x", 1], "chill_peak": ["정령이 붙드는 데 필요한 수", "n", -1], "chill_speed": ["정령이 꼬인 적의 속도", "p", -1],
	"rift_time": ["주먹 세례가 이어지는 시간", "n", 1], "rift_pull": ["주먹 세례가 끌어당기는 힘", "n", 1], "rift_radius": ["주먹 세례의 넓이", "x", 1], "rift_seek": ["주먹 세례가 적을 쫓음", "f", 1], "rift_ramp": ["주먹 세례의 피해가 커지는 정도", "p", 1], "rift_chill": ["주먹 세례에 정령이 꼬임", "f", 1],
	"trap_damage": ["적이 지형에 다치는 피해", "x", 1], "fire_gap": ["쏘는 간격", "x", -1], "ember_damage": ["불씨의 피해", "x", 1], "thorn_damage": ["가시의 피해", "x", 1], "thorn_max": ["가시가 박히는 한도", "n", 1], "thorn_reflect": ["돌려주는 피해", "x", 1],
	"rare_chance": ["희귀 유물이 나올 확률", "p", 1], "epic_chance": ["영웅 유물이 나올 확률", "p", 1], "legend_chance": ["전설 유물이 나올 확률", "p", 1], "gold_chance": ["이번 탐사에 쓰는 보상이 나올 확률", "p", 1], "choice_less": ["유물 후보가 줄어든 수", "n", -1],
	"credit_gain": ["크레딧 획득", "x", 1], "shard_gain": ["기록 조각 획득", "x", 1], "part_gain": ["부품 획득", "x", 1], "price": ["상점의 값", "x", -1], "region_interest": ["지역을 넘을 때 크레딧 이자", "p", 1], "vending_time": ["산 물건이 더 이어지는 전투 수", "n", 1],
	"start_credits": ["출발할 때의 크레딧", "n", 1], "start_dice": ["출발할 때의 재설정 칩", "n", 1], "start_pick_dice": ["출발할 때의 다시 뽑기", "n", 1], "start_revives": ["출발할 때의 긴급 소생", "n", 1],
	"rage_early": ["보스가 광폭화하는 체력", "p", -1], "escort": ["보스가 부하를 부르는 간격(초)", "n", 0], "breath_less": ["보스를 이긴 뒤 줄어드는 회복", "p", -1], "gift_less": ["행성마다 줄어드는 유물", "n", -1],
	"enemy_hp": ["적의 체력", "x", -1], "enemy_damage": ["적의 피해", "x", -1], "enemy_speed": ["적의 이동 속도", "x", -1], "enemy_pace": ["적의 행동 속도", "x", -1], "enemy_count": ["적의 수", "x", -1], "boss_hp": ["보스의 체력", "x", -1], "time_limit": ["제한 시간(초)", "n", 0],
	# 모험가마다의 것
	"sword_damage": ["던진 검의 피해", "x", 1], "recall_damage": ["거두는 검의 피해", "x", 1], "sword_count": ["가질 수 있는 검", "n", 1], "sword_refill": ["검이 다시 차는 시간", "x", -1], "rush_power": ["검으로 날아가는 피해", "x", 1], "riposte": ["흘려 베기의 피해", "x", 1],
	"drawn_power": ["청명검을 뽑은 동안의 피해", "p", 1], "stain_rate": ["잠식이 쌓이는 속도", "x", -1], "sheathe_power": ["청명검을 거둘 때의 피해", "x", 1],
	"spirit_damage": ["정령의 피해", "x", 1], "bond_gain": ["교감이 차는 속도", "x", 1], "bond_keep": ["{E} 뒤에 남는 교감", "p", 1], "onyx_heal": ["오닉스의 회복", "x", 1], "pebbles_guard": ["페블스의 보호막", "x", 1],
	"debt_rate": ["외상이 쌓이는 비율", "p", 1], "debt_cap": ["외상의 한도", "x", 1], "interest": ["외상의 이자", "p", 1], "collect_keep": ["{E} 뒤에 남는 외상", "p", 1], "claim_rate": ["즉시 청구의 피해", "x", 1],
	"fruit_cost": ["열매의 대가", "x", -1], "brand_power": ["낙인의 힘", "x", 1], "brand_max": ["새길 수 있는 낙인", "n", 1], "interest_back": ["덩굴의 이자", "p", 1],
	"magazine": ["탄창", "n", 1], "link_share": ["포착된 적이 나누는 피해", "x", 1], "link_max": ["포착하는 수", "n", 1], "link_time": ["포착이 이어지는 시간", "n", 1], "e_doubt": ["의혹마다 더하는 피해", "x", 1],
	"charge_gain": ["전하가 모이는 속도", "x", 1], "charge_power": ["전하가 더하는 피해", "x", 1], "charge_keep": ["{E} 뒤에 남는 전하", "p", 1], "gear_power": ["톱니 맞물림의 피해", "x", 1], "gadget_max": ["새길 수 있는 마법진", "n", 1], "gadget_damage": ["마법진의 피해", "x", 1], "gadget_beat": ["마법진의 벼락 간격", "x", -1], "chant_speed": ["술식을 두르는 속도", "p", 1], "spear_power": ["번개의 창의 피해", "x", 1], "arc_damage": ["볼트와 이어진 번개의 피해", "x", 1],
	"favor_gain": ["정령의 호의가 오르는 속도", "x", 1], "favor_loss": ["정령의 호의가 내려가는 정도", "x", -1], "favor_power": ["정령의 호의가 더하는 피해", "x", 1], "favor_keep": ["{E} 뒤에 남는 호의", "p", 1], "wind_shots": ["바람 화살의 수", "n", 1], "wind_power": ["바람 화살의 피해", "x", 1], "flame_damage": ["불화살이 번지는 피해", "x", 1], "flame_radius": ["불화살이 번지는 넓이", "x", 1], "undine_radius": ["운디네의 물결의 넓이", "x", 1], "arrow_pierce": ["화살이 더 꿰뚫는 수", "n", 1],
	"deck": ["덱의 카드", "n", 1], "last_cards": ["승부수를 걸 수 있는 카드", "n", 1], "all_in_power": ["승부수의 힘", "x", 1], "suit_power": ["하트와 다이아몬드의 힘", "x", 1], "heart_radius": ["하트가 터지는 넓이", "x", 1], "bounces": ["다이아몬드가 튕기는 횟수", "n", 1],
	"twin_speed": ["분신이 던지는 속도", "x", 1], "twin_power": ["분신의 피해", "x", 1], "twin_radius": ["분신이 터지는 넓이", "x", 1], "ambush": ["숨어 있다가 던지는 첫 카드", "x", 1], "mimic_power": ["흉내 낸 기술의 피해", "x", 1],
	"soul_start": ["출발할 때의 영혼", "n", 1], "soul_max": ["지닐 수 있는 영혼", "n", 1], "imbue_time": ["영혼을 실은 공격이 이어지는 시간(초)", "n", 1], "imbue_power": ["영혼을 실은 공격의 힘", "x", 1], "whirl_radius": ["달려들어 베는 넓이", "x", 1], "rage_time": ["도끼를 맞힌 뒤의 강화 시간", "x", 1],
	"axe_back": ["떨어진 도끼가 돌아오는 시간", "n", -1], "pick_reach": ["도끼를 줍는 거리", "n", 1], "edge_hp": ["영혼이 대신 타는 체력", "p", 1], "soul_burn": ["영혼 하나가 타는 시간", "x", 1], "frenzy_burn": ["{E}의 체력 소모", "x", -1], "frenzy_power": ["{E}로 강해지는 힘", "x", 1],
	"cook_power": ["요리의 힘", "x", 1], "special_power": ["특선 요리의 힘", "x", 1], "sweet_heal": ["단맛의 회복", "x", 1], "heat_gain": ["불이 오르는 속도", "x", 1], "heat_keep": ["{E} 뒤에 남는 불", "p", 1], "dish_time": ["음식과 장판이 남는 시간", "x", 1], "dish_size": ["요리 장판의 넓이", "x", 1],
}
## 얻은 것이 없어도 언제나 보여 주는 것
const ALWAYS := {
	"공격": ["attack", "magic", "q", "e", "crit", "crit_damage", "attack_speed", "attack_range"],
	"생존": ["max_hp", "max_over", "damage_taken", "dodge", "heal"],
	"움직임": ["move_speed", "dash_count", "dash_cooldown", "throw_cooldown", "e_cooldown"],
}
const PARTS := {"attack": "기본 공격의 피해", "magic": "막을 때 나가는 공격의 피해", "q": "{Q기술}의 피해", "e": "{E}의 피해"}
const UP := Color(0.55, 0.95, 0.62)
const DOWN := Color(1.0, 0.55, 0.5)

var _scroll: ScrollContainer
var _shown: Array[String] = []


func build() -> void:
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 18)
	box.add_child(head)
	add_label("능력치", 28, Chart.TITLE, head)
	add_button("가진 유물 (I)", _open_mods, head)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(860, 450)
	box.add_child(_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	_scroll.add_child(list)
	var hero := app.game.me.hero
	var mods := app.game.me.mods
	for group: String in ALWAYS:
		_title(list, group)
		for title: String in ALWAYS[group]:
			_main(list, hero, mods, title)
	var rest := mods.titles().filter(func(t: String) -> bool: return NAMES.has(t) and not t in _shown)
	rest.sort_custom(func(a: String, b: String) -> bool: return NAMES.keys().find(a) < NAMES.keys().find(b))
	var first := true
	for title: String in rest:
		var sum := mods.sum_of(title)
		if sum["from"].is_empty():
			continue
		if first:
			_title(list, "그 밖에 달라진 것")
			first = false
		_row(list, Mods.fill(NAMES[title][0]), "", written(title, sum), _tone(title, sum), sum["from"])
	_sometimes(list, mods)
	add_button("닫기 (C)", close)


func _title(list: Container, text: String) -> void:
	var label := add_label(text, 20, Chart.GOLD, list)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _main(list: Container, hero: Hero, mods: Mods, title: String) -> void:
	if PARTS.has(title):
		# '모든 피해'까지 더한, 그 기술의 실제 배율
		_shown.append_array(["damage", title + "_damage"])
		var all := mods.sum_of("damage")
		var own := mods.sum_of(title + "_damage")
		var ratio: float = (1.0 + all["add"] + own["add"]) * all["mul"] * own["mul"]
		var names: Array = all["from"] + own["from"]
		_row(list, Mods.fill(PARTS[title]), "%d%%" % roundi(ratio * 100.0), _percent(ratio), UP if ratio >= 1.0 else DOWN, names)
		return
	_shown.append(title)
	var sum := mods.sum_of(title)
	var change := written(title, sum)
	var tone := _tone(title, sum)
	if Mods.HASTE.has(title):
		# 대기시간의 줄에는 그것을 줄인 스킬 가속을 함께 적는다
		_shown.append(Mods.HASTE[title])
		var quick := mods.sum_of(Mods.HASTE[title])
		if not quick["from"].is_empty():
			change = "가속 %d" % roundi(quick["flat"]) + (", " + change if change != "" else "")
			tone = UP
			sum["from"] = quick["from"] + sum["from"]
	_row(list, Mods.fill(NAMES[title][0]), _now(hero, mods, title), change, tone, sum["from"])


## 지금의 값. 저절로 붙는 균형 배율은 뺀다
func _now(hero: Hero, mods: Mods, title: String) -> String:
	var plain := float(mods.scale.get(title, 1.0))
	match title:
		"max_hp":
			return "%d" % roundi(hero.max_hp())
		"max_over":
			return "%d" % roundi(mods.stat(title, Balance.OVER_MAX))
		"crit", "dodge":
			return "%d%%" % roundi(clampf(mods.sum_of(title)["flat"], 0.0, 1.0) * 100.0)
		"crit_damage":
			return "%s배" % Words.crit_times(mods)
		"dash_count":
			return "%d번" % int(mods.stat(title, 1.0))
		"dash_cooldown":
			return "%s초" % SkillInfo._number(hero.slots()[4]["full"])
		"throw_cooldown":
			return "%s초" % SkillInfo._number(hero.slots()[2]["full"])
		"e_cooldown":
			return "%s초" % SkillInfo._number(hero.slots()[3]["full"])
	return "%d%%" % roundi(mods.stat(title, 1.0) / plain * 100.0)


func _row(list: Container, title: String, now: String, change: String, tone: Color, from: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	list.add_child(row)
	for item: Array in [[title, 250.0, Chart.TEXT, 17, HORIZONTAL_ALIGNMENT_LEFT], [now, 84.0, Color.WHITE, 18, HORIZONTAL_ALIGNMENT_RIGHT], [change if change != "" else "—", 118.0, tone if change != "" else Chart.DIM, 18, HORIZONTAL_ALIGNMENT_LEFT]]:
		var label := add_label(item[0], item[3], item[2], row)
		label.custom_minimum_size.x = item[1]
		label.horizontal_alignment = item[4]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if item[1] > 200.0 else TextServer.AUTOWRAP_OFF
	var why := add_label(", ".join(unique(from)), 14, Chart.SOFT, row)
	why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	why.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


static func unique(names: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	for title: String in names:
		if not title in out:
			out.append(title)
	return out


## 언제나 듣지는 않는 것: 때가 맞을 때만 수치가 달라진다
func _sometimes(list: Container, mods: Mods) -> void:
	var seen: Array = []
	for title in mods.titles():
		for entry: Dictionary in mods.sum_of(title)["sometimes"]:
			if entry in seen or not entry["data"].has("name"):
				continue
			if seen.is_empty():
				_title(list, "때가 맞을 때만 더해지는 것")
			seen.append(entry)
			var text := Mods.describe(entry["data"], entry) if entry["source"] != "pact" else Pacts.describe(entry["id"]).replace("\n", " ")
			var label := add_label("%s:  %s" % [entry["data"]["name"], text], 15, Chart.SOFT, list)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## 얻은 것이 바꾼 만큼: "+25, -15%"
static func written(title: String, sum: Dictionary) -> String:
	if sum["from"].is_empty():
		return ""
	var out: PackedStringArray = []
	var kind: String = NAMES[title][1]
	var flat: float = sum["flat"]
	if kind == "f":
		return "켜짐"
	if not is_zero_approx(flat):
		out.append((("+" if flat > 0.0 else "-") + String.num(absf(flat) * 100.0, 1).trim_suffix(".0") + "%") if kind == "p" else ("+" if flat > 0.0 else "-") + String.num(absf(flat), 1).trim_suffix(".0"))
	var ratio: float = (1.0 + sum["add"]) * sum["mul"]
	if not is_equal_approx(ratio, 1.0):
		out.append(_percent(ratio))
	return ", ".join(out)


static func _percent(ratio: float) -> String:
	var change := roundi((ratio - 1.0) * 100.0)
	return "%+d%%" % change if change != 0 else ""


static func _tone(title: String, sum: Dictionary) -> Color:
	var way: float = sum["flat"] + ((1.0 + sum["add"]) * sum["mul"] - 1.0)
	var good: int = NAMES[title][2]
	if good == 0 or is_zero_approx(way):
		return Color.WHITE
	return UP if (way > 0.0) == (good > 0) else DOWN


func _open_mods() -> void:
	if app.game.host is Training:
		app.open_drill()
	else:
		screens.open(ModsScreen.new())


func _input(event: InputEvent) -> void:
	if Keys.hit(event, &"stats"):
		get_viewport().set_input_as_handled()
		close()
	elif Keys.hit(event, &"relic_list"):
		get_viewport().set_input_as_handled()
		_open_mods()
	elif event.is_action_pressed(&"ui_down", true) or event.is_action_pressed(&"move_down", true):
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical += 60
	elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"move_up", true):
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical -= 60

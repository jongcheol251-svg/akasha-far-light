class_name Steps
extends RefCounted
## 한 사람의 유물을 모을수록 차례로 열리는 단계와, 끝까지 모았을 때의 초월. 설계는 studio/design/resonance.md
## AT: 단계가 열리는 유물의 수. 모으는 박자는 사람마다 다르다. 그 가운데 Links.need_of가 돌려주는 수에서 각성(Links.AWAKEN)한다
## 여기에 적힌 효과는 각성이 아닌 단계의 것이다. 열쇠는 "계열_수". 앞 단계의 효과는 뒤 단계가 열려도 남는다
## 초월은 그 사람이 각성한 뒤에만 열린다. 효과의 형식은 relics.gd와 같다

const AT := {
	"storm": [2, 4, 6, 8], "bond": [2, 4, 6, 8], "venom": [2, 4, 6, 8],
	"tide": [3, 6, 9], "mirage": [3, 6, 9], "edge": [3, 6, 9], "frost": [3, 6, 9],
	"debt": [1, 4, 9], "cards": [3, 5, 7], "soul": [2, 5, 8], "swift": [1, 2, 3, 4],
}

const ALL := {
	# ── 루이: 둘씩 쌓이는 전하 ──
	"storm_2": {"line": "storm", "desc": "기본 공격이 맞으면 15% 확률로 벼락이 떨어져 {d}의 피해를 줍니다. 0.5초에 한 번만 떨어집니다.",
		"show": {"d": {"base": 30, "flat": true}},
		"on": [{"event": "hit", "when": {"slot": "attack"}, "chance": 0.15, "cooldown": 0.5, "do": "area", "at": "target", "radius": 1.3, "hit": "d", "tag": "lightning"}]},
	"storm_4": {"line": "storm", "desc": "번개가 적에게서 적으로 {n}번 더 튀고, 유물이 주는 피해가 {d} 늘어납니다.",
		"show": {"n": 1, "d": {"base": 0.08, "percent": true}},
		"stats": [{"stat": "chain_jumps", "flat": "n"}, {"stat": "effect_damage", "add": "d"}]},
	"storm_8": {"line": "storm", "desc": "감전이 터질 때마다 {Q기술}과(와) {E}의 재사용 대기시간이 {d}초 줄어듭니다. 0.5초에 한 번만 줄어듭니다.",
		"show": {"d": 0.5},
		"on": [{"event": "jolted", "cooldown": 0.5, "do": "refund", "slot": "both", "amount": "d"}]},
	# ── 리샤: 둘씩 늘어나는 손 ──
	"bond_2": {"line": "bond", "desc": "받는 피해가 {d} 줄어듭니다.",
		"show": {"d": {"base": 0.04, "percent": true}},
		"stats": [{"stat": "damage_taken", "add": -0.04}]},
	"bond_4": {"line": "bond", "desc": "공격을 막아 내면 보호막을 {d} 얻습니다. 3초에 한 번만 얻습니다.",
		"show": {"d": 3},
		"on": [{"event": "guard", "cooldown": 3.0, "do": "shield", "amount": "d"}]},
	"bond_8": {"line": "bond", "desc": "보호막이 있는 동안 모든 피해가 {d} 늘어납니다.",
		"show": {"d": {"base": 0.2, "percent": true}},
		"stats": [{"stat": "damage", "add": "d", "when": {"over_min": 1.0}}]},
	# ── 플로레인: 차례로 나오는 요리 ──
	"venom_2": {"line": "venom", "desc": "전투에서 이기면 체력을 {d} 회복합니다.",
		"show": {"d": 0.7},
		"on": [{"event": "room_end", "do": "heal", "amount": "d"}]},
	"venom_4": {"line": "venom", "desc": "기본 공격이 맞으면 {c} 확률로 적이 매운맛을 봅니다. 0.5초마다 {d}의 피해를 줍니다.",
		"show": {"c": {"base": 0.2, "percent": true}, "d": {"base": 4, "flat": true}},
		"on": [{"event": "hit", "when": {"slot": "attack"}, "chance": "c", "do": "status", "status": "hangover", "power": "d"}]},
	"venom_8": {"line": "venom", "desc": "매운맛을 본 적을 쓰러뜨리면 5초 동안 모든 피해와 공격 속도가 {d} 늘어납니다.",
		"show": {"d": {"base": 0.2, "percent": true}},
		"on": [{"event": "kill", "when": {"status": "hangover"}, "do": "grant", "data": {"time": 5.0, "stats": [{"stat": "damage", "add": "d"}, {"stat": "attack_speed", "add": "d"}]}}]},
	# ── 루벨리아: 셋씩 밀려오는 물결 ──
	"tide_3": {"line": "tide", "desc": "대쉬를 마치면 물결이 퍼져 주변의 적을 밀쳐 내고 {d}의 피해를 줍니다. 2초에 한 번만 퍼집니다.",
		"show": {"d": {"base": 22, "flat": true}},
		"on": [{"event": "dash_end", "cooldown": 2.0, "do": "area", "radius": 2.6, "hit": "d", "push": 0.9}]},
	"tide_9": {"line": "tide", "desc": "밀쳐 낸 적이 흠뻑 젖고, 젖은 적에게 주는 모든 피해가 {d} 늘어납니다.",
		"show": {"d": {"base": 0.25, "percent": true}},
		"stats": [{"stat": "damage", "add": "d", "when": {"status": "wet"}}, {"stat": "effect_damage", "add": "d", "when": {"status": "wet"}}, {"stat": "wet_time", "flat": 2.0}],
		"on": [{"event": "shove", "do": "status", "status": "wet"}]},
	# ── 브린: 봉오리, 만개, 열매 ──
	"mirage_3": {"line": "mirage", "desc": "기본 공격이 맞으면 {c} 확률로 적이 약화됩니다.",
		"show": {"c": {"base": 0.15, "percent": true}},
		"on": [{"event": "hit", "when": {"slot": "attack"}, "chance": "c", "do": "status", "status": "weak"}]},
	"mirage_9": {"line": "mirage", "desc": "약화된 적이 쓰러지면 열매가 터져 주변에 {d}의 피해를 주고, 맞은 적도 약화됩니다. 0.4초에 한 번만 터집니다.",
		"show": {"d": {"base": 110, "flat": true}},
		"on": [{"event": "kill", "when": {"status": "weak"}, "cooldown": 0.4, "do": "area", "at": "target", "radius": 3.6, "hit": "d", "status": "weak"}]},
	# ── 백하: 셋씩 벼리는 검 ──
	"edge_3": {"line": "edge", "desc": "치명타를 낼 확률이 {d} 늘어납니다.",
		"show": {"d": {"base": 0.04, "percent": true}},
		"stats": [{"stat": "crit", "flat": "d"}]},
	"edge_9": {"line": "edge", "desc": "치명타의 피해가 원래 피해의 {d}만큼 더 커집니다.",
		"show": {"d": {"base": 0.6, "percent": true}},
		"stats": [{"stat": "crit_damage", "flat": "d"}]},
	# ── 로빈: 하나씩 찾아오는 세 정령 ──
	"frost_3": {"line": "frost", "desc": "적을 때리면 {c} 확률로 정령이 1번 꼬입니다.",
		"show": {"c": {"base": 0.2, "percent": true}},
		"on": [{"event": "hit", "chance": "c", "do": "status", "status": "chill"}]},
	"frost_9": {"line": "frost", "desc": "정령이 꼬인 적에게 주는 모든 피해가 {d} 늘어납니다.",
		"show": {"d": {"base": 0.22, "percent": true}},
		"stats": [{"stat": "damage", "add": "d", "when": {"status": "chill"}}, {"stat": "effect_damage", "add": "d", "when": {"status": "chill"}}]},
	# ── 시리우스: 빌릴 때는 쉽고 갚을 때는 멀다 ──
	"debt_1": {"line": "debt", "desc": "적을 때리면 {d}의 채무를 지웁니다. 2초에 한 번만 지웁니다.",
		"show": {"d": {"base": 14, "flat": true}},
		"on": [{"event": "hit", "cooldown": 2.0, "do": "status", "status": "debt", "power": "d"}]},
	"debt_9": {"line": "debt", "desc": "채무가 터질 때 주변의 적에게도 {d}의 피해를 줍니다. 0.3초에 한 번만 일어납니다.",
		"show": {"d": {"base": 130, "flat": true}},
		"on": [{"event": "burst", "when": {"applied": "debt"}, "cooldown": 0.3, "do": "area", "at": "target", "radius": 3.2, "hit": "d"}]},
	# ── 체셔: 홀수로만 켜지는 패 ──
	"cards_3": {"line": "cards", "desc": "{Q기술}을(를) 쓰면 카드 2장이 날아가 한 장마다 {d}의 피해를 줍니다. 1초에 한 번만 날아갑니다.",
		"show": {"d": {"base": 26, "flat": true}},
		"on": [{"event": "throw", "cooldown": 1.0, "do": "arrows", "count": 2, "hit": "d"}]},
	"cards_7": {"line": "cards", "desc": "{Q기술}(이)나 {E}을(를) 쓴 뒤 4초 동안 모든 피해가 {d} 늘어납니다.",
		"show": {"d": {"base": 0.22, "percent": true}},
		"on": [{"event": "throw", "do": "grant", "data": {"time": 4.0, "stats": [{"stat": "damage", "add": "d"}, {"stat": "effect_damage", "add": "d"}]}},
			{"event": "e_start", "do": "grant", "data": {"time": 4.0, "stats": [{"stat": "damage", "add": "d"}, {"stat": "effect_damage", "add": "d"}]}}]},
	# ── 이스카제나: 저승에 가까울수록 ──
	"soul_2": {"line": "soul", "desc": "체력이 절반 아래면 모든 피해가 {d} 늘어납니다.",
		"show": {"d": {"base": 0.08, "percent": true}},
		"stats": [{"stat": "damage", "add": "d", "when": {"hp_below": 0.5}}]},
	"soul_8": {"line": "soul", "desc": "적을 쓰러뜨리면 체력을 {d} 회복합니다. 1초에 한 번만 회복합니다.",
		"show": {"d": 0.8},
		"on": [{"event": "kill", "cooldown": 1.0, "do": "heal", "amount": "d"}]},
	# ── 보든: 한 명씩 느는 구독자 ──
	"swift_1": {"line": "swift", "desc": "이동 속도가 {d} 빨라집니다.",
		"show": {"d": {"base": 0.04, "percent": true}},
		"stats": [{"stat": "move_speed", "add": "d"}]},
	"swift_2": {"line": "swift", "desc": "공격 속도가 {d} 빨라집니다.",
		"show": {"d": {"base": 0.05, "percent": true}},
		"stats": [{"stat": "attack_speed", "add": "d"}]},
	"swift_4": {"line": "swift", "desc": "대쉬의 재사용 대기시간이 {d} 짧아집니다.",
		"show": {"d": {"base": 0.25, "percent": true}},
		"stats": [{"stat": "dash_cooldown", "add": -0.25}]},
}

## 초월이 열리는 유물의 수. 한 사람의 유물만 작정하고 모아야 닿는다
const TOP := {"storm": 11, "bond": 11, "venom": 11, "tide": 11, "mirage": 11, "edge": 11, "frost": 11, "debt": 11, "cards": 11, "soul": 11, "swift": 6}

## 이름과 효과는 임시다(소유자 확인 전)
const ZENITH := {
	"storm": {"line": "storm", "name": "천둥을 신은 걸음", "desc": "움직이면 몸에 번개가 모입니다. {n}m를 움직일 때마다 다음 기본 공격이 주변의 모든 적에게 벼락을 떨어뜨려 {d}의 피해를 줍니다.",
		"show": {"n": 14, "d": {"base": 260, "flat": true}},
		"on": [{"event": "tick", "do": "stride", "need": "n"}, {"event": "swing", "do": "stride", "need": "n", "hit": "d", "radius": 13.0}]},
	"tide": {"line": "tide", "name": "달이 부르는 바다", "desc": "싸우는 동안 {n}초마다 바라보는 쪽으로 해일이 밀려가 적을 멀리 밀쳐 내고 {d}의 피해를 줍니다. 해일에 닿은 탄환은 사라집니다.",
		"show": {"n": 6, "d": {"base": 280, "flat": true}},
		"on": [{"event": "tick", "when": {"in_fight": true}, "cooldown": "n", "do": "surge", "radius": 15.0, "angle": 110, "hit": "d", "push": 3.2}]},
	"bond": {"line": "bond", "name": "깨지지 않는 약속", "desc": "공격을 막아 내면 방 안의 모든 탄환이 적에게 되돌아가고, 주변의 적을 밀쳐 내며 {d}의 피해를 줍니다. 1초에 한 번만 일어납니다.",
		"show": {"d": {"base": 420, "flat": true}},
		"on": [{"event": "guard", "cooldown": 1.0, "do": "deflect", "radius": 60.0, "damage": 40}, {"event": "guard", "cooldown": 1.0, "do": "area", "radius": 5.0, "hit": "d", "push": 1.6}]},
	"mirage": {"line": "mirage", "name": "가시 왕관의 무도회", "desc": "{Q기술}을(를) 쓰면 주변의 적이 {n}초 동안 매혹되고, 매혹된 적은 가까운 적을 때려 {d}의 피해를 줍니다. 8초에 한 번만 매혹됩니다. 매혹되지 않는 보스는 약화된 동안 가시에 찔립니다.",
		"show": {"n": 3, "d": {"base": 95, "flat": true}},
		"on": [{"event": "throw", "cooldown": 8.0, "do": "stun", "time": "n", "radius": 7.0}, {"event": "tick", "cooldown": 0.6, "do": "turncoat", "hit": "d"}]},
	"debt": {"line": "debt", "name": "세상에서 가장 두꺼운 장부", "desc": "채무가 저절로 터지지 않고 계속 쌓입니다. {E}을(를) 쓰면 모든 적의 채무를 {d}배로 거두고, 채무가 남은 체력을 넘은 적은 그 자리에서 거둡니다.",
		"show": {"d": 2}, "flags": ["debt_hold"],
		"on": [{"event": "e_start", "do": "audit", "ratio": "d"}, {"event": "tick", "cooldown": 0.2, "do": "audit", "ratio": 1.0, "over": true}]},
	"edge": {"line": "edge", "name": "천 자루의 청명", "desc": "기본 공격이 맞을 때마다 검이 한 자루씩 등 뒤에 떠오릅니다. {n}자루까지 모이고, {Q기술}을(를) 쓰면 모두 날아가 한 자루마다 {d}의 피해를 줍니다.",
		"show": {"n": 12, "d": {"base": 90, "flat": true}},
		"on": [{"event": "hit", "when": {"slot": "attack"}, "cooldown": 0.12, "do": "blades", "most": "n"}, {"event": "tick", "do": "blades", "most": "n"}, {"event": "throw", "do": "blades", "most": "n", "hit": "d", "crit": 0.25}]},
	"venom": {"line": "venom", "name": "끝나지 않는 만찬", "desc": "쓰러진 적이 요리를 남깁니다. 밟으면 체력을 {h} 회복하고, 12초 동안 모든 피해가 {d} 늘어납니다. 다섯 접시까지 겹칩니다. 보스에게는 3초마다 매운맛을 볼 때 요리가 나옵니다.",
		"show": {"h": 1, "d": {"base": 0.12, "percent": true}},
		"on": [{"event": "kill", "do": "feast"}, {"event": "status", "when": {"applied": "hangover", "boss": true}, "cooldown": 3.0, "do": "feast"}, {"event": "tick", "do": "feast", "heal": "h", "power": "d"}]},
	"frost": {"line": "frost", "name": "네 번째 정령", "desc": "이름 없는 정령이 곁에서 스스로 싸웁니다. {n}초마다 가까운 적에게 날아들어 주변까지 {d}의 피해를 주고 정령을 2번 꼬이게 합니다.",
		"show": {"n": 1.2, "d": {"base": 150, "flat": true}},
		"on": [{"event": "tick", "cooldown": "n", "do": "familiar", "hit": "d", "radius": 2.2, "stacks": 2}]},
	"cards": {"line": "cards", "name": "조커만 남은 패", "desc": "{Q기술}을(를) 쓸 때마다 패를 한 장 뒤집습니다. 하트는 체력을 {h} 회복하고, 다이아는 카드 8장을 날려 한 장마다 {d}의 피해를 주고, 클로버는 재사용 대기시간을 4초 줄이고, 스페이드는 주변에 {s}의 피해를 줍니다.",
		"show": {"h": 2, "d": {"base": 85, "flat": true}, "s": {"base": 420, "flat": true}},
		"on": [{"event": "throw", "cooldown": 0.8, "do": "joker", "heal": "h", "hit": "d", "spade": "s"}]},
	"soul": {"line": "soul", "name": "외롭지 않은 밤", "desc": "쓰러뜨린 적의 영혼이 {n}명까지 곁에 남습니다. 영혼은 1초마다 가까운 적에게 달려들어 {d}의 피해를 주고, 맞을 공격을 하나씩 대신 맞고 사라집니다. 보스는 20번 때릴 때마다 영혼 하나를 내줍니다.",
		"show": {"n": 6, "d": {"base": 50, "flat": true}},
		"on": [{"event": "kill", "do": "wisps", "most": "n"}, {"event": "hit", "when": {"boss": true}, "do": "wisps", "most": "n", "each": 20}, {"event": "tick", "do": "wisps", "most": "n", "hit": "d"}, {"event": "before_hurt", "do": "wisps", "most": "n"}]},
	"swift": {"line": "swift", "name": "시간을 앞지른 특종", "desc": "공격을 피하면 {n}초 동안 모든 적과 탄환이 느려지고, 나는 {d} 빠르게 공격합니다. 6초에 한 번만 일어납니다.",
		"show": {"n": 2.5, "d": {"base": 0.3, "percent": true}},
		"on": [{"event": "evade", "cooldown": 6.0, "do": "timeslip", "time": "n"},
			{"event": "evade", "cooldown": 6.0, "do": "grant", "data": {"time": 2.5, "stats": [{"stat": "attack_speed", "add": "d"}], "on": [{"event": "tick", "do": "slow_shots", "ratio": 0.6}]}}]},
}


## 단계 하나의 데이터. 이름은 사람과 차례로 만든다("루이의 조력 2단계")
static func find(id: String) -> Dictionary:
	if not ALL.has(id):
		return {}
	return ALL[id].merged({"name": title(ALL[id]["line"], int(id.get_slice("_", 1)))})


static func title(line: String, at: int) -> String:
	return "%s의 조력 %d단계" % [Relics.short(line), AT[line].find(at) + 1]

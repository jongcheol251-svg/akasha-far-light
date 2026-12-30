class_name Links
extends RefCounted
## 공명과 각성.
## 공명: 두 사람의 유물이 하나씩 갖춰지면(needs의 두 묶음마다 하나 이상) 저절로 켜지는 이름 붙은 조합. 고르는 유물이 아니다
## 조력 단계: 한 사람의 유물을 모을수록 단계가 차례로 열린다(steps.gd). 그 가운데 한 단계가 각성이고, 맨 끝에 초월이 있다
## 각성: 그 사람의 힘이 몸을 두르고, 규칙 하나가 바뀐다. 한 탐사에 두 사람까지만. 그 뒤의 단계와 초월은 각성한 사람만 열린다
## 붙이고 떼는 일은 Mods._settle이 유물이 바뀔 때마다 한다. 효과의 형식은 relics.gd와 같다(game/README.md)
## tie: 두 사람이 어떻게 이어지는지 한 줄(도감). 근거는 studio/design/resonance.md

## 각성하는 유물의 수. steps.gd의 AT 가운데 하나다
const WAKE := {"storm": 6, "tide": 6, "bond": 6, "mirage": 6, "debt": 4, "edge": 6, "venom": 6, "frost": 6, "cards": 5, "soul": 5, "swift": 3}
## 한 탐사에서 각성할 수 있는 사람의 수. 먼저 채운 두 사람까지
const MOST_AWAKE := 2

## 저절로 켜지고 꺼지는 것들의 출처(Mods._settle)
const SOURCES: Array[String] = ["resonance", "step", "awaken", "zenith"]

const RESONANCE := {
	# ── 리샤 ──
	"tide_bond": {"line": "tide", "line2": "bond", "name": "함께 맞는 파도", "needs": [["tide_magic", "tide_boil", "tide_call"], ["bond_magic", "bond_thorns", "bond_skin", "bond_e"]],
		"tie": "같은 기억을 가진 두 사람은 큰 파도가 와도 나란히 서서 버팁니다.",
		"desc": "공격을 막아 내면 지원 게이지가 {d}칸 차고, 2초 동안 받는 피해가 15% 줄어듭니다.",
		"show": {"d": 0.12},
		"on": [{"event": "guard", "cooldown": 1.0, "do": "gauge", "amount": "d"}, {"event": "guard", "do": "grant", "data": {"time": 2.0, "stats": [{"stat": "damage_taken", "add": -0.15}]}}]},
	"storm_bond": {"line": "storm", "line2": "bond", "name": "둘이서 모는 로봇", "needs": [["storm_attack", "storm_cloud", "storm_swell"], ["bond_attack", "bond_bearing", "bond_q"]],
		"tie": "두 사람은 센티넬 유니온의 로봇을 함께 몰았습니다. 한 사람이 달리면 한 사람은 적을 겨눴습니다.",
		"desc": "지원을 부르면 8초 동안 기본 공격이 {d} 빨라지고, 모든 피해가 {d} 늘어납니다.",
		"show": {"d": {"base": 0.15, "percent": true}},
		"on": [{"event": "call", "do": "grant", "data": {"time": 8.0, "stats": [{"stat": "attack_speed", "add": "d"}, {"stat": "damage", "add": "d"}]}}]},
	"bond_mirage": {"line": "bond", "line2": "mirage", "name": "값을 묻지 않는 손", "needs": [["bond_attack", "bond_deathless", "bond_laststand"], ["mirage_attack", "mirage_life", "mirage_surrender"]],
		"tie": "리샤는 대가를 묻지 않고 손을 내밀고, 브린은 아직도 그 계산을 이해하지 못합니다.",
		"desc": "약화된 적을 쓰러뜨리면 체력을 {d} 회복합니다. 1초에 한 번만 회복합니다.",
		"show": {"d": 0.9},
		"on": [{"event": "kill", "when": {"status": "weak"}, "cooldown": 1.0, "do": "heal", "amount": "d"}]},
	"bond_venom": {"line": "bond", "line2": "venom", "name": "건네는 도시락", "needs": [["bond_dash", "bond_bearing", "bond_laststand", "bond_ring"], ["venom_vintage", "venom_party", "venom_outlook"]],
		"tie": "늘 남부터 챙기는 리샤에게, 플로레인은 말없이 도시락을 하나 더 쌉니다.",
		"desc": "새 구역에 들어설 때 보호막 {d}을(를) 얻습니다.",
		"show": {"d": 9},
		"on": [{"event": "room_start", "do": "shield", "amount": "d"}]},
	# ── 루이 ──
	"storm_edge": {"line": "storm", "line2": "edge", "name": "소드캐리어 시운전", "needs": [["storm_q", "storm_bounce", "storm_double"], ["edge_support", "edge_exit", "edge_call"]],
		"tie": "루이가 검집의 구조를 물으면, 백하는 기꺼이 뚜껑을 열어 보여 줍니다.",
		"desc": "치명타를 낸 적에게 번개가 떨어져 {d}의 피해를 줍니다. 0.5초에 한 번만 떨어집니다.",
		"show": {"d": {"base": 22, "flat": true}},
		"on": [{"event": "crit", "cooldown": 0.5, "do": "area", "at": "target", "radius": 1.4, "hit": "d", "tag": "lightning"}]},
	"storm_tide": {"line": "storm", "line2": "tide", "name": "먹구름과 밀물", "needs": [["storm_dash", "storm_call", "storm_voltage", "storm_e"], ["tide_attack", "tide_dash", "tide_surge"]],
		"tie": "루벨리아가 물을 뿌리면 루이가 번개를 떨어뜨립니다. 젖은 곳에는 전기가 더 잘 흐릅니다.",
		"desc": "밀쳐 낸 적이 {d}초 동안 흠뻑 젖습니다. 젖은 적은 번개에 더 크게 다치고, 정령도 더 꼬입니다.",
		"show": {"d": 5},
		"stats": [{"stat": "wet_time", "flat": 3.0}],
		"on": [{"event": "shove", "do": "status", "status": "wet"}]},
	"storm_frost": {"line": "storm", "line2": "frost", "name": "볼트와 실프의 산책", "needs": [["storm_attack", "storm_static", "storm_reflex"], ["frost_attack", "frost_dash", "frost_q", "frost_breeze"]],
		"tie": "로빈의 실프가 요즘 볼트의 등에 앉아 다닙니다. 둘 다 싫지 않은 눈치입니다.",
		"desc": "번개에 맞은 적에게 정령이 {d}번 꼬입니다.",
		"show": {"d": 1},
		"on": [{"event": "effect_hit", "when": {"tag": "lightning"}, "do": "status", "status": "chill", "stacks": "d"}]},
	# ── 루벨리아 ──
	"tide_frost": {"line": "tide", "line2": "frost", "name": "물가에 모인 정령들", "needs": [["tide_magic", "tide_q", "tide_rip"], ["frost_magic", "frost_soul", "frost_touch"]],
		"tie": "루벨리아의 정령과 로빈의 정령이 같은 물가에서 놉니다. 부르는 말투만 서로 다릅니다.",
		"desc": "정령이 가득 꼬여 붙들린 적에게서 물결이 터져 {d}의 피해를 주고 주변의 적을 밀쳐 냅니다.",
		"show": {"d": {"base": 90, "flat": true}},
		"on": [{"event": "peak", "when": {"applied": "chill"}, "do": "area", "at": "target", "radius": 3.2, "hit": "d", "push": 1.0}]},
	"tide_venom": {"line": "tide", "line2": "venom", "name": "바다를 건너온 손님", "needs": [["tide_bounty", "tide_treasure", "tide_surge"], ["venom_call", "venom_drink", "venom_influence"]],
		"tie": "먼 바다의 재료가 들어오는 날이면 플로레인은 투덜대면서도 상을 하나 더 차립니다.",
		"desc": "전투를 마칠 때마다 크레딧을 {d} 얻고, 체력을 {h} 회복합니다.",
		"show": {"d": 5, "h": 2},
		"on": [{"event": "room_end", "do": "reward", "credits": "d"}, {"event": "room_end", "do": "heal", "amount": "h"}]},
	"tide_debt": {"line": "tide", "line2": "debt", "name": "파도에 실린 청구서", "needs": [["tide_pound", "tide_shoals", "tide_call", "tide_ebb"], ["debt_q", "debt_vengeance", "debt_looming"]],
		"tie": "시리우스의 청구서는 파도를 타고 섬까지 찾아갑니다.",
		"desc": "채무가 터질 때 적을 밀쳐 내며 {d}의 피해를 더 줍니다.",
		"show": {"d": {"base": 14, "flat": true}},
		"on": [{"event": "burst", "when": {"applied": "debt"}, "cooldown": 0.15, "do": "shove", "push": 1.0, "hit": "d"}]},
	# ── 시리우스 ──
	"debt_frost": {"line": "debt", "line2": "frost", "name": "가장 짧은 회의", "needs": [["debt_attack", "debt_dash", "debt_urge"], ["frost_q", "frost_crop", "frost_ravenous"]],
		"tie": "시리우스와 로빈의 회의는 세 마디면 끝납니다. 표적, 순서, 이상.",
		"desc": "정령이 셋 넘게 꼬인 적에게 주는 피해가 {d} 늘어납니다.",
		"show": {"d": {"base": 0.12, "percent": true}},
		"stats": [{"stat": "damage", "add": "d", "when": {"status_stacks": ["chill", 3]}}, {"stat": "effect_damage", "add": "d", "when": {"status_stacks": ["chill", 3]}}]},
	"debt_mirage": {"line": "debt", "line2": "mirage", "name": "두 장의 계약서", "needs": [["debt_magic", "debt_misfortune", "debt_looming", "debt_e"], ["mirage_call", "mirage_empty", "mirage_resolve"]],
		"tie": "시리우스와 브린은 계약서를 두고 자주 다툽니다. 문구 하나로 한나절을 보내기도 합니다.",
		"desc": "약화된 적의 채무가 터지면 주변의 적에게도 {d}의 피해를 줍니다.",
		"show": {"d": {"base": 30, "flat": true}},
		"on": [{"event": "burst", "when": {"applied": "debt", "status": "weak"}, "cooldown": 0.2, "do": "area", "at": "target", "radius": 2.8, "hit": "d"}]},
	"debt_edge": {"line": "debt", "line2": "edge", "name": "맨손과 칼끝", "needs": [["debt_attack", "debt_metal", "debt_rage"], ["edge_attack", "edge_hide", "edge_cleankill"]],
		"tie": "시리우스는 주먹으로, 백하는 검으로 싸웁니다. 서로 상대의 솜씨를 신기하게 여깁니다.",
		"desc": "채무가 있는 적에게 치명타를 낼 확률이 {d} 늘어납니다.",
		"show": {"d": {"base": 0.08, "percent": true}},
		"stats": [{"stat": "crit", "flat": "d", "when": {"status": "debt"}}]},
	# ── 백하 ──
	"mirage_edge": {"line": "mirage", "line2": "edge", "name": "꽃을 베는 검", "needs": [["mirage_q", "mirage_despair", "mirage_lament", "mirage_e"], ["edge_dash", "edge_mark", "edge_flawless"]],
		"tie": "백하가 베고 지나간 화원에서는 이튿날 꽃이 두 배로 핍니다. 브린은 굳이 말리지 않습니다.",
		"desc": "약화된 적에게 치명타를 내면 꽃잎이 터져 주변에 {d}의 피해를 주고 약화시킵니다. 0.8초에 한 번만 터집니다.",
		"show": {"d": {"base": 36, "flat": true}},
		"on": [{"event": "crit", "when": {"status": "weak"}, "cooldown": 0.8, "do": "area", "at": "target", "radius": 2.8, "hit": "d", "status": "weak"}]},
	"edge_frost": {"line": "edge", "line2": "frost", "name": "바람을 타는 검", "needs": [["edge_call", "edge_dash", "edge_exit"], ["frost_dash", "frost_glare", "frost_killing"]],
		"tie": "검이 바람을 타면 더 멀리 날아갑니다. 실프는 이 놀이를 아주 좋아합니다.",
		"desc": "대쉬를 마치면 검 한 자루가 가까운 적에게 날아가 {d}의 피해를 줍니다. 1초에 한 번만 날아갑니다.",
		"show": {"d": {"base": 36, "flat": true}},
		"on": [{"event": "dash_end", "cooldown": 1.0, "do": "arrows", "count": 1, "hit": "d", "crit": 0.25}]},
	# ── 로빈, 브린, 플로레인 ──
	"venom_frost": {"line": "venom", "line2": "frost", "name": "티격태격 모닥불", "needs": [["venom_attack", "venom_magic", "venom_tolerance", "venom_e"], ["frost_burst", "frost_touch", "frost_arctic"]],
		"tie": "플로레인과 로빈은 밥 이야기만 나오면 다툽니다. 그래도 모닥불에는 같이 앉습니다. 불은 샐러맨더가 지킵니다.",
		"desc": "매운맛이 다섯 번 쌓인 적의 주변에 정령이 {d}번 꼬입니다.",
		"show": {"d": 3},
		"on": [{"event": "peak", "when": {"applied": "hangover"}, "do": "area", "at": "target", "radius": 3.4, "hit": 24, "status": "chill", "stacks": "d", "look": "frost"}]},
	"mirage_venom": {"line": "mirage", "line2": "venom", "name": "화원에서 온 식재료", "needs": [["mirage_dash", "mirage_league", "mirage_life", "mirage_reap"], ["venom_dash", "venom_q", "venom_peer"]],
		"tie": "브린은 열매를 권하고 플로레인은 값부터 묻습니다. 맛만큼은 둘 다 토를 달지 않습니다.",
		"desc": "적을 약화시키면 매운맛도 함께 먹입니다. 0.5초마다 {d}의 피해를 줍니다.",
		"show": {"d": {"base": 5, "flat": true}},
		"on": [{"event": "status", "when": {"applied": "weak"}, "do": "status", "status": "hangover", "power": "d"}]},
	# ── 보든 ──
	"swift_edge": {"line": "swift", "line2": "edge", "name": "미소라는 단서", "needs": [["swift_guard", "swift_evasion", "swift_strike"], ["edge_magic", "edge_pressure", "edge_instinct", "edge_flawless"]],
		"tie": "보든은 백하의 미소를 단서로 삼고, 백하는 그것을 즐깁니다. 추측이 가끔 맞아서 더 그렇습니다.",
		"desc": "공격을 피하거나 막아 내면 3초 동안 치명타 확률이 {d} 늘어납니다.",
		"show": {"d": {"base": 0.12, "percent": true}},
		"on": [{"event": "evade", "do": "grant", "data": {"time": 3.0, "stats": [{"stat": "crit", "flat": "d"}]}}, {"event": "guard", "do": "grant", "data": {"time": 3.0, "stats": [{"stat": "crit", "flat": "d"}]}}]},
	"swift_debt": {"line": "swift", "line2": "debt", "name": "구독자 전용 론", "needs": [["swift_hustle", "swift_haste", "swift_favor"], ["debt_harvest", "debt_rage", "debt_frenzy"]],
		"tie": "투자 상담으로 시작한 방송이 늘 론 권유로 끝납니다. 그래도 조회 수는 잘 나옵니다.",
		"desc": "적을 쓰러뜨리면 {c}의 확률로 크레딧을 {d} 얻고, 3초 동안 이동 속도가 15% 빨라집니다.",
		"show": {"c": {"base": 0.15, "percent": true}, "d": 2},
		"on": [{"event": "kill", "chance": "c", "do": "reward", "credits": "d"}, {"event": "kill", "do": "grant", "data": {"time": 3.0, "stats": [{"stat": "move_speed", "add": 0.15}]}}]},
	"swift_storm": {"line": "swift", "line2": "storm", "name": "장비 협찬", "needs": [["swift_favor", "swift_wind", "swift_throw", "swift_e"], ["storm_cloud", "storm_swell", "storm_reflex"]],
		"tie": "루이가 보든의 방송 장비를 고쳐 주었습니다. 그날 방송 제목은 '천재 공학자의 비밀'이었습니다.",
		"desc": "지원을 부르면 쓴 게이지가 {d}칸 되돌아옵니다.",
		"show": {"d": 0.35},
		"on": [{"event": "call", "do": "gauge", "amount": "d"}]},
	"swift_bond": {"line": "swift", "line2": "bond", "name": "끝까지 남는 카메라", "needs": [["swift_sprint", "swift_rally", "swift_reflex"], ["bond_deathless", "bond_footing", "bond_dash", "bond_flash"]],
		"tie": "리샤가 물러서지 않는 자리에서는 보든도 카메라를 끄지 않습니다.",
		"desc": "체력이 절반보다 낮으면 이동 속도가 {d} 빨라지고, 받는 피해가 {d} 줄어듭니다.",
		"show": {"d": {"base": 0.12, "percent": true}},
		"stats": [{"stat": "move_speed", "add": "d", "when": {"hp_below": 0.5}}, {"stat": "damage_taken", "add": -0.12, "when": {"hp_below": 0.5}}]},
	# ── 체셔와 이스카제나: 다른 아홉 사람과 하나씩, 그리고 서로 ──
	"cards_soul": {"line": "cards", "line2": "soul", "name": "유령이 나오는 마술", "needs": [["cards_dash", "cards_hide", "cards_ambush", "cards_e"], ["soul_q", "soul_dash", "soul_spree"]],
		"tie": "체셔의 무대에 이스카제나의 영혼들이 몰래 출연합니다. 관객만 모릅니다.",
		"desc": "적을 쓰러뜨리면 카드 2장이 영혼과 함께 가까운 적에게 날아가 한 장마다 {d}의 피해를 줍니다. 0.5초에 한 번만 날아갑니다.",
		"show": {"d": {"base": 34, "flat": true}},
		"on": [{"event": "kill", "cooldown": 0.5, "do": "arrows", "count": 2, "other": true, "hit": "d"}]},
	"cards_edge": {"line": "cards", "line2": "edge", "name": "칼 던지기 묘기", "needs": [["cards_attack", "cards_q", "cards_deal"], ["edge_call", "edge_support", "edge_exit", "edge_e"]],
		"tie": "체셔가 던진 카드 한가운데를 백하의 검이 꿰뚫습니다. 연습은 한 번도 하지 않았습니다.",
		"desc": "{Q기술}을(를) 쓴 뒤 3초 동안 치명타를 낼 확률이 {d} 늘어납니다.",
		"show": {"d": {"base": 0.12, "percent": true}},
		"on": [{"event": "throw", "do": "grant", "data": {"time": 3.0, "stats": [{"stat": "crit", "flat": "d"}]}}]},
	"cards_venom": {"line": "cards", "line2": "venom", "name": "메뉴는 비밀", "needs": [["cards_magic", "cards_encore", "cards_wild"], ["venom_call", "venom_drink", "venom_peer", "venom_snack"]],
		"tie": "체셔는 저녁 메뉴를 절대 묻지 않습니다. 모르고 먹는 편이 재미있어서입니다. 플로레인은 그런 날만 고추를 더 넣습니다.",
		"desc": "{Q기술}을(를) 쓰면 주변의 적이 매운맛을 봅니다. 0.5초마다 {d}의 피해를 줍니다. 2초에 한 번만 일어납니다.",
		"show": {"d": {"base": 6, "flat": true}},
		"on": [{"event": "throw", "cooldown": 2.0, "do": "area", "radius": 4.0, "status": "hangover", "power": "d", "look": "venom"}]},
	"cards_swift": {"line": "cards", "line2": "swift", "name": "마술 비법 공개 방송", "needs": [["cards_haste", "cards_tempo", "cards_finale", "cards_curtain"], ["swift_haste", "swift_evasion", "swift_rally", "swift_hustle", "swift_onair"]],
		"tie": "보든은 비법을 밝히겠다며 방송을 켭니다. 방송이 끝나면 번번이 지갑이 사라져 있습니다.",
		"desc": "공격을 피하면 {Q기술}와(과) {E}의 재사용 대기시간이 {d}초 줄어듭니다. 1초에 한 번만 줄어듭니다.",
		"show": {"d": {"base": 1.0}},
		"on": [{"event": "evade", "cooldown": 1.0, "do": "refund", "slot": "both", "amount": "d"}]},
	"bond_soul": {"line": "bond", "line2": "soul", "name": "물어보고 잡는 손", "needs": [["bond_magic", "bond_deathless", "bond_laststand"], ["soul_magic", "soul_feast", "soul_last", "soul_plea"]],
		"tie": "리샤는 늘 먼저 손을 내밉니다. 이스카제나는 요즘 손을 잡기 전에 먼저 물어보는 법을 배웁니다.",
		"desc": "체력이 절반 아래일 때 공격을 막으면 보호막을 {d} 얻습니다. 3초에 한 번만 얻습니다.",
		"show": {"d": {"base": 6}},
		"on": [{"event": "guard", "when": {"hp_below": 0.5}, "cooldown": 3.0, "do": "shield", "amount": "d"}]},
	"mirage_soul": {"line": "mirage", "line2": "soul", "name": "내년에도 필 꽃", "needs": [["mirage_despair", "mirage_lament", "mirage_kiss"], ["soul_attack", "soul_avenge", "soul_call", "soul_e"]],
		"tie": "꽃이 지는 걸 못 견디는 이스카제나에게, 브린은 내년에 꽃이 필 자리를 미리 보여 줍니다.",
		"desc": "약화된 적을 쓰러뜨리면 영혼이 터져 주변에 {d}의 피해를 줍니다. 0.4초에 한 번만 터집니다.",
		"show": {"d": {"base": 46, "flat": true}},
		"on": [{"event": "kill", "when": {"status": "weak"}, "cooldown": 0.4, "do": "area", "at": "target", "radius": 2.8, "hit": "d", "look": "soul"}]},
	"frost_soul": {"line": "frost", "line2": "soul", "name": "길 잃은 영혼의 길잡이", "needs": [["frost_attack", "frost_dash", "frost_call", "frost_e"], ["soul_brink", "soul_pulse", "soul_reach"]],
		"tie": "로빈의 정령들은 길 잃은 영혼을 보면 앞장서서 날아갑니다. 로빈은 말없이 그 뒤를 따라갑니다.",
		"desc": "체력이 절반 아래면 적을 때릴 때마다 정령이 {d}번 꼬입니다. 0.5초에 한 번만 꼬입니다.",
		"show": {"d": {"base": 2}},
		"on": [{"event": "hit", "when": {"hp_below": 0.5}, "cooldown": 0.5, "do": "status", "status": "chill", "stacks": "d"}]},
	"storm_cards": {"line": "storm", "line2": "cards", "name": "고쳐 쓰는 마술 도구", "needs": [["storm_bounce", "storm_reflex", "storm_voltage"], ["cards_haste", "cards_tempo", "cards_call"]],
		"tie": "체셔의 마술 도구가 고장 나면 루이가 고칩니다. 비법을 다 알게 됐지만 아무에게도 말하지 않습니다.",
		"desc": "{Q기술}을(를) 쓴 뒤 3초 동안 공격이 {d} 빨라집니다.",
		"show": {"d": {"base": 0.15, "percent": true}},
		"on": [{"event": "throw", "do": "grant", "data": {"time": 3.0, "stats": [{"stat": "attack_speed", "add": "d"}]}}]},
	"tide_cards": {"line": "tide", "line2": "cards", "name": "물 위의 무대", "needs": [["tide_attack", "tide_dash", "tide_rip", "tide_e"], ["cards_dash", "cards_hide", "cards_deal"]],
		"tie": "루벨리아가 물을 잔잔하게 재우면 체셔가 그 위에 무대를 차립니다. 맨 앞자리는 늘 오닉스의 차지입니다.",
		"desc": "대쉬를 마치면 물결이 퍼져 주변의 적을 밀쳐 내고 {d}의 피해를 줍니다. 2초에 한 번만 퍼집니다.",
		"show": {"d": {"base": 24, "flat": true}},
		"on": [{"event": "dash_end", "cooldown": 2.0, "do": "area", "radius": 2.8, "hit": "d", "push": 1.2, "look": "tide"}]},
	"bond_cards": {"line": "bond", "line2": "cards", "name": "제일 잘 속는 관객", "needs": [["bond_q", "bond_bearing", "bond_dash"], ["cards_ambush", "cards_encore", "cards_magic"]],
		"tie": "리샤는 같은 마술을 열 번 봐도 열 번 놀랍니다. 체셔는 새 마술이 생기면 리샤부터 찾아갑니다.",
		"desc": "{Q기술}을(를) 쓴 뒤 2초 동안 받는 피해가 {d} 줄어듭니다.",
		"show": {"d": {"base": 0.12, "percent": true}},
		"on": [{"event": "throw", "do": "grant", "data": {"time": 2.0, "stats": [{"stat": "damage_taken", "add": -0.12}]}}]},
	"mirage_cards": {"line": "mirage", "line2": "cards", "name": "판돈은 포도 한 송이", "needs": [["mirage_life", "mirage_league", "mirage_surrender"], ["cards_wild", "cards_deal", "cards_attack"]],
		"tie": "브린은 내기를 좋아하지 않지만 체셔와는 가끔 카드를 칩니다. 판돈은 포도 한 송이, 지금까지는 브린이 모두 졌습니다.",
		"desc": "등 뒤에서 때린 적이 약화됩니다. 약화된 적에게 주는 피해도 {d} 늘어납니다.",
		"show": {"d": {"base": 0.08, "percent": true}},
		"stats": [{"stat": "damage", "add": "d", "when": {"status": "weak"}}],
		"on": [{"event": "hit", "when": {"back": true}, "do": "status", "status": "weak"}]},
	"debt_cards": {"line": "debt", "line2": "cards", "name": "이자는 카드로", "needs": [["debt_misfortune", "debt_urge", "debt_rage", "debt_collector"], ["cards_finale", "cards_haste", "cards_call"]],
		"tie": "시리우스는 체셔에게 이자를 카드로 받은 적이 있습니다. 트럼프 카드였습니다. 지금도 보관하고 있습니다.",
		"desc": "{Q기술}을(를) 쓰면 주변의 적에게 {d}의 채무를 지웁니다. 2초에 한 번만 지웁니다.",
		"show": {"d": {"base": 36, "flat": true}},
		"on": [{"event": "throw", "cooldown": 2.0, "do": "area", "radius": 4.0, "status": "debt", "power": "d", "look": "debt"}]},
	"frost_cards": {"line": "frost", "line2": "cards", "name": "정령이 고른 카드", "needs": [["frost_burst", "frost_ravenous", "frost_crop"], ["cards_attack", "cards_q", "cards_magic", "cards_call"]],
		"tie": "관객이 고른 카드를 맞히는 마술은 로빈 앞에서 통하지 않습니다. 정령이 먼저 알려 주기 때문입니다.",
		"desc": "카드에 맞은 적에게 정령이 {d}번 꼬입니다.",
		"show": {"d": {"base": 1}},
		"on": [{"event": "effect_hit", "when": {"tag": "card"}, "do": "status", "status": "chill", "stacks": "d"}]},
	"storm_soul": {"line": "storm", "line2": "soul", "name": "밤새 켜 두는 등불", "needs": [["storm_cloud", "storm_swell", "storm_double", "storm_dynamo"], ["soul_feast", "soul_thrill", "soul_reach"]],
		"tie": "루이가 이스카제나의 램프를 손봐 주었습니다. 이제 밤새 켜 두어도 꺼지지 않습니다.",
		"desc": "적을 쓰러뜨리면 그 자리에서 번개가 2번 튀어 {d}의 피해를 줍니다. 0.5초에 한 번만 튑니다.",
		"show": {"d": {"base": 40, "flat": true}},
		"on": [{"event": "kill", "cooldown": 0.5, "do": "chain", "jumps": 2, "range": 5.0, "damage": "d"}]},
	"tide_soul": {"line": "tide", "line2": "soul", "name": "물가의 배웅", "needs": [["tide_bounty", "tide_boil", "tide_treasure"], ["soul_feast", "soul_last", "soul_magic"]],
		"tie": "떠나고 싶다는 영혼이 있으면 이스카제나는 물가로 갑니다. 루벨리아가 함께 손을 흔들어 줍니다.",
		"desc": "체력이 절반 아래인 채로 전투를 이기면 체력을 {d} 회복합니다.",
		"show": {"d": {"base": 5}},
		"on": [{"event": "room_end", "when": {"hp_below": 0.5}, "do": "heal", "amount": "d"}]},
	"debt_soul": {"line": "debt", "line2": "soul", "name": "산 사람의 몫", "needs": [["debt_vengeance", "debt_harvest", "debt_frenzy"], ["soul_spree", "soul_avenge", "soul_brink"]],
		"tie": "시리우스는 떠난 사람의 빚을 묻지 않습니다. 이스카제나는 그 말을 듣고 시리우스를 조금 좋아하게 됐습니다.",
		"desc": "적을 쓰러뜨리면 주변의 적에게 {d}의 채무를 지웁니다. 0.5초에 한 번만 지웁니다.",
		"show": {"d": {"base": 36, "flat": true}},
		"on": [{"event": "kill", "cooldown": 0.5, "do": "area", "at": "target", "radius": 3.0, "status": "debt", "power": "d", "look": "debt"}]},
	"edge_soul": {"line": "edge", "line2": "soul", "name": "이름을 묻는 검", "needs": [["edge_pressure", "edge_instinct", "edge_cleankill", "edge_sure"], ["soul_attack", "soul_q", "soul_dash"]],
		"tie": "백하는 검을 뽑기 전에 상대의 이름을 묻습니다. 이스카제나는 그 이름을 대신 기억해 줍니다.",
		"desc": "체력이 절반 아래면 치명타의 피해가 원래 피해의 {d}만큼 더 커집니다.",
		"show": {"d": {"base": 0.4, "percent": true}},
		"stats": [{"stat": "crit_damage", "flat": "d", "when": {"hp_below": 0.5}}]},
	"venom_soul": {"line": "venom", "line2": "soul", "name": "한 자리 더 차린 밥상", "needs": [["venom_outlook", "venom_vintage", "venom_party"], ["soul_thrill", "soul_pulse", "soul_last"]],
		"tie": "플로레인은 이스카제나가 오는 날이면 빈자리에도 수저를 놓습니다. 누가 앉는지는 묻지 않습니다.",
		"desc": "체력이 절반 아래일 때 맞으면, 때린 적이 매운맛을 {d}번 봅니다. 0.5초마다 2.7의 피해를 줍니다.",
		"show": {"d": {"base": 2}},
		"on": [{"event": "hurt", "when": {"hp_below": 0.5}, "cooldown": 0.5, "do": "status", "who": "attacker", "status": "hangover", "power": 6, "stacks": "d"}]},
	"swift_soul": {"line": "swift", "line2": "soul", "name": "심령 특집 방송", "needs": [["swift_strike", "swift_guard", "swift_sprint", "swift_reflex"], ["soul_dash", "soul_call", "soul_spree"]],
		"tie": "보든의 심령 특집은 역대 최고 시청자 수를 기록했습니다. 접속한 사람보다 시청자가 더 많았습니다.",
		"desc": "적을 쓰러뜨리면 2초 동안 공격이 {d}, 이동이 15% 빨라집니다.",
		"show": {"d": {"base": 0.12, "percent": true}},
		"on": [{"event": "kill", "do": "grant", "data": {"time": 2.0, "stats": [{"stat": "attack_speed", "add": "d"}, {"stat": "move_speed", "add": 0.15}]}}]},
}

const AWAKEN := {
	"storm": {"line": "storm", "name": "멈추지 않는 전류", "desc": "번개에 맞은 적이 반드시 감전되고, 감전이 터질 때마다 가까운 적 {n}명에게 번개가 옮겨 가 {d}의 피해를 줍니다.",
		"show": {"d": {"base": 70, "flat": true}, "n": 3},
		"on": [{"event": "effect_hit", "when": {"tag": "lightning"}, "do": "status", "status": "jolt", "power": "d"}, {"event": "jolted", "do": "chain", "damage": "d", "jumps": "n"}]},
	"tide": {"line": "tide", "name": "바다가 따르는 사람", "desc": "밀쳐 낸 적이 물결이 되어 주변의 적까지 밀쳐 내고 {d}의 피해를 줍니다. 0.5초에 한 번만 일어납니다.",
		"show": {"d": {"base": 80, "flat": true}},
		"on": [{"event": "shove", "cooldown": 0.5, "do": "area", "at": "target", "radius": 3.6, "hit": "d", "push": 1.4}]},
	"bond": {"line": "bond", "name": "놓지 않는 손", "desc": "공격을 막거나 탄환을 튕겨 내면 보호막을 {d} 얻고, 1초 동안 다치지 않습니다. 3초에 한 번만 일어납니다.",
		"show": {"d": 10},
		"on": [{"event": "guard", "cooldown": 3.0, "do": "shield", "amount": "d", "time": 1.0}, {"event": "deflect", "cooldown": 3.0, "do": "shield", "amount": "d", "time": 1.0}]},
	"mirage": {"line": "mirage", "name": "가시화원의 주인", "desc": "약화된 적이 쓰러지면 주변의 적이 {d}초 동안 매혹됩니다. 보스에게는 통하지 않는 대신, 약화된 보스에게 주는 피해가 25% 늘어납니다.",
		"show": {"d": 2.0},
		"stats": [{"stat": "damage", "add": 0.25, "when": {"boss": true, "status": "weak"}}, {"stat": "effect_damage", "add": 0.25, "when": {"boss": true, "status": "weak"}}],
		"on": [{"event": "kill", "when": {"status": "weak"}, "cooldown": 1.5, "do": "stun", "time": "d", "radius": 4.0, "at": "target"}]},
	"debt": {"line": "debt", "name": "거두는 자", "desc": "채무가 터지면 그 피해의 {d}만큼이 가까운 적 2명에게 새 채무로 옮겨 갑니다.",
		"show": {"d": {"base": 0.45, "percent": true}},
		"on": [{"event": "burst", "when": {"applied": "debt"}, "do": "pass_on", "ratio": "d", "count": 2}]},
	"edge": {"line": "edge", "name": "뽑아 든 청명", "desc": "치명타를 낼 때마다 검 한 자루가 뒤따라 {d}의 피해를 줍니다. 0.4초에 한 번만 날아갑니다.",
		"show": {"d": {"base": 80, "flat": true}},
		"on": [{"event": "crit", "cooldown": 0.4, "do": "arrows", "count": 1, "hit": "d", "crit": 0.25}]},
	"venom": {"line": "venom", "name": "숲의 맛을 잇는 사람", "desc": "매운맛이 다섯 번 쌓인 적에게서 매운맛이 주변으로 {n}번 번지고, 체력을 {h} 회복합니다.",
		"show": {"n": 4, "h": 2.0},
		"on": [{"event": "peak", "when": {"applied": "hangover"}, "do": "area", "at": "target", "radius": 4.0, "hit": 20, "status": "hangover", "power": 12, "stacks": "n"}, {"event": "peak", "when": {"applied": "hangover"}, "cooldown": 1.0, "do": "heal", "amount": "h"}]},
	"frost": {"line": "frost", "name": "세 정령의 벗", "desc": "정령이 여섯만 꼬여도 적이 붙들리고, 그때마다 주변에 {d}의 피해를 줍니다. 붙들리지 않는 보스에게도 피해는 들어갑니다.",
		"show": {"d": {"base": 160, "flat": true}},
		"stats": [{"stat": "chill_peak", "flat": -4.0}],
		"on": [{"event": "peak", "when": {"applied": "chill"}, "do": "area", "at": "target", "radius": 2.6, "hit": "d"}]},
	"cards": {"line": "cards", "name": "끝나지 않는 무대", "desc": "{Q기술}(이)나 {E}을(를) 쓸 때마다 카드 4장이 날아가 한 장마다 {d}의 피해를 주고, 다른 쪽 기술의 재사용 대기시간이 {n}초 줄어듭니다.",
		"show": {"d": {"base": 60, "flat": true}, "n": 2.0},
		"on": [{"event": "throw", "cooldown": 0.5, "do": "arrows", "count": 4, "hit": "d"}, {"event": "throw", "cooldown": 0.5, "do": "refund", "slot": "e", "amount": "n"},
			{"event": "e_end", "cooldown": 0.5, "do": "arrows", "count": 4, "hit": "d"}, {"event": "e_end", "cooldown": 0.5, "do": "refund", "slot": "q", "amount": "n"}]},
	"soul": {"line": "soul", "name": "떠나지 않는 사랑", "desc": "적이 쓰러지면 그 영혼이 가까운 적 2명에게 달려들어 {d}의 피해를 줍니다. 체력이 절반 아래면 받는 피해가 20% 줄어듭니다.",
		"show": {"d": {"base": 115, "flat": true}},
		"stats": [{"stat": "damage_taken", "add": -0.2, "when": {"hp_below": 0.5}}],
		"on": [{"event": "kill", "cooldown": 0.3, "do": "arrows", "count": 2, "other": true, "hit": "d"}]},
	"swift": {"line": "swift", "name": "실시간 특종", "desc": "대쉬를 마치거나 공격을 피하면 2초 동안 모든 피해와 공격 속도가 {d} 늘어납니다.",
		"show": {"d": {"base": 0.18, "percent": true}},
		"on": [{"event": "dash_end", "do": "grant", "data": {"time": 2.0, "stats": [{"stat": "damage", "add": "d"}, {"stat": "attack_speed", "add": "d"}]}}, {"event": "evade", "do": "grant", "data": {"time": 2.0, "stats": [{"stat": "damage", "add": "d"}, {"stat": "attack_speed", "add": "d"}]}}]},
}


static func need_of(line: String) -> int:
	return WAKE[line]


## 이 사람의 모든 단계: [[유물의 수, 출처, 이름], …]. 끝은 초월
static func ladder(line: String) -> Array:
	var out: Array = []
	for at: int in Steps.AT[line]:
		out.append([at, "awaken", line] if at == need_of(line) else [at, "step", "%s_%d" % [line, at]])
	out.append([Steps.TOP[line], "zenith", line])
	return out


## 다음에 열릴 단계. 없으면 빈 배열. 이미 두 사람이 각성했으면 각성부터는 열리지 않는다
static func next_of(ids: Array, line: String) -> Array:
	var count := count_of(ids, line)
	for step: Array in ladder(line):
		if step[0] > count:
			return [] if step[0] >= need_of(line) and not line in awake(ids) and awake(ids).size() >= MOST_AWAKE else step
	return []


## 단계나 공명을 부르는 말
static func kind_of(source: String) -> String:
	return {"awaken": "각성", "zenith": "초월", "step": "조력"}.get(source, "공명")


## 각성에 세는 유물의 수. 융합 유물은 두 사람 모두에게 센다
static func count_of(ids: Array, line: String) -> int:
	return ids.filter(func(id: String) -> bool: return Relics.ALL.has(id) and (Relics.ALL[id]["line"] == line or Relics.ALL[id].get("line2", "") == line)).size()


## 이 유물들로 켜지는 것: [[출처, 이름], …]
static func active(ids: Array) -> Array:
	var out: Array = []
	for id: String in RESONANCE:
		if RESONANCE[id]["needs"].all(func(group: Array) -> bool: return group.any(func(one: String) -> bool: return one in ids)):
			out.append(["resonance", id])
	var woken := awake(ids)
	for line: String in AWAKEN:
		var count := count_of(ids, line)
		for step: Array in ladder(line):
			if count >= step[0] and (step[0] < need_of(line) or line in woken):
				out.append([step[1], step[2]])
	return out


## 각성한 사람들. 유물을 얻은 순서대로 세어 먼저 채운 MOST_AWAKE명까지만
static func awake(ids: Array) -> Array[String]:
	var out: Array[String] = []
	var count := {}
	for id: String in ids:
		if not Relics.ALL.has(id):
			continue
		for line: String in [Relics.ALL[id]["line"], Relics.ALL[id].get("line2", "")]:
			if AWAKEN.has(line):
				count[line] = int(count.get(line, 0)) + 1
				if count[line] == need_of(line) and out.size() < MOST_AWAKE:
					out.append(line)
	return out


## 이 유물이 들어가는 공명들
static func of_relic(id: String) -> Array[String]:
	var out: Array[String] = []
	for key: String in RESONANCE:
		if RESONANCE[key]["needs"].any(func(group: Array) -> bool: return id in group):
			out.append(key)
	return out


## 유물을 새로 고르면(replace는 사라진다) 켜질 것과, 꺼질 것
static func change(mods: Mods, id: String, replace: String = "") -> Dictionary:
	var ids: Array = mods.of_source("relic").map(func(e: Dictionary) -> String: return e["id"])
	var before := active(ids)
	ids.erase(replace)
	if not id in ids:
		ids.append(id)
	var after := active(ids)
	return {"on": after.filter(func(item: Array) -> bool: return not item in before), "off": before.filter(func(item: Array) -> bool: return not item in after)}


## 유물 하나가 없어지면 켜질 것과 꺼질 것. 각성은 두 사람까지라서, 하나가 꺼지면 기다리던 다른 각성이 켜질 수 있다
static func without(mods: Mods, id: String) -> Dictionary:
	var ids: Array = mods.of_source("relic").map(func(e: Dictionary) -> String: return e["id"])
	var before := active(ids)
	ids.erase(id)
	var after := active(ids)
	return {"on": after.filter(func(item: Array) -> bool: return not item in before), "off": before.filter(func(item: Array) -> bool: return not item in after)}


static func find(source: String, id: String) -> Dictionary:
	match source:
		"resonance":
			return RESONANCE.get(id, {})
		"step":
			return Steps.find(id)
		"zenith":
			return Steps.ZENITH.get(id, {})
	return AWAKEN.get(id, {})


## 상징 그림의 자리. 그림이 없으면 빈 글
static func art(source: String, id: String) -> String:
	# 단계와 초월은 따로 그린 상징이 없으면 각성의 상징을 함께 쓴다
	if source in ["step", "zenith"] and not ResourceLoader.exists("res://assets/icons/link/%s_%s.png" % [source, id]):
		return art("awaken", id.get_slice("_", 0))
	var path := "res://assets/icons/link/%s_%s.png" % [source, id]
	return path if ResourceLoader.exists(path) else ""


static func color(data: Dictionary) -> Color:
	var one: Color = Relics.LINES[data["line"]]["color"]
	return one.lerp(Relics.LINES[data["line2"]]["color"], 0.5) if data.has("line2") else one

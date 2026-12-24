class_name Regions
extends RefCounted
## 지역 4곳. first: 첫 구역 번호, rooms: 구역 수(마지막은 보스, 그 앞은 상점), budget: 편성 배율, elite: 정예 확률,
## widths: 지도 한 층의 방 수(최소, 최대), blue: 파란색 보상 비율, sea: 방의 바깥이 바다, mids: 중간 보스로 나올 적, bosses: 하나를 고르는 보스 조합

const ALL: Array[Dictionary] = [
	{"id": "starfall", "name": "스타폴 시티", "first": 1, "rooms": 14, "budget": 1.0, "elite": 0.2, "elite_from": 6,
		"widths": [3, 4], "blue": 0.45, "first_empty": false, "color": Color(0.2, 0.23, 0.28),
		"sizes": [Vector2(12, 9), Vector2(13, 9), Vector2(11, 9)], "cuts": [0.0, 0.0, 3.0], "terrain": {"pillars": [0, 3], "sets": [["vents"], ["vents"], ["vents", "water"], ["water"], []], "boss": [[], ["water"]]},
		"hint": "기둥 뒤에서는 충격파와 광선을 맞지 않는다",
		"mids": ["sawbug", "turret"], "bosses": [["raider_red"], ["raider_blue"], ["raider_green"]], "boss_shard": 50, "boss_part": 10, "boss_first": "antimatter",
		"story": {"who": "표류 정비사", "text": "(임시) 멈춘 승강기 옆에서 누군가 공구를 정리하고 있다.", "choices": [
			{"title": "상처를 맡긴다", "text": "체력 42 회복", "give": {"type": "heal", "amount": 42}},
			{"title": "기록을 받는다", "text": "기록 조각 50", "give": {"type": "shard", "amount": 50}},
			{"title": "삯을 받는다", "text": "크레딧 100", "give": {"type": "credits", "amount": 100}}]}},
	{"id": "ohsone", "name": "오숀", "first": 15, "rooms": 10, "budget": 1.35, "elite": 0.3, "elite_from": 1,
		"widths": [3, 4], "blue": 0.40, "first_empty": true, "color": Color(0.14, 0.25, 0.27), "sea": true,
		"sizes": [Vector2(12, 9), Vector2(13, 9), Vector2(12, 10)], "cuts": [0.0, 3.0, 4.0], "terrain": {"pillars": [0, 3], "sets": [["water"], ["water", "water"], ["water", "geyser"], ["geyser"], ["water", "vents"]], "boss": [["water"], ["water", "water"]]},
		"hint": "얕은 물은 건널 수 있지만 젖으면 느려진다. 젖은 적은 번개와 서리에 약하다",
		"mids": ["crab", "seeker"], "bosses": [["serpent_mystic"]], "boss_shard": 100, "boss_part": 20, "boss_first": "floatstone",
		"story": {"who": "노점 요리사", "text": "(임시) 물가의 노점에서 따뜻한 김이 오른다.", "choices": [
			{"title": "진한 국물", "text": "유물 2개의 등급이 오름", "give": {"type": "rarity_up", "amount": 2}},
			{"title": "든든한 죽", "text": "유물 4개의 레벨 +1", "give": {"type": "resonance", "amount": 4, "random": true}},
			{"title": "상쾌한 음료", "text": "다음 유물의 등급이 오름", "give": {"type": "mod", "id": "bright_thread"}}]}},
	{"id": "akitsu", "name": "아키츠", "first": 25, "rooms": 12, "budget": 1.7, "elite": 0.4, "elite_from": 1,
		"widths": [3, 4], "blue": 0.33, "first_empty": true, "color": Color(0.24, 0.17, 0.26),
		"sizes": [Vector2(13, 9), Vector2(14, 9), Vector2(12, 10)], "cuts": [0.0, 2.0], "terrain": {"pillars": [0, 3], "sets": [["lava"], ["lava", "lava"], ["lava", "water"], ["lava", "vents"], ["vents"]], "boss": [["lava"], ["lava", "water"]]},
		"hint": "쇳물에 적을 밀어 넣을 수 있다. 젖으면 덜 뜨겁다",
		"mids": ["katana", "guard"], "bosses": [["pack_spear", "pack_axe"]], "boss_shard": 150, "boss_part": 30, "boss_first": "fine_beans",
		"story": {"who": "은퇴한 항해사", "text": "(임시) 낡은 간판 아래 항해사가 옛 지도를 접는다.", "choices": [
			{"title": "보류 신청서", "text": "긴급 회수 보류를 모두 채움", "give": {"type": "revive", "fill": true}},
			{"title": "점적 팩 묶음", "text": "구역에 들어갈 때 회복 (구역 3번)", "give": {"type": "mod", "id": "drip"}},
			{"title": "질긴 육포", "text": "공격 피해 +30% (전투 6번)", "give": {"type": "mod", "id": "attack_jerky"}}]}},
	# 외우주: 중앙과 통로 5개. rooms는 쓰지 않는다
	{"id": "outer", "name": "외우주", "first": 37, "rooms": 0, "budget": 2.0, "elite": 0.5, "elite_from": 1,
		"widths": [1, 1], "blue": 0.0, "first_empty": false, "color": Color(0.1, 0.1, 0.2),
		"sizes": [Vector2(11, 8), Vector2(12, 8)], "cuts": [2.0, 3.0], "terrain": {"pillars": [0, 2], "sets": [["gaps"], ["gaps"], ["vents"], ["gaps", "water"]], "boss": [[]]},
		"hint": "갈라진 틈은 대쉬로 건넌다. 적을 밀어 떨어뜨릴 수 있다",
		"mids": ["priest", "angel"], "bosses": [["light_source"]], "boss_shard": 250, "boss_part": 50, "boss_first": "antimatter"},
]

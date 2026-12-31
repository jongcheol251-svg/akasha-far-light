class_name Regions
extends RefCounted
## 지역 5곳. first: 첫 구역 번호, rooms: 구역 수(마지막은 보스, 그 앞은 상점), budget: 편성 배율, elite: 정예 확률,
## widths: 지도 한 층의 방 수(최소, 최대), blue: 파란색 보상 비율, sea: 방의 바깥이 바다, mids: 중간 보스로 나올 적, tips: 그 지역에서 판이 끝나면 하나씩 보여 주는 도움말, bosses: 하나를 고르는 보스 조합

## 마지막 지역(외우주)의 번호
const LAST := 4

const ALL: Array[Dictionary] = [
	{"id": "starfall", "name": "스타폴 시티", "first": 1, "rooms": 11, "budget": 1.0, "elite": 0.2, "elite_from": 5,
		"widths": [3, 4], "blue": 0.45, "first_empty": false, "color": Color(0.2, 0.23, 0.28),
		"sizes": [Vector2(12, 9), Vector2(13, 9), Vector2(11, 9)], "cuts": [0.0, 0.0, 3.0], "terrain": {"pillars": [0, 3], "sets": [["vents"], ["vents", "giant"], ["giant"], ["water", "giant"], ["vents", "water"]], "boss": [[], ["water"]]},
		"tips": ["충격파와 광선은 기둥 뒤에 숨어 피할 수 있습니다.", "보라색 공격은 막을 수 없습니다. 하얗게 빛나는 순간 대쉬로 피하세요.", "바닥에서 솟는 불기둥에는 적도 다칩니다. 적을 유인해 보세요.", "지즈 거신의 로켓 주먹에는 적도 맞고 기절합니다. 보라색 자리로 적을 끌고 갔다가 빠져나오세요."],
		"mids": ["sawbug", "turret"], "bosses": [["raider_red"], ["raider_blue"], ["raider_green"]], "boss_shard": 50, "boss_part": 10, "boss_first": "antimatter"},
	{"id": "ohsone", "name": "오숀", "first": 12, "rooms": 11, "budget": 1.35, "elite": 0.3, "elite_from": 1,
		"widths": [3, 4], "blue": 0.40, "first_empty": true, "color": Color(0.14, 0.25, 0.27), "sea": true,
		"sizes": [Vector2(12, 9), Vector2(13, 9), Vector2(12, 10)], "cuts": [0.0, 3.0, 4.0], "terrain": {"pillars": [0, 3], "sets": [["flood"], ["flood", "water"], ["flood", "geyser"], ["water", "geyser"], ["flood"]], "boss": [["water"], ["water", "water"]]},
		"tips": ["밀물은 물빛 빗금이 그어진 쪽으로 들어옵니다. 물에 오래 서 있으면 점점 느려지다 익사합니다. 적도 마찬가지이니 물가에 붙잡아 두세요.", "익사는 물에서 나오면 바로 멈춥니다. 물에 사는 적은 익사하지 않습니다.", "물에 젖은 적은 번개와 서리에 약합니다.", "해일은 막을 수 없습니다. 기둥 뒤에 숨거나, 물마루가 닿는 순간 대쉬로 통과하세요.", "물뱀의 머리가 솟아 있는 동안에는 보스가 다치지 않습니다. 머리부터 노리세요."],
		"mids": ["crab", "seeker"], "bosses": [["leviathan"], ["serpent_mystic"]], "boss_shard": 100, "boss_part": 20, "boss_first": "floatstone"},
	# 거대한 나무와 옛 엘프 왕국의 폐허가 덮은 행성. 제국의 벌목과 엘프의 저항 사이를 지난다(위키의 무툴루스 행성)
	{"id": "mutulus", "name": "무툴루스", "first": 23, "rooms": 11, "budget": 1.62, "elite": 0.35, "elite_from": 1,
		"widths": [3, 4], "blue": 0.36, "first_empty": true, "color": Color(0.14, 0.22, 0.14),
		"sizes": [Vector2(12, 9), Vector2(13, 9), Vector2(12, 10)], "cuts": [0.0, 3.0, 4.0], "terrain": {"pillars": [1, 4], "sets": [["blooms", "bombing"], ["roots", "bombing"], ["blooms", "wrath"], ["blooms", "roots"], ["wrath", "water"], ["bombing", "water"]], "boss": [["blooms"], ["roots"]]},
		"tips": ["비명꽃은 누구든 가까이 가면 비명을 지릅니다. 적을 꽃 곁으로 데려가 기절시켜 보세요.", "땅이 갈라지며 솟는 뿌리에는 적도 다칩니다. 금이 간 줄을 보고 옆으로 비켜서세요.", "나무가 흔들리면 멈추지 말고 계속 움직이세요. 가시 기둥은 서 있던 자리에서 솟습니다.", "자귀뿌리는 쓰러진 자리에서 소리낭이 터집니다. 터지기 전에 물러나면 주변의 적만 기절합니다.", "파수목이 심은 묘목은 다 자라기 전에 베어 내세요. 다 자라면 파수목의 체력이 차오릅니다.", "심문관의 낙인은 터지기 직전에 자리가 굳습니다. 그때 옆으로 비켜서세요. 여럿이면 서로 떨어져 있는 편이 좋습니다."],
		"mids": ["griffin", "cockatrice", ["merc_spear", "merc_axe"]], "bosses": [["elder_treant"], ["grand_inquisitor"]], "boss_shard": 125, "boss_part": 25, "boss_first": "floatstone"},
	{"id": "akitsu", "name": "아키츠", "first": 34, "rooms": 11, "budget": 1.7, "elite": 0.4, "elite_from": 1,
		"widths": [3, 4], "blue": 0.33, "first_empty": true, "color": Color(0.24, 0.17, 0.26),
		"sizes": [Vector2(13, 9), Vector2(14, 9), Vector2(12, 10)], "cuts": [0.0, 2.0], "terrain": {"pillars": [0, 3], "sets": [["belts", "lava"], ["belts", "eruption"], ["belts", "lava", "eruption"], ["belts", "lava", "water"], ["belts", "belts"]], "boss": [["lava"], ["lava", "water"]]},
		"tips": ["운반대는 위에 선 모두를 실어 나릅니다. 깜박이면 곧 반대로 움직입니다.", "솟아오른 용암 위에서는 느려지고 계속 다칩니다. 바닥이 달아오르면 넓은 쪽으로 비켜서세요.", "적을 쇳물에 밀어 넣을 수 있습니다. 몸이 젖어 있으면 쇳물에 덜 다칩니다.", "경비병은 앞쪽이 단단합니다. 옆이나 뒤에서 공격하세요.", "카밀라와 로렌츠는 체력을 함께 씁니다. 가까이 있는 쪽을 공격하세요."],
		"mids": ["katana", "guard"], "bosses": [["vamp_lady", "vamp_lord"], ["fox_miko"]], "boss_shard": 150, "boss_part": 30, "boss_first": "fine_beans"},
	# 외우주: 중앙과 통로 5개. rooms는 쓰지 않는다
	{"id": "outer", "name": "외우주", "first": 45, "rooms": 0, "budget": 2.0, "elite": 0.5, "elite_from": 1,
		"widths": [1, 1], "blue": 0.0, "first_empty": false, "color": Color(0.1, 0.1, 0.2),
		"sizes": [Vector2(11, 8), Vector2(12, 8)], "cuts": [2.0, 3.0], "terrain": {"pillars": [0, 2], "sets": [["echo"], ["wells", "echo"], ["echo", "echo"], ["wells"]], "boss": [[]]},
		"tips": ["중력 우물은 주변의 적도 끌어당깁니다. 적이 모이면 한꺼번에 공격하고, 터지기 전에 대쉬로 빠져나오세요.", "갈라진 틈은 대쉬로 건널 수 있습니다. 적을 밀어 떨어뜨릴 수도 있습니다.", "바닥의 이음매가 빛나면 그 조각이 떨어져 나갑니다. 위에 서 있으면 함께 실려 가고, 잠시 뒤 다시 돌아와 붙습니다.", "항로 좌표를 찾으면 남은 통로를 지나지 않고도 빛의 근원으로 갈 수 있습니다.", "빛의 근원은 한 번 쓰러진 뒤에도 다시 일어섭니다. 마지막까지 방심하지 마세요."],
		"mids": ["priest", "angel"], "bosses": [["light_source"]], "boss_shard": 250, "boss_part": 50, "boss_first": "antimatter"},
]

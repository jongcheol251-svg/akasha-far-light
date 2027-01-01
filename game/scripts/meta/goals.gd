class_name Goals
extends RefCounted
## 목표들. count는 진행도를 재는 이름(progress), need에 닿으면 보상을 한 번 받는다
## hard는 도전 목표: 화면에서 따로 모아 보이고 보상은 모두 반전 물질이다. 기준값은 초보 봇의 이긴 판 130번보다 어렵게 잡았다(studio/design/lobby.md)

const ALL := {
	"first_city": {"name": "도시 탈출", "desc": "스타폴 시티의 보스를 쓰러뜨리세요.", "count": "boss0", "need": 1, "reward": {"shard": 50}},
	"first_sea": {"name": "바다 건너", "desc": "오숀의 보스를 쓰러뜨리세요.", "count": "boss1", "need": 1, "reward": {"card": 3}},
	"first_forest": {"name": "숲을 지나", "desc": "무툴루스의 보스를 쓰러뜨리세요.", "count": "boss2", "need": 1, "reward": {"card": 3}},
	"first_town": {"name": "아키츠 돌파", "desc": "아키츠의 보스를 쓰러뜨리세요.", "count": "boss3", "need": 1, "reward": {"beans": 2}},
	"first_light": {"name": "먼 빛에 닿다", "desc": "빛의 근원에 처음으로 도달하세요.", "count": "wins", "need": 1, "reward": {"antimatter": 2}},
	"ten_lights": {"name": "익숙한 항로", "desc": "빛의 근원에 10번 도달하세요.", "count": "wins", "need": 10, "reward": {"fine_beans": 2}},
	"all_forms_win": {"name": "모든 방패", "desc": "서로 다른 장비 형태 4가지로 각각 빛의 근원에 도달하세요.", "count": "forms_won", "need": 4, "reward": {"antimatter": 5}},
	"heat_1": {"name": "첫 계약", "desc": "위험도 1 이상으로 빛의 근원에 도달하세요.", "count": "heat", "need": 1, "reward": {"floatstone": 2}},
	"heat_8": {"name": "위험 수당", "desc": "위험도 8 이상으로 빛의 근원에 도달하세요.", "count": "heat", "need": 8, "reward": {"floatstone": 3}},
	"heat_16": {"name": "특급 위험", "desc": "위험도 16 이상으로 빛의 근원에 도달하세요.", "count": "heat", "need": 16, "reward": {"fine_beans": 3}},
	"kills_1000": {"name": "정리 작업", "desc": "적을 모두 1,000명 쓰러뜨리세요.", "count": "kills", "need": 1000, "reward": {"card": 5}},
	"kills_10000": {"name": "대청소", "desc": "적을 모두 10,000명 쓰러뜨리세요.", "count": "kills", "need": 10000, "reward": {"antimatter": 2}},
	"all_lines": {"name": "수집가", "desc": "모험가 8명의 유물을 모두 만나 보세요.", "count": "lines", "need": 8, "reward": {"part": 100}},
	"relics_100": {"name": "보관 선반", "desc": "유물을 모두 100개 고르세요.", "count": "relics", "need": 100, "reward": {"shard": 300}},
	"upgrades_10": {"name": "개조 애호가", "desc": "개조 부품을 모두 10개 달고 탐사를 마치세요.", "count": "upgrades", "need": 10, "reward": {"part": 150}},
	"keepsakes_10": {"name": "주머니 가득", "desc": "소지품을 10개 모으세요.", "count": "keepsakes", "need": 10, "reward": {"beans": 3}},
	"keepsakes_all": {"name": "모두의 마음", "desc": "소지품을 40개 모으세요.", "count": "keepsakes", "need": 40, "reward": {"fine_beans": 2}},
	"forms_all": {"name": "장비 창고", "desc": "장비 형태를 4가지 여세요.", "count": "forms", "need": 4, "reward": {"floatstone": 2}},
	"works_10": {"name": "새 단장", "desc": "탐사선 공사를 10개 마치세요.", "count": "works", "need": 10, "reward": {"floatstone": 2}},
	"recorder_30": {"name": "항해 일지", "desc": "항해 기록기의 단계를 모두 합쳐 30까지 올리세요.", "count": "recorder", "need": 30, "reward": {"card": 10}},
	"egg_win": {"name": "빈손의 행운", "desc": "'선납한 균열 통행증'을 지니고 빛의 근원에 도달하세요.", "count": "egg", "need": 1, "reward": {"floatstone": 3}},
	"crew_3": {"name": "저마다의 항로", "desc": "모험가 3명으로 각각 빛의 근원에 도달하세요.", "count": "crew", "need": 3, "reward": {"antimatter": 3}, "hard": true},
	"crew_all": {"name": "모험단 전원 귀환", "desc": "모험가 11명 모두로 각각 빛의 근원에 도달하세요.", "count": "crew", "need": 11, "reward": {"antimatter": 12}, "hard": true},
	"crew_heat_8": {"name": "위험을 나눈 사이", "desc": "모험가 4명으로 각각 위험도 8 이상에서 빛의 근원에 도달하세요.", "count": "crew_8", "need": 4, "reward": {"antimatter": 6}, "hard": true},
	"heat_24": {"name": "돌아오지 못할 항로", "desc": "위험도 24 이상으로 빛의 근원에 도달하세요.", "count": "heat", "need": 24, "reward": {"antimatter": 6}, "hard": true},
	"heat_32": {"name": "먼 빛의 끝", "desc": "위험도 32 이상으로 빛의 근원에 도달하세요.", "count": "heat", "need": 32, "reward": {"antimatter": 10}, "hard": true},
	"clean_boss": {"name": "스치지도 못한 자", "desc": "지역 보스를 피해를 한 번도 받지 않고 쓰러뜨리세요.", "count": "clean", "need": 1, "reward": {"antimatter": 3}, "hard": true},
	"clean_all": {"name": "다섯 하늘의 무결점", "desc": "스타폴 시티, 오숀, 무툴루스, 아키츠, 외우주의 보스를 각각 피해 없이 쓰러뜨리세요. 한 탐사에서 모두 해내지 않아도 됩니다.", "count": "clean", "need": 5, "reward": {"antimatter": 12}, "hard": true},
	"flawless_12": {"name": "먼지 하나 없이", "desc": "한 탐사에서 피해를 받지 않고 이긴 전투를 12번 만드세요.", "count": "flawless", "need": 12, "reward": {"antimatter": 4}, "hard": true},
	"swift": {"name": "빛보다 먼저", "desc": "전투 시간 14분 안에 빛의 근원에 도달하세요.", "count": "swift", "need": 1, "reward": {"antimatter": 4}, "hard": true},
	"tough": {"name": "가벼운 상처", "desc": "한 탐사에서 받은 피해를 모두 합쳐 800 이하로 빛의 근원에 도달하세요.", "count": "tough", "need": 1, "reward": {"antimatter": 5}, "hard": true},
	"steady": {"name": "한 번도 쓰러지지 않고", "desc": "위험도 6 이상에서 긴급 소생을 쓰지 않고 빛의 근원에 도달하세요.", "count": "steady", "need": 1, "reward": {"antimatter": 4}, "hard": true},
	"frugal": {"name": "빈 장바구니", "desc": "상점에서 아무것도 사지 않고 빛의 근원에 도달하세요.", "count": "frugal", "need": 1, "reward": {"antimatter": 3}, "hard": true},
	"rush_4000": {"name": "다섯 순간", "desc": "5초 동안 피해를 4,000 이상 주세요.", "count": "rush", "need": 4000, "reward": {"antimatter": 4}, "hard": true},
	"chain_300": {"name": "끊어지지 않는 별줄기", "desc": "끊기지 않고 300번을 이어서 때리세요.", "count": "chain", "need": 300, "reward": {"antimatter": 4}, "hard": true},
	"rush_clear": {"name": "보스만 골라서", "desc": "보스 러시를 완주하세요.", "count": "rush_clears", "need": 1, "reward": {"antimatter": 6}, "hard": true},
	"rush_one": {"name": "도전장을 내밀다", "desc": "보스 러시에서 챌린지 보스를 쓰러뜨리세요.", "count": "challengers", "need": 1, "reward": {"antimatter": 4}, "hard": true},
	"rush_trinity": {"name": "합체 해제", "desc": "보스 러시를 떠나 스타폴 시티에서 기다리는 챌린지 보스를 쓰러뜨리세요.", "count": "challenger", "who": "trinity", "need": 1, "reward": {"antimatter": 2}, "hard": true},
	"rush_emperor_crab": {"name": "왕관을 내려놓다", "desc": "보스 러시를 떠나 오숀에서 기다리는 챌린지 보스를 쓰러뜨리세요.", "count": "challenger", "who": "emperor_crab", "need": 1, "reward": {"antimatter": 2}, "hard": true},
	"rush_forest_stag": {"name": "숲이 고개를 숙이다", "desc": "보스 러시를 떠나 무툴루스에서 기다리는 챌린지 보스를 쓰러뜨리세요.", "count": "challenger", "who": "forest_stag", "need": 1, "reward": {"antimatter": 3}, "hard": true},
	"rush_oni_boss": {"name": "술자리의 끝", "desc": "보스 러시를 떠나 아키츠에서 기다리는 챌린지 보스를 쓰러뜨리세요.", "count": "challenger", "who": "oni_boss", "need": 1, "reward": {"antimatter": 3}, "hard": true},
	"rush_void_god": {"name": "이름을 불러 주다", "desc": "보스 러시를 떠나 외우주에서 기다리는 챌린지 보스를 쓰러뜨리세요.", "count": "challenger", "who": "void_god", "need": 1, "reward": {"antimatter": 4}, "hard": true},
	"rush_five": {"name": "다섯 하늘의 정복자", "desc": "챌린지 보스 다섯을 각각 한 번씩 쓰러뜨리세요.", "count": "challengers", "need": 5, "reward": {"antimatter": 15}, "hard": true},
	"together": {"name": "나란히 선 별", "desc": "둘 이상이 함께 위험도 4 이상으로 빛의 근원에 도달하세요.", "count": "together", "need": 1, "reward": {"antimatter": 4}, "hard": true},
}


static func progress(save: Save, id: String) -> int:
	var totals: Dictionary = save.data["totals"]
	match ALL[id]["count"]:
		"crew":
			return totals.get("hero_heat", {}).size()
		"rush_clears":
			return save.data["rush"]["clears"].size()
		"challengers":
			return save.data["rush"]["won"].size()
		"challenger":
			return int(save.data["rush"]["won"].get(ALL[id]["who"], 0))
		"crew_8":
			return totals.get("hero_heat", {}).values().filter(func(best: Variant) -> bool: return int(best) >= 8).size()
		"clean":
			return totals.get("clean", {}).size()
		"flawless", "swift", "tough", "steady", "frugal", "rush", "chain", "together":
			return int(totals.get(ALL[id]["count"], 0))
		"boss0":
			return int(totals.get("boss0", 0))
		"boss1":
			return int(totals.get("boss1", 0))
		"boss2":
			return int(totals.get("boss2", 0))
		"boss3":
			return int(totals.get("boss3", 0))
		"wins":
			return int(save.data["stats"]["wins"])
		"forms_won":
			return totals.get("forms_won", {}).size()
		"heat":
			return int(totals.get("heat", 0))
		"kills":
			return int(totals.get("kills", 0))
		"lines":
			return totals.get("lines", {}).size()
		"relics":
			return int(totals.get("relics", 0))
		"upgrades":
			return int(totals.get("upgrades", 0))
		"keepsakes":
			return save.data["keepsakes"].size()
		"forms":
			return Heroes.FORMS.keys().filter(func(f: String) -> bool: return int(save.data["forms"].get(f, 0)) > 0).size()
		"works":
			return save.data["works"].size()
		"recorder":
			var sum := 0
			for line: String in save.data["recorder"]:
				sum += int(save.data["recorder"][line])
			return sum
		"egg":
			return int(totals.get("egg", 0))
	push_error("모르는 목표 수: " + str(ALL[id]["count"]))
	return 0


static func can_claim(save: Save, id: String) -> bool:
	return ALL.has(id) and not save.data["goals"].has(id) and progress(save, id) >= ALL[id]["need"]


static func claim(save: Save, id: String) -> bool:
	if not can_claim(save, id):
		return false
	save.data["goals"][id] = true
	for money: String in ALL[id]["reward"]:
		save.gain(money, ALL[id]["reward"][money])
	return true

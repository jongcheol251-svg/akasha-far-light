class_name Goals
extends RefCounted
## 목표 20개. count는 진행도를 재는 이름(progress), need에 닿으면 보상을 한 번 받는다

const ALL := {
	"first_city": {"name": "도시 탈출", "desc": "스타폴 시티의 보스 격파", "count": "boss0", "need": 1, "reward": {"shard": 50}},
	"first_sea": {"name": "바다 건너", "desc": "오숀의 보스 격파", "count": "boss1", "need": 1, "reward": {"card": 3}},
	"first_town": {"name": "아키츠 돌파", "desc": "아키츠의 보스 격파", "count": "boss2", "need": 1, "reward": {"beans": 2}},
	"first_light": {"name": "먼 빛에 닿다", "desc": "처음으로 끝까지 가기", "count": "wins", "need": 1, "reward": {"antimatter": 2}},
	"ten_lights": {"name": "익숙한 항로", "desc": "끝까지 10번 가기", "count": "wins", "need": 10, "reward": {"fine_beans": 2}},
	"all_forms_win": {"name": "모든 방패", "desc": "네 가지 장비 형태로 각각 끝까지 가기", "count": "forms_won", "need": 4, "reward": {"antimatter": 5}},
	"heat_1": {"name": "첫 계약", "desc": "위험도 1 이상으로 끝까지 가기", "count": "heat", "need": 1, "reward": {"floatstone": 2}},
	"heat_8": {"name": "위험 수당", "desc": "위험도 8 이상으로 끝까지 가기", "count": "heat", "need": 8, "reward": {"floatstone": 3}},
	"heat_16": {"name": "특급 위험", "desc": "위험도 16 이상으로 끝까지 가기", "count": "heat", "need": 16, "reward": {"fine_beans": 3}},
	"kills_1000": {"name": "정리 작업", "desc": "적 1,000 처치", "count": "kills", "need": 1000, "reward": {"card": 5}},
	"kills_10000": {"name": "대청소", "desc": "적 10,000 처치", "count": "kills", "need": 10000, "reward": {"antimatter": 2}},
	"all_lines": {"name": "수집가", "desc": "유물 계열 8종을 모두 만나기", "count": "lines", "need": 8, "reward": {"part": 100}},
	"relics_100": {"name": "보관 선반", "desc": "유물 100개 고르기", "count": "relics", "need": 100, "reward": {"shard": 300}},
	"upgrades_10": {"name": "개조 애호가", "desc": "개조 부품 10개 달고 판 마치기", "count": "upgrades", "need": 10, "reward": {"part": 150}},
	"keepsakes_10": {"name": "주머니 가득", "desc": "물건 10개 모으기", "count": "keepsakes", "need": 10, "reward": {"beans": 3}},
	"keepsakes_all": {"name": "모두의 마음", "desc": "물건 25개 모으기", "count": "keepsakes", "need": 25, "reward": {"fine_beans": 2}},
	"forms_all": {"name": "장비 창고", "desc": "장비 형태 4종 열기", "count": "forms", "need": 4, "reward": {"floatstone": 2}},
	"works_10": {"name": "새 단장", "desc": "공사 10개 마치기", "count": "works", "need": 10, "reward": {"floatstone": 2}},
	"recorder_30": {"name": "항해 일지", "desc": "항해 기록기 단계 합계 30", "count": "recorder", "need": 30, "reward": {"card": 10}},
	"egg_win": {"name": "빈손의 행운", "desc": "'빈 알'을 지니고 끝까지 가기", "count": "egg", "need": 1, "reward": {"floatstone": 3}},
}


static func progress(save: Save, id: String) -> int:
	var totals: Dictionary = save.data["totals"]
	match ALL[id]["count"]:
		"boss0":
			return int(totals.get("boss0", 0))
		"boss1":
			return int(totals.get("boss1", 0))
		"boss2":
			return int(totals.get("boss2", 0))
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

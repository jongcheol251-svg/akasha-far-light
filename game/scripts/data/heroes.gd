class_name Heroes
extends RefCounted
## 조작할 수 있는 모험가(한 줄에 한 명)와 장비 형태. 지금은 리샤뿐이다.

const ALL := {
	"lisha": {"name": "리샤", "words": {"Q": "방패", "Q기술": "방패 던지기", "E": "무지개 결속", "나감": "던진 방패가 손에 돌아오기 전까지", "나간곳": "방패가 있는 자리"}, "script": "res://scripts/lisha.gd", "forms": ["lisha_basic", "lisha_multi", "lisha_storm", "lisha_rush"]},
}

## 장비 형태도 보정 하나다. level은 저장된 단계이고, level - base가 화면의 강화 단계(0~5)다.
## costs는 다음 단계에 드는 반전 물질. base 0인 형태는 1단계를 사야 쓸 수 있다
const FORMS := {
	"lisha_basic": {"hero": "lisha", "name": "기본 방패", "desc": "기본 공격과 방패 돌진의 피해가 {a} 늘어납니다.", "zero": "처음부터 함께한 방패입니다. 강화할수록 기본 공격과 방패 돌진이 강해집니다.", "base": 1, "costs": [1, 1, 1, 1, 1],
		"show": {"a": {"rank": [0, 0.03, 0.06, 0.09, 0.12, 0.15], "percent": true}},
		"stats": [{"stat": "attack_damage", "add": {"rank": [0, 0.03, 0.06, 0.09, 0.12, 0.15]}},
			{"stat": "damage", "add": {"rank": [0, 0.03, 0.06, 0.09, 0.12, 0.15]}, "when": {"tag": "leap"}}]},
	"lisha_multi": {"hero": "lisha", "name": "겹방패", "desc": "방패를 던질 때 작은 방패 {a}개가 함께 날아갑니다.", "base": 0, "costs": [1, 2, 3, 4, 5],
		"show": {"a": {"rank": [1, 2, 3, 4, 5]}},
		"on": [{"event": "throw", "do": "extra_shields", "count": {"rank": [1, 2, 3, 4, 5]}},
			{"event": "tick", "do": "extra_shields"}, {"event": "room_start", "do": "extra_shields", "reset": true}]},
	"lisha_storm": {"hero": "lisha", "name": "번개 원반", "desc": "던진 방패가 공중에 더 오래 머물며, 주변의 적을 한 번에 {a}씩 계속 때립니다.", "base": 0, "costs": [2, 2, 3, 4, 5],
		"show": {"a": {"rank": [8, 13, 19, 24, 30], "flat": true}},
		"stats": [{"stat": "hover_time", "flat": 0.8}],  # 머무는 시간 # 자체
		"on": [{"event": "tick", "do": "storm_disc", "damage": {"rank": [8, 13, 19, 24, 30]}, "radius": 2.2, "interval": 0.25}]},  # 범위와 간격 # 자체
	"lisha_rush": {"hero": "lisha", "name": "맹돌진", "desc": "방패 돌진의 피해가 {a} 늘어납니다.", "base": 0, "costs": [3, 3, 3, 3, 3],
		"show": {"a": {"rank": [0.2, 0.4, 0.6, 0.8, 1.0], "percent": true}},
		"stats": [{"stat": "damage", "add": {"rank": [0.2, 0.4, 0.6, 0.8, 1.0]}, "when": {"tag": "leap"}}]},
}

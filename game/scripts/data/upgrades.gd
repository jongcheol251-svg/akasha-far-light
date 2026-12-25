class_name Upgrades
extends RefCounted
## 개조 부품. 한 판 최대 2개(외우주에서 3개). excludes: 함께 가질 수 없는 것.
## wide_sweep을 뺀 11개의 효과와 수치는 자료의 방패 강화 역할을 우리 기술에 맞춰 정했다  # 자체

const ALL := {
	"wide_sweep": {"hero": "lisha", "name": "넓은 궤적", "desc": "기본 공격이 더 멀리, 더 넓게 닿습니다. 마지막 타격의 피해도 20% 늘어납니다.",
		"stats": [{"stat": "attack_range", "add": 0.25}, {"stat": "attack_angle", "flat": 30.0},
			{"stat": "attack_damage", "add": 0.2, "when": {"tag": "step3"}}]},
	"dash_shock": {"hero": "lisha", "name": "충격 스러스터", "desc": "대쉬를 마치는 순간 충격파가 퍼져 주변에 17의 피해를 줍니다.",
		"on": [{"event": "dash_end", "do": "area", "radius": 2.5, "damage": 17.0, "slot": "dash"}]},
	"rush_wave": {"hero": "lisha", "name": "돌파 충격파", "desc": "방패로 돌진을 마치면 앞쪽으로 충격파가 나가 36의 피해를 줍니다.",
		"on": [{"event": "leap_end", "do": "area", "radius": 4.0, "angle": 100.0, "damage": 36.0, "slot": "q"}]},
	"ricochet": {"hero": "lisha", "name": "도탄 테두리", "desc": "던진 방패가 최대 4명의 적에게 튕겨 20의 피해를 줍니다. 방패도 20% 빠르게 날아갑니다.",
		"excludes": ["heavy_throw"],
		"stats": [{"stat": "throw_speed", "add": 0.2}],
		"on": [{"event": "hit", "when": {"tag": "throw"}, "cooldown": 0.6, "do": "chain", "jumps": 4, "range": 5.0, "damage": 44.45, "slot": "q"}]},
	"catch_blast": {"hero": "lisha", "name": "귀환 섬광", "desc": "던진 방패를 받는 순간 빛이 터져 주변에 23의 피해를 줍니다.",
		"on": [{"event": "catch", "do": "area", "radius": 3.0, "damage": 23.0, "slot": "q"}]},
	"breaker_rush": {"hero": "lisha", "name": "장갑 분쇄", "desc": "방패 돌진이 방어구에 주는 피해가 5배가 됩니다.",
		"stats": [{"stat": "armor_damage", "mul": 5.0, "when": {"tag": "leap"}}]},
	"quick_return": {"hero": "lisha", "name": "경량 골조", "desc": "방패를 다시 던지기까지의 시간이 절반으로 줄어듭니다.",
		"stats": [{"stat": "throw_cooldown", "add": -0.5}]},
	"perfect_rush": {"hero": "lisha", "name": "반격 돌진", "desc": "공격을 막아 낸 뒤 1.5초 안에 방패로 돌진하면 피해가 3배가 됩니다.",
		"on": [{"event": "guard", "do": "grant", "data": {"time": 1.5, "stats": [{"stat": "q_damage", "mul": 3.0, "when": {"tag": "leap"}}]}}]},
	"heavy_throw": {"hero": "lisha", "name": "중량 원반", "desc": "날아가는 방패의 피해가 3배가 됩니다. 대신 다시 던지기까지 40% 더 걸립니다.",
		"excludes": ["ricochet"],
		"stats": [{"stat": "q_damage", "mul": 3.0, "when": {"tag": "throw"}}, {"stat": "throw_cooldown", "add": 0.4}]},
	"throw_empower": {"hero": "lisha", "name": "추진 연계", "desc": "방패를 던진 뒤 3초 동안 기본 공격의 두 번째 타격이 80% 강해집니다.",
		"on": [{"event": "throw", "do": "grant", "data": {"time": 3.0, "stats": [{"stat": "attack_damage", "add": 0.8, "when": {"tag": "step2"}}]}}]},
	"block_empower": {"hero": "lisha", "name": "축전 방벽", "desc": "공격을 막아 내면 10초 동안 모든 피해와 이동 속도가 20% 늘어납니다.",
		"on": [{"event": "guard", "do": "grant", "data": {"time": 10.0, "stats": [{"stat": "damage", "add": 0.2}, {"stat": "move_speed", "add": 0.2}]}}]},
	"ram": {"hero": "lisha", "name": "충각 장갑", "desc": "방패 돌진의 피해가 3배가 되고, 50% 넓은 범위를 들이받습니다.",
		"stats": [{"stat": "q_damage", "add": 2.0, "when": {"tag": "leap"}}, {"stat": "leap_width", "add": 0.5}]},
}

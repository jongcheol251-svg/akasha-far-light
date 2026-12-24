class_name Upgrades
extends RefCounted
## 개조 부품. 한 판 최대 2개(외우주에서 3개). excludes: 함께 가질 수 없는 것.
## wide_sweep을 뺀 11개의 효과와 수치는 자료의 방패 강화 역할을 우리 기술에 맞춰 정했다  # 자체

const ALL := {
	"wide_sweep": {"hero": "lisha", "name": "넓은 궤적", "desc": "공격(좌클릭)의 거리 +25%, 각도 +30°, 3타 피해 +20%",
		"stats": [{"stat": "attack_range", "add": 0.25}, {"stat": "attack_angle", "flat": 30.0},
			{"stat": "attack_damage", "add": 0.2, "when": {"tag": "step3"}}]},
	"dash_shock": {"hero": "lisha", "name": "충격 스러스터", "desc": "대쉬(SPACE)가 끝나면 주위를 쳐 피해 17",
		"on": [{"event": "dash_end", "do": "area", "radius": 2.5, "damage": 17.0, "slot": "dash"}]},
	"rush_wave": {"hero": "lisha", "name": "돌파 충격파", "desc": "방패(Q) 돌진이 끝나면 앞쪽에 충격파: 피해 36",
		"on": [{"event": "leap_end", "do": "area", "radius": 4.0, "angle": 100.0, "damage": 36.0, "slot": "q"}]},
	"ricochet": {"hero": "lisha", "name": "도탄 테두리", "desc": "던진 방패(Q)가 맞은 적에서 최대 4명에게 튕겨 피해 20, 던지는 속도 +20%",
		"excludes": ["heavy_throw"],
		"stats": [{"stat": "throw_speed", "add": 0.2}],
		"on": [{"event": "hit", "when": {"tag": "throw"}, "cooldown": 0.6, "do": "chain", "jumps": 4, "range": 5.0, "damage": 44.45, "slot": "q"}]},
	"catch_blast": {"hero": "lisha", "name": "귀환 섬광", "desc": "던진 방패(Q)를 받으면 주위가 터짐: 피해 23",
		"on": [{"event": "catch", "do": "area", "radius": 3.0, "damage": 23.0, "slot": "q"}]},
	"breaker_rush": {"hero": "lisha", "name": "장갑 분쇄", "desc": "방패(Q) 돌진이 방어구에 주는 피해 5배",
		"stats": [{"stat": "armor_damage", "mul": 5.0, "when": {"tag": "leap"}}]},
	"quick_return": {"hero": "lisha", "name": "경량 골조", "desc": "방패(Q) 던지기 대기 -50%",
		"stats": [{"stat": "throw_cooldown", "add": -0.5}]},
	"perfect_rush": {"hero": "lisha", "name": "반격 돌진", "desc": "막기(우클릭)에 성공한 뒤 1.5초 안의 방패(Q) 돌진 피해 3배",
		"on": [{"event": "guard", "do": "grant", "data": {"time": 1.5, "stats": [{"stat": "q_damage", "mul": 3.0, "when": {"tag": "leap"}}]}}]},
	"heavy_throw": {"hero": "lisha", "name": "중량 원반", "desc": "던진 방패(Q)의 나가는 피해 3배, 던지기 대기 +40%",
		"excludes": ["ricochet"],
		"stats": [{"stat": "q_damage", "mul": 3.0, "when": {"tag": "throw"}}, {"stat": "throw_cooldown", "add": 0.4}]},
	"throw_empower": {"hero": "lisha", "name": "추진 연계", "desc": "방패(Q)를 던진 뒤 3초 동안 공격(좌클릭) 2타 피해 +80%",
		"on": [{"event": "throw", "do": "grant", "data": {"time": 3.0, "stats": [{"stat": "attack_damage", "add": 0.8, "when": {"tag": "step2"}}]}}]},
	"block_empower": {"hero": "lisha", "name": "축전 방벽", "desc": "막기(우클릭)에 성공한 뒤 10초 동안 모든 피해와 이동 속도 +20%",
		"on": [{"event": "guard", "do": "grant", "data": {"time": 10.0, "stats": [{"stat": "damage", "add": 0.2}, {"stat": "move_speed", "add": 0.2}]}}]},
	"ram": {"hero": "lisha", "name": "충각 장갑", "desc": "방패(Q) 돌진의 피해 3배, 돌진 폭 +50%",
		"stats": [{"stat": "q_damage", "add": 2.0, "when": {"tag": "leap"}}, {"stat": "leap_width", "add": 0.5}]},
}

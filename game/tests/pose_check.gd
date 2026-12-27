class_name PoseCheck
extends RefCounted
## 모든 상태와 시간에서, 모험가가 고르는 장면이 그 그림에 실제로 있는가. 어긋난 것의 목록을 돌려준다
static func bad(hero: Hero) -> Array[String]:
	var out: Array[String] = []
	var kept := [hero.state, hero.state_time, hero.attack_step]
	var rows: Dictionary = DotSheets.ALL[hero.sheet()]["rows"]
	for state: int in Hero.State.values():
		hero.state = state as Hero.State
		for step in range(1, (hero.attacks().size() if state == Hero.State.ATTACK else 1) + 1):
			hero.attack_step = step
			var last := 0
			for i in 60:
				hero.state_time = i * 0.02
				var pick := hero.pose()
				if pick.is_empty():
					continue
				if not rows.has(pick[0]) or pick[1] < last or pick[1] >= int(rows[pick[0]][1]):
					out.append("%s %d타 %.2f초 %s" % [Hero.State.keys()[state], step, hero.state_time, pick])
				last = pick[1]
	hero.state = kept[0]
	hero.state_time = kept[1]
	hero.attack_step = kept[2]
	return out

extends FoeAttack
## 칙령: 대심문관이 성서의 구절처럼 한 가지를 명한다. 명의 내용과 함께 오는 공격은 foes/decree.gd에 있다.
## 폭력을 금하는 명은 알리기만 하고 끝나므로, 명이 살아 있는 동안 여느 공격이 이어진다. 나머지는 명이 끝날 때까지 서서 다스린다.
## each(명 하나가 가는 시간), beat(자리를 벗어나 있어도 봐주는 시간), near와 far(원의 크기), radius와 damage(심판의 빛), squad와 gun(병사의 수와 쏘는 간격), storm(탄막의 간격), columns와 scorch(한 사람을 쫓는 빛줄기의 수와 피해의 비율),
## squad_shot과 storm_shot(탄으로 쓰는 공격의 번호)

var rule: String = ""
var _bag: Array[String] = []


func build() -> void:
	add_mark(Shapes.sector(foe.radius + 0.9, 360.0, Color(1.0, 0.85, 0.4, 0.8), foe.radius + 0.5))


func place_marks(progress: float) -> void:
	marks[0].scale = Vector3(progress, 1, progress)


func _judge() -> Judge:
	return foe as Judge


func usable() -> bool:
	return super() and _judge().decree == null


func begin() -> void:
	_judge().end_decree()
	# 네 가지를 다 명할 때까지 같은 명을 되풀이하지 않는다
	if _bag.is_empty():
		_bag.assign(Decree.RULES.keys())
		for i in range(_bag.size() - 1, 0, -1):
			var k := foe.game.fight_rng.randi_range(0, i)
			var keep := _bag[i]
			_bag[i] = _bag[k]
			_bag[k] = keep
		if _bag[-1] == rule:
			_bag.reverse()
	rule = _bag.pop_back()
	_judge().decree = Decree.proclaim(_judge(), rule, spec, windup())


func active() -> float:
	return 0.15 if rule == "hush" else float(spec["each"])


func fire() -> void:
	cue(false)
	if _judge().decree != null:
		_judge().decree.start()


## 끊기거나 끝나면 명도 거둔다. 폭력을 금하는 명은 홀로 이어진다
func stop() -> void:
	super()
	if foe is Judge and _judge().decree != null and (not _judge().decree.live or rule != "hush"):
		_judge().end_decree()


func refuge(p: Vector3) -> Vector3:
	return _judge().decree.refuge(p) if _judge().decree != null else Vector3.INF

class_name Judge
extends Boss
## 대심문관: 황제교의 군대를 거느린 심판관. 칙령(attacks/edict.gd)이 살아 있는 동안에도 스스로 움직일 수 있게, 칙령을 몸이 들고 다닌다.
## 누가 명을 어기면 그 발밑에 빛을 떨어뜨리고, 하던 것을 멈춘 채 벌을 예고한 뒤(attacks/penance.gd) 어려운 공격을 쓴다

const GOLD := Decree.GOLD

var decree: Decree = null


func tick(delta: float) -> void:
	super.tick(delta)
	if decree == null:
		return
	if dead or shifting > 0.0 or awaken > 0.0:
		end_decree()
		return
	decree.tick(delta)
	if decree != null and not decree.sinners.is_empty():
		_defied(decree.sinners, decree.spec)
		return
	if decree != null and decree.over():
		end_decree()


func _defied(sinners: Array[Hero], spec: Dictionary) -> void:
	end_decree()
	cancel_attack(0.0)
	game.clear_hostile()
	for hero in sinners:
		var delay := FoeAttack.FUSE_MIN * 0.75
		var zone := game.add_zone(hero.position, {"radius": spec["radius"], "damage": spec["damage"], "delay": delay, "warn": delay, "lisha": true,
			"tags": ["melee", "unblockable"], "color": GOLD, "attacker": self, "plume": Color(1.0, 0.86, 0.45, 0.9), "bare": true})
		game.feedback.plainly(game.feedback.line.bind(position, zone.position, GOLD))
		if Look.can_draw():
			zone.add_child(Decree.Shaft.new(zone, float(spec["radius"])))
	start_attack(attacks[int(spec["penance"])])


func end_decree() -> void:
	if decree != null:
		decree.close()
		decree = null


func _exit_tree() -> void:
	super()
	end_decree()

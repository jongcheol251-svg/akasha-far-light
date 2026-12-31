extends FoeAttack
## 벌: 칙령을 어긴 사람이 있을 때만 나온다. 모든 것을 멈추고 예고한 뒤, 외치며 어려운 공격 하나로 바로 넘어간다.
## hard([[공격 번호, 외칠 때의 설명], …]): 처음 것은 뽑고, 그다음부터는 번갈아 쓴다

const OMEN := "명을 따르지 않는 어린 양에게..."
const CRY := "벌을 내리리라...!"

var _turn: int = -1
var _told: bool = false
var _pulse: float = 0.0


func build() -> void:
	add_mark(Shapes.sector(1.0, 360.0, Color(1.0, 0.3, 0.2, 0.9), 0.93))
	if Look.can_draw():
		add_mark(Decree._light(0.9, Color(1.0, 0.45, 0.2, 0.32)))
		add_mark(Decree._light(0.36, Color(1.0, 0.95, 0.8, 0.8)))


## 고리가 몸으로 조여들고, 그의 위로 내려온 빛기둥이 굵어진다
func place_marks(progress: float) -> void:
	marks[0].position.y = 0.07
	marks[0].scale = Vector3.ONE * lerpf(5.5, foe.radius + 0.5, progress)
	for i in range(1, marks.size()):
		var wide := lerpf(0.2, 1.3, progress * progress)
		marks[i].scale = Vector3(wide, 1, wide)


func begin() -> void:
	var game := foe.game
	_told = true
	_pulse = 0.0
	HazardCry.hold(game, "penance", {"title": OMEN, "note": "대심문관이 벌을 준비합니다. 곧 거센 공격이 이어집니다", "tone": AlertCard.TONES["danger"], "sign": "danger",
		"left": func() -> float: return clampf(_left() / maxf(windup(), 0.1), 0.0, 1.0)})
	game.sfx.play("bell")
	_ripple()


func aim() -> void:
	if foe.attack_time - _pulse >= 0.55:
		_pulse = foe.attack_time
		_ripple()


func _ripple() -> void:
	var game := foe.game
	game.feedback.plainly(game.feedback.shockwave.bind(foe.position, 2.8, Color(1.0, 0.55, 0.25)))
	game.feedback.plainly(game.feedback.fall.bind(foe.position, Decree.GOLD))


func fire() -> void:
	stop()
	var game := foe.game
	var hard: Array = spec["hard"]
	_turn = (_turn + 1 if _turn >= 0 else game.fight_rng.randi_range(0, hard.size() - 1)) % hard.size()
	HazardCry.shout(game, CRY, AlertCard.TONES["danger"], hard[_turn][1])
	game.feedback.plainly(game.feedback.shockwave.bind(foe.position, 6.0, Color(1.0, 0.45, 0.2)))
	game.feedback.shake(0.45, 0.4)
	game.sfx.play("shock")
	foe.start_attack(foe.attacks[hard[_turn][0]])


func stop() -> void:
	super()
	if _told:
		_told = false
		HazardCry.release(foe.game, "penance")

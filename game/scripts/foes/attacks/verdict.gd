extends FoeAttack
## 심판의 저울: 방을 둘로 나누어 한쪽을 태우고, 이어서 반대쪽을 태운다. 타지 않는 쪽으로 넘어간다. 막을 수 없다.
## count(번갈아 몇 번), beat(다음 번까지). 나누는 선은 모험가에게서 걸어서 닿는 곳에 그어진다

const NEAR := 2.0

var _fallen: int = 0
var _axis: Vector3 = Vector3.RIGHT
## 나누는 선의 자리와 이번에 타는 쪽
var _line: float = 0.0
var _burning: float = 1.0
var _bar: MeshInstance3D


func build() -> void:
	add_filling(1.0, 0.55)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.14, 0.05, 1.0)
	_bar = add_mark(Shapes.instance(mesh, Shapes.material(Color(1.0, 0.9, 0.55, 0.95), true)))


func begin() -> void:
	_fallen = 0
	_axis = Vector3.RIGHT if foe.game.fight_rng.randf() < 0.65 else Vector3.BACK
	var at := foe.game.hero.position.dot(_axis)
	var side := 1.0 if at >= 0.0 else -1.0
	var most := along_half(_axis) * 0.45
	_line = clampf(at - side * NEAR, -most, most)
	_burning = 1.0 if at >= _line else -1.0
	_lay()


func _lay() -> void:
	var long := along_half(_axis) - _line * _burning
	for k in 2:
		resize(marks[k], cross_half(_axis) * 2.0)
	_deep = long


var _deep: float = 1.0


## 나누는 선에서 벽 쪽으로 차오른다
func place_marks(progress: float) -> void:
	var from := _axis * _line
	place_band(0, from, _axis * _burning, _deep, progress)
	var side := Vector3(-_axis.z, 0, _axis.x)
	place_strip(_bar, side, cross_half(_axis) * 2.0)
	_bar.position = from - Vector3(foe.position.x, 0, foe.position.z) + Vector3(0, 0.1, 0)


func _beat() -> float:
	return float(spec.get("beat", 1.7)) * foe.pace


func active() -> float:
	return super.active() + _beat() * (int(spec.get("count", 1)) - 1)


func fire() -> void:
	_burn()


func during(_delta: float) -> void:
	if _fallen >= int(spec.get("count", 1)):
		return
	var left := _beat() * _fallen - foe.attack_time
	show_mark(1.0 - clampf(left / _beat(), 0.0, 1.0))
	cue(left <= cue_lead() * foe.pace)
	if left <= Balance.EPS:
		_burn()


func _inside(p: Vector3, more: float = 0.0) -> bool:
	return (p.dot(_axis) - _line) * _burning > -more


func _burn() -> void:
	stop()
	var game := foe.game
	game.each(func() -> void:
		if _inside(game.hero.position):
			hurt(game.hero.position + _axis * _burning * 2.0))
	if Voxel.ready():
		# 빛기둥이 타는 쪽을 줄지어 훑는다
		var side := Vector3(-_axis.z, 0, _axis.x)
		var wide := cross_half(_axis)
		for i in range(1, 5):
			var at := _axis * (_line + _burning * _deep * (i - 0.5) / 4.0)
			game.feedback.sweep(at - side * wide, at + side * wide, _deep / 5.0, Color(1.0, 0.78, 0.4) if i % 2 else color(1.0))
	game.feedback.shake(0.3, 0.25)
	game.sfx.play("shock")
	_fallen += 1
	_burning = -_burning
	if _fallen < int(spec.get("count", 1)):
		_lay()


func lands_in() -> float:
	if _fallen >= int(spec.get("count", 1)) or not _inside(foe.game.hero.position):
		return INF
	return _left() if foe.attack == Enemy.Attack.WINDUP else _beat() * _fallen - foe.attack_time


func refuge(p: Vector3) -> Vector3:
	if _fallen >= int(spec.get("count", 1)) or not _inside(p, 0.5):
		return Vector3.INF
	return p - _axis * _burning * ((p.dot(_axis) - _line) * _burning + 1.0)

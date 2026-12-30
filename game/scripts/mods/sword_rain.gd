class_name SwordRain
extends Zone
## 백하와 체셔의 지원: 부른 사람 뒤에 검이나 카드가 부채처럼 떠올랐다가 한 자루씩 차례로 날아간다. 한 자루마다 따로 때리므로 몇 자루인지 셀 수 있다.
## spec: count(자루), wait(첫 자루까지), interval(자루 사이), line(유물 계열. 떠오르는 것의 겉모습). shoot(자루의 차례, 떠 있던 자리)가 한 번 때린다

var shoot: Callable
var _thrown: int = 0
var _blades: Array[Node3D] = []


func setup(owner_game: Game, at: Vector3, new_spec: Dictionary) -> void:
	game = owner_game
	by = game.seat
	spec = new_spec
	position = Vector3(at.x, 0, at.z)
	beat = float(spec["wait"])
	var clear := Veil.of(by, game)
	if Voxel.ready() and clear > 0.0:
		for i in int(spec["count"]):
			var blade := RelicFx.floating(spec.get("line", ""))
			Veil.put(blade, clear)
			add_child(blade)
			_blades.append(blade)
	_float(1.0)


## 등 뒤로 부채처럼 늘어선 자리
func _spot(i: int) -> Vector3:
	var many := int(spec["count"])
	var turn := (i - (many - 1) * 0.5) * minf(2.6 / maxf(many - 1, 1), 0.42)
	return Vector3(sin(turn) * 1.7, 1.5 + cos(turn) * 0.9, -0.25)


func _float(ratio: float) -> void:
	for i in _blades.size():
		var blade := _blades[i]
		if blade == null:
			continue
		blade.position = _spot(i)
		blade.scale = Vector3.ONE * 1.15 * clampf(ratio, 0.2, 1.0)
		blade.rotation = Vector3(0.5, atan2(blade.position.x, 1.2), 0)


func tick(delta: float) -> void:
	position = by.hero.position
	beat -= delta
	_float(1.0 - (beat / float(spec["wait"]) if _thrown == 0 else 0.0))
	if beat > Balance.EPS:
		return
	beat += float(spec["interval"])
	var spot := _spot(_thrown)
	if _thrown < _blades.size() and _blades[_thrown] != null:
		_blades[_thrown].queue_free()
		_blades[_thrown] = null
	shoot.call(_thrown, position + Vector3(spot.x, 0, spot.z))
	_thrown += 1
	done = _thrown >= int(spec["count"])

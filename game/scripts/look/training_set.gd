class_name TrainingSet
extends HarborSet
## 훈련장의 2.5D 배경: 항구 서쪽, 붉은 숲 어귀의 마당. 항구의 나무와 짐승, 재질을 그대로 쓴다. 기획은 studio/design/lobby.md


func build() -> void:
	_floor = floor_of()
	_rng.seed = 20
	var h := _floor.half
	_sheet([Vector2(-80, -80), Vector2(80, -80), Vector2(80, 60), Vector2(-80, 60)], -0.05, grass())
	_sheet([Vector2(-80, -80), Vector2(-h.x - 1.0, -80), Vector2(-h.x - 3.5, -4), Vector2(-h.x - 2.0, 6), Vector2(-h.x - 6.0, 60), Vector2(-80, 60)], -0.03, moss())
	_sheet(Array(_floor.outer), 0.0, sand())
	# 표적 앞의 돌바닥
	_sheet([Vector2(-h.x + 5.0, -h.y + 1.2), Vector2(h.x - 5.0, -h.y + 1.2), Vector2(h.x - 3.2, -h.y + 3.0), Vector2(h.x - 3.2, 1.0), Vector2(h.x - 5.0, 2.8), Vector2(-h.x + 5.0, 2.8), Vector2(-h.x + 3.2, 1.0), Vector2(-h.x + 3.2, -h.y + 3.0)], 0.012, plaza())
	for i in _floor.outer.size():
		var a := _floor.outer[i]
		var b := _floor.outer[(i + 1) % _floor.outer.size()]
		var side := _side(a, b)
		var length := a.distance_to(b)
		for y: float in [0.35, 0.7]:
			_box(Vector3(length, 0.1, 0.1), Vector3(0, y, float(side[1]) * 0.15), wood(), 0.0, side[0])
		_posts(side[0], length, float(side[1]) * 0.15, wood(), 0.9, 0.18)
	_yard()
	_woodland()
	_beast(Vector3(-13, 0, -31), Color(0.32, 0.36, 0.42), 1.1, 0.35, 2.0)
	_beast(Vector3(15, 0, -38), Color(0.46, 0.34, 0.3), 1.0, 0.28, 1.4)
	_flush()
	_sparks(Color(1.0, 0.86, 0.62), 0.8, 20, Vector3(0, 2, 0), Vector3(16.0, 3.0, 10.0), 0.5)


## 무기 걸이, 짚더미, 동맹의 깃발
func _yard() -> void:
	var h := _floor.half
	var back := -h.y - 0.9
	for x: float in [-6.5, 6.5]:
		for side: float in [-1.4, 1.4]:
			_pile(Vector3(0.14, 1.5, 0.14), Vector3(x + side, 0.75, back), wood())
		for y: float in [0.6, 1.3]:
			_pile(Vector3(3.0, 0.1, 0.16), Vector3(x, y, back), wood())
		for i in 6:
			var at := Vector3(x - 1.15 + i * 0.46, 0.85, back + 0.14)
			_pile(Vector3(0.09, 1.5, 0.09), at, wood() if i % 2 == 0 else StarfallSet.tiles("metal"), 0.0, 0.12)
			_pile(Vector3(0.3, 0.07, 0.09), at + Vector3(0, -0.4, 0.05), StarfallSet.tiles("metal"), 0.0, 0.12)
	for item: Array in [[Vector3(-h.x - 1.3, 0, -3.2), 0.2], [Vector3(-h.x - 1.5, 0, -1.6), -0.1], [Vector3(-h.x - 1.4, 0.8, -2.4), 0.1], [Vector3(h.x + 1.4, 0, 1.6), 0.3], [Vector3(h.x + 1.5, 0, 3.1), 0.0]]:
		_pile(Vector3(1.3, 0.8, 1.2), (item[0] as Vector3) + Vector3(0, 0.4, 0), straw(), item[1])
		for x: float in [-0.35, 0.35]:
			_pile(Vector3(0.08, 0.84, 1.24), (item[0] as Vector3) + Vector3(x, 0.4, 0), wood(), item[1])
	for x: float in [-h.x + 2.4, 0.0, h.x - 2.4]:
		_pile(Vector3(0.16, 4.6, 0.16), Vector3(x, 2.3, back - 0.7), wood())
		_pile(Vector3(1.5, 0.12, 0.12), Vector3(x, 4.5, back - 0.6), wood())
		var flag := Node3D.new()
		flag.position = Vector3(x, 4.4, back - 0.55)
		add_child(flag)
		_box(Vector3(1.2, 2.4, 0.06), Vector3(0, -1.2, 0), flat(Color(0.12, 0.2, 0.5)), 0.0, flag)
		_box(Vector3(1.2, 0.2, 0.08), Vector3(0, -2.3, 0), light(GOLD, 0.4), 0.0, flag)
		_box(Vector3(0.42, 0.42, 0.08), Vector3(0, -1.0, 0.01), light(GOLD, 0.6), 0.0, flag).rotation.z = PI * 0.25
		_banner.append(flag)


func _woodland() -> void:
	var h := _floor.half
	var green := [Color(0.14, 0.34, 0.2), Color(0.2, 0.44, 0.24), Color(0.3, 0.54, 0.28)]
	var red := [Color(0.5, 0.14, 0.12), Color(0.64, 0.2, 0.14), Color(0.78, 0.32, 0.18)]
	for i in 64:
		var at := Vector3(_rng.randf_range(-30, 30), 0, _rng.randf_range(-h.y - 20.0, -h.y - 4.5))
		if i > 40:
			at = Vector3((h.x + _rng.randf_range(4.0, 14.0)) * (1.0 if i % 2 == 0 else -1.0), 0, _rng.randf_range(-h.y - 4.0, 4.0))
		_tree(at, red if at.x < -4.0 + sin(i * 2.4) * 4.0 else green, _rng.randf_range(0.85, 1.3))
	for i in 60:
		var at := Vector3(_rng.randf_range(-h.x - 9.0, h.x + 9.0), 0, _rng.randf_range(-h.y - 4.0, h.y + 5.0))
		if _floor.contains(at) or _floor.contains(at + Vector3(1.4, 0, 0)) or _floor.contains(at - Vector3(1.4, 0, 0)) or absf(at.z + h.y) < 2.4:
			continue
		if i % 5 == 0:
			_heap(MutulusSet._stem(), _put(at, Vector3(0.1, 0.74, 0.1)), flat(Color(0.86, 0.8, 0.7)))
			_heap(MutulusSet._cap(), _put(at + Vector3(0, 0.68, 0), Vector3(0.42, 0.5, 0.42), i), flat(Color(0.8, 0.3, 0.24)))
		else:
			_heap(Forms.fronds(i % 4, 9, 0.2, 0.9), _put(at, Vector3(0.55, 0.6, 0.55), i), Forms.foliage((red if at.x < -6.0 else green)[i % 3].lightened(0.08), false, 0.05))


## 훈련 준비는 장비를 올린 나무 궤짝과 걸이, 허수아비의 공격은 종을 매단 기둥
func dress(prop: Prop) -> Node3D:
	var out := Node3D.new()
	var metal := StarfallSet.tiles("metal")
	match prop.data.get("id", ""):
		"drill":
			_box(Vector3(1.5, 0.7, 0.85), Vector3(0, 0.38, 0), wood(), 0.0, out)
			_box(Vector3(1.6, 0.14, 0.95), Vector3(0, 0.78, 0), flat(Color(0.12, 0.2, 0.5)), 0.0, out)
			for x: float in [-0.6, 0.6]:
				_box(Vector3(0.12, 0.74, 0.9), Vector3(x, 0.4, 0), metal, 0.0, out)
			_box(Vector3(0.3, 0.3, 0.06), Vector3(0, 0.45, 0.45), light(GOLD, 0.7), 0.0, out).rotation.z = PI * 0.25
			for x: float in [-0.75, 0.75]:
				_box(Vector3(0.12, 1.9, 0.12), Vector3(x, 0.95, -0.55), wood(), 0.0, out)
			_box(Vector3(1.7, 0.12, 0.12), Vector3(0, 1.75, -0.55), wood(), 0.0, out)
			for i in 3:
				_box(Vector3(0.1, 1.1, 0.07), Vector3(-0.45 + i * 0.45, 1.3, -0.45), metal if i != 1 else light(GOLD, 0.35), 0.0, out)
				_box(Vector3(0.32, 0.08, 0.1), Vector3(-0.45 + i * 0.45, 0.98, -0.44), wood(), 0.0, out)
		"strike":
			_box(Vector3(1.2, 0.2, 1.0), Vector3(0, 0.1, 0), metal, 0.0, out)
			for x: float in [-0.5, 0.5]:
				_box(Vector3(0.14, 1.9, 0.14), Vector3(x, 0.95, 0), wood(), 0.0, out)
			_box(Vector3(1.4, 0.16, 0.2), Vector3(0, 1.9, 0), wood(), 0.0, out)
			_box(Vector3(0.08, 0.3, 0.08), Vector3(0, 1.7, 0), metal, 0.0, out)
			_box(Vector3(0.42, 0.42, 0.42), Vector3(0, 1.38, 0), light(GOLD, 0.45), 0.0, out)
			_box(Vector3(0.6, 0.14, 0.6), Vector3(0, 1.14, 0), light(GOLD, 0.45), 0.0, out)
			_box(Vector3(0.14, 0.18, 0.14), Vector3(0, 1.0, 0), metal, 0.0, out)
			_box(Vector3(0.5, 0.5, 0.06), Vector3(0, 0.5, 0.1), flat(Color(0.75, 0.2, 0.18)), 0.0, out)
			_box(Vector3(0.22, 0.22, 0.08), Vector3(0, 0.5, 0.11), flat(Color(0.95, 0.9, 0.8)), 0.0, out)
	return out
